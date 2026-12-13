// SPDX-License-Identifier: MIT
// Lock Screen Delay - keeps the lock screen visible for DELAY_S seconds after locking,
// without any fade to black.
//
// When locking (Super+L), GNOME Shell normally:
//   1. fades to black (_shortLightbox, ~0.6 s);
//   2. emits ScreenSaver.ActiveChanged(true) on D-Bus;
//   3. gsd-power reacts by blanking the screen immediately (PowerSaveMode=3).
//
// This extension, only while locked:
//   - calls _lockScreenShown with fadeToBlack=false: no fade;
//   - holds back ActiveChanged(true) for DELAY_S; when the delay ends and the user has
//     been idle for at least BLANK_IF_IDLE_MS, it is emitted and gsd-power blanks the
//     screen as usual (and wakes it on activity). Unlocked before: nothing is emitted
//     (gsd's state stays consistent);
//   - safety net: if the screen is blanked anyway during the delay, it is turned back on.
// Locking itself is never changed.
//
// Lock caused by suspend (lid, menu, power button): no animation, immediate black
// screen, ActiveChanged(true) emitted at once (otherwise logind waits 5 s for gsd-power's
// inhibitor with the lock screen shown). The screen is kept off until resume (15 s window
// at most), so a touchpad movement right after "Suspend" does not light it up again.
// The delay starts again at resume.

import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import GjsPrivate from 'gi://GjsPrivate';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import {Extension, InjectionManager} from 'resource:///org/gnome/shell/extensions/extension.js';

const DELAY_S = 300;            // lock screen shown this long after locking
const BLANK_IF_IDLE_MS = 25000; // then blank only if idle for at least 25 s
const RETRY_S = 30;             // otherwise check again every 30 s

const DC_NAME = 'org.gnome.Mutter.DisplayConfig';
const DC_PATH = '/org/gnome/Mutter/DisplayConfig';
const SS_PATH = '/org/gnome/ScreenSaver';

