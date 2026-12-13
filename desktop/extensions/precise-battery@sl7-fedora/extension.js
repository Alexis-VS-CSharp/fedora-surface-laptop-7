// SPDX-License-Identifier: MIT
// Precise Battery - battery icon in 5 % steps (GNOME only has 10 % steps).
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import UPower from 'gi://UPowerGlib';

import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';

const STEP = 5;

export default class PreciseBatteryExtension extends Extension {
    enable() {
        this._icons = this.dir.get_child('icons');
        this._waitId = 0;

        // _system is created at the end of QuickSettings._setupIndicators(), which
        // is asynchronous: wait for it if it does not exist yet.
        if (!this._tryHook()) {
            this._waitId = GLib.timeout_add(GLib.PRIORITY_DEFAULT, 100, () => {
                if (this._tryHook()) {
                    this._waitId = 0;
                    return GLib.SOURCE_REMOVE;
                }
                return GLib.SOURCE_CONTINUE;
            });
        }
    }

    disable() {
        if (this._waitId) {
            GLib.source_remove(this._waitId);
            this._waitId = 0;
        }

        if (this._system) {
            this._proxy.disconnectObject(this);
            // Remove the instance override: _sync is the prototype's again...
            delete this._system._sync;
            // ...and put back the original icon (battery-level-N0-*-symbolic) in the
            // menu, then, through notify::gicon, in the panel.
            this._toggle._sync();
            this._system._sync();
        }

        this._system = null;
        this._toggle = null;
        this._proxy = null;
        this._icons = null;
    }

    _tryHook() {
        const system = Main.panel.statusArea.quickSettings?._system;
        const toggle = system?._systemItem?.powerToggle;
        if (!toggle?._proxy)
            return false;

        this._system = system;
        this._toggle = toggle;
        this._proxy = toggle._proxy;

        // The shell syncs the indicator again when the toggle's gicon changes
        // (10 % steps): apply our icon after it.
        const origSync = Object.getPrototypeOf(system)._sync;
        const ext = this;
        system._sync = function () {
            origSync.call(this);
            ext._apply();
        };

        // St.Icon ignores a gicon equal to the current one, so between two 10 %
        // steps the indicator is not notified: listen to UPower directly.
        // Connected after the PowerToggle handler, so it runs after it.
        this._proxy.connectObject('g-properties-changed', () => this._apply(), this);

        this._apply();
        return true;
    }

    _iconName() {
        const {Percentage: percentage, State: state} = this._proxy;
        const level = Math.min(100, Math.max(0, Math.round(percentage / STEP) * STEP));

        // Full: same rule as the shell, but on the real percentage, so that
        // "charged" is not shown at 98 % because of rounding.
        if (state === UPower.DeviceState.FULLY_CHARGED ||
            (state === UPower.DeviceState.CHARGING && percentage >= 100))
            return 'precise-battery-level-100-charged-symbolic';

        let suffix = '';
        if (state === UPower.DeviceState.CHARGING)
            suffix = '-charging';
        else if (state === UPower.DeviceState.PENDING_CHARGE &&
                 this._proxy.ChargeThresholdEnabled)
            suffix = '-plugged-in';

        return `precise-battery-level-${level}${suffix}-symbolic`;
    }

    _apply() {
        if (!this._system || !this._toggle.visible || !this._proxy.IsPresent)
            return;

        if (this._applying)
            return;

        const file = this._icons.get_child(`${this._iconName()}.svg`);
        if (!file.query_exists(null))
            return; // keep the shell's icon

        // The name ends in -symbolic.svg: St recolours it like a theme icon
        // (text colour, success/warning/error classes).
        // fallback_icon_name stays the one set by the shell.
        const gicon = new Gio.FileIcon({file});
        this._applying = true;
        try {
            // "Battery" button of the quick settings menu. Its
            // notify::gicon runs _system._sync again, hence the guard.
            if (!this._toggle.gicon?.equal(gicon))
                this._toggle.gicon = gicon;
            this._system._indicator.gicon = gicon;
        } finally {
            this._applying = false;
        }
    }
}