export default class LockScreenDelay extends Extension {
    enable() {
        this._deadline = 0;
        this._timerId = 0;
        this._held = null;      // DBusImplementation whose ActiveChanged(true) is held
        this._sleeping = false; // PrepareForSleep(true) received
        this._sleepLock = false; // current lock was caused by suspend
        this._sleepStart = 0;    // wall-clock time when suspend started
        this._proxy = null;
        this._proxyCancel = new Gio.Cancellable();
        this._injections = new InjectionManager();
        const self = this;

        // 0. Lock caused by suspend: no animation.
        this._injections.overrideMethod(Main.screenShield, 'lock',
            orig => function (animate) {
                self._sleepLock = self._preparingForSleep();
                if (self._sleepLock) {
                    self._sleepStart = Date.now();
                    console.log('[lock-screen-delay] suspend: direct lock, black screen');
                }
                const ret = orig.call(this, self._sleepLock ? false : animate);
                if (self._sleepLock)
                    self._setPowerSave(3);
                return ret;
            });

        // 1. No fade to black when locking (suspend: immediate black).
        this._injections.overrideMethod(Main.screenShield, '_lockScreenShown',
            orig => function (params) {
                if (self._sleepLock)
                    return orig.call(this, {...params, fadeToBlack: true, animateFade: false});
                return orig.call(this, {...params, fadeToBlack: false});
            });

        // 2. Hold back ActiveChanged(true) meant for gsd-power.
        this._injections.overrideMethod(GjsPrivate.DBusImplementation.prototype, 'emit_signal',
            orig => function (name, params) {
                if (name === 'ActiveChanged' && this.get_object_path?.() === SS_PATH) {
                    const active = params.deepUnpack()[0];
                    if (active && !self._held && !self._sleepLock && !self._sleeping) {
                        self._held = this;
                        self._emit = (n, p) => orig.call(this, n, p);
                        console.log('[lock-screen-delay] ActiveChanged(true) held');
                        return;
                    }
                    if (!active && self._held === this) {
                        // never announced active: nothing to announce
                        self._held = null;
                        console.log('[lock-screen-delay] unlocked before the delay ended, nothing emitted');
                        return;
                    }
                }
                return orig.call(this, name, params);
            });

        Gio.DBusProxy.new_for_bus(Gio.BusType.SESSION,
            Gio.DBusProxyFlags.DO_NOT_AUTO_START, null,
            DC_NAME, DC_PATH, DC_NAME, this._proxyCancel,
            (_o, res) => {
                try {
                    this._proxy = Gio.DBusProxy.new_for_bus_finish(res);
                } catch (e) {
                    if (!e.matches(Gio.IOErrorEnum, Gio.IOErrorEnum.CANCELLED))
                        console.error(`[lock-screen-delay] proxy: ${e.message}`);
                    return;
                }
                this._propsId = this._proxy.connect('g-properties-changed',
                    (_p, changed) => {
                        const v = changed.lookup_value('PowerSaveMode', null);
                        if (v !== null)
                            this._onPowerSave(v.unpack());
                    });
            });

        // Decide on the next main-loop iteration: without animation, active-changed
        // fires before _setLocked(true).
        this._syncId = 0;
        const later = () => {
            if (!this._syncId)
                this._syncId = GLib.idle_add(GLib.PRIORITY_DEFAULT, () => {
                    this._syncId = 0;
                    this._sync();
                    return GLib.SOURCE_REMOVE;
                });
        };
        // On resume, time spent suspended does not count (otherwise ActiveChanged(true)
        // would fire at resume and gsd-power, which counts suspend as idle time, would
        // suspend the machine again at once). DELAY_S starts again from resume.
        this._sleepSub = Gio.DBus.system.signal_subscribe('org.freedesktop.login1',
            'org.freedesktop.login1.Manager', 'PrepareForSleep',
            '/org/freedesktop/login1', null, Gio.DBusSignalFlags.NONE,
            (_c, _s, _p, _i, _n, params) => {
                const [sleeping] = params.deepUnpack();
                this._sleeping = sleeping;
                if (sleeping) {
                    this._sleepStart = Date.now();
                    // Already locked (Super+L): release the held signal
                    // now and go black.
                    this._stop();
                    if (this._held) {
                        Main.screenShield._shortLightbox?.lightOn(0);
                        this._release();
                    }
                    return;
                }
                const forced = this._sleepStart > 0;
                this._sleepLock = false;
                this._sleepStart = 0;
                if (forced)
                    this._setPowerSave(0);
                if (!Main.screenShield.locked)
                    return;
                this._deadline = Date.now() + DELAY_S * 1000;
                console.log(`[lock-screen-delay] resume: screen kept on for ${DELAY_S}s`);
                this._unveil();
                this._schedule(DELAY_S);
            });
        this._activeId = Main.screenShield.connect('active-changed', later);
        this._lockedId = Main.screenShield.connect('locked-changed', later);
        this._sync();
    }

    disable() {
        // Release a held signal so that gsd stays consistent.
        this._release();
        this._stop();
        if (this._sleepSub)
            Gio.DBus.system.signal_unsubscribe(this._sleepSub);
        this._sleepSub = 0;
        this._injections.clear();
        this._injections = null;
        if (this._syncId)
            GLib.source_remove(this._syncId);
        this._syncId = 0;
        for (const id of [this._activeId, this._lockedId])
            if (id)
                Main.screenShield.disconnect(id);
        this._activeId = this._lockedId = 0;
        this._proxyCancel.cancel();
        if (this._proxy && this._propsId)
            this._proxy.disconnect(this._propsId);
        this._proxy = null;
        this._propsId = 0;
    }

    _inWindow() {
        return this._deadline > 0 && Date.now() < this._deadline &&
            Main.screenShield.locked;
    }

    _sync() {
        const shield = Main.screenShield;
        if (shield.active && shield.locked) {
            if (this._sleepLock || this._sleeping)
                return; // the delay starts at resume
            if (this._deadline > 0)
                return; // already running for this lock
            this._deadline = Date.now() + DELAY_S * 1000;
            console.log(`[lock-screen-delay] locked: screen kept on for ${DELAY_S}s`);
            this._unveil();
            this._schedule(DELAY_S);
        } else if (shield.active) {
            // screen saver without lock: normal GNOME behaviour
            this._release();
            this._stop();
        } else {
            this._sleepLock = false;
            this._stop();
        }
    }

    _preparingForSleep() {
        if (this._sleeping)
            return true;
        try {
            const r = Gio.DBus.system.call_sync('org.freedesktop.login1',
                '/org/freedesktop/login1', 'org.freedesktop.DBus.Properties', 'Get',
                new GLib.Variant('(ss)', ['org.freedesktop.login1.Manager', 'PreparingForSleep']),
                null, Gio.DBusCallFlags.NONE, 500, null);
            return r.deepUnpack()[0].deepUnpack() === true;
        } catch (e) {
            console.error(`[lock-screen-delay] PreparingForSleep: ${e.message}`);
            return false;
        }
    }

    _schedule(seconds) {
        if (this._timerId)
            GLib.source_remove(this._timerId);
        this._timerId = GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, seconds, () => {
            this._timerId = 0;
            this._expire();
            return GLib.SOURCE_REMOVE;
        });
    }

    _stop() {
        if (this._timerId)
            GLib.source_remove(this._timerId);
        this._timerId = 0;
        this._deadline = 0;
    }

    _release() {
        if (!this._held)
            return;
        const emit = this._emit;
        this._held = null;
        this._emit = null;
        if (Main.screenShield.active) {
            console.log('[lock-screen-delay] emitting ActiveChanged(true): gsd-power blanks');
            emit('ActiveChanged', GLib.Variant.new('(b)', [true]));
        }
    }

    _unveil() {
        const shield = Main.screenShield;
        shield._shortLightbox?.lightOff();
        shield._longLightbox?.lightOff();
    }

    _onPowerSave(mode) {
        if (mode === 0 && this._sleepStart > 0 &&
            Date.now() - this._sleepStart < 15000) {
            console.log('[lock-screen-delay] screen woke up while suspending: forced off');
            this._setPowerSave(3);
            return;
        }
        if (mode === 0 || !this._inWindow())
            return;
        console.log(`[lock-screen-delay] PowerSaveMode=${mode} during the delay: turning back on`);
        this._setPowerSave(0);
        this._unveil();
    }

    _expire() {
        if (!Main.screenShield.locked)
            return;
        if (Date.now() < this._deadline - 1000) {
            // timer started before a resume: the delay was extended
            this._schedule(Math.ceil((this._deadline - Date.now()) / 1000));
            return;
        }
        const idle = global.backend.get_core_idle_monitor().get_idletime();
        if (idle < BLANK_IF_IDLE_MS) {
            this._schedule(RETRY_S);
            return;
        }
        this._deadline = 0;
        if (this._held)
            this._release();       // gsd-power blanks and handles wake-up
        else
            this._setPowerSave(3); // fallback
    }


    _setPowerSave(mode) {
        Gio.DBus.session.call(DC_NAME, DC_PATH,
            'org.freedesktop.DBus.Properties', 'Set',
            new GLib.Variant('(ssv)', [DC_NAME, 'PowerSaveMode',
                new GLib.Variant('i', mode)]),
            null, Gio.DBusCallFlags.NONE, -1, null,
            (c, res) => {
                try {
                    c.call_finish(res);
                } catch (e) {
                    console.error(`[lock-screen-delay] PowerSaveMode=${mode}: ${e.message}`);
                }
            });
    }
}
