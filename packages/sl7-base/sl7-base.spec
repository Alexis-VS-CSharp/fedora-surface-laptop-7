Name:           sl7-base
Version:        1.0
Release:        9%{?dist}
Summary:        Base system settings for the Microsoft Surface Laptop 7
License:        MIT
BuildRequires:  systemd-rpm-macros
BuildArch:      noarch
Source0:        90-sl7-keyboard.conf
Source1:        90-sl7-s2idle.conf
Source2:        iptsd-sl7.conf
Source3:        60-sl7-iptsd.rules
Source4:        90-sl7-touchpad.conf
Source5:        sl7-trackpad-rebind
Source6:        sl7-firmware
Source7:        sl7-ir-firmware
Source8:        sl7-firmware.service
Source9:        90-sl7.preset
Source10:       90-sl7-no-fedora-kernel.conf
Source11:       copy-sl7-firmware.ps1
Source12:       91-sl7-cmdline.install
Source13:       90-sl7-firmware.conf
Source14:       copy-sl7-firmware.cmd
Source15:       sl7-firmware-initramfs.service
Source16:       sl7-bt-address
Source17:       sl7-bt-address.service
Source18:       90-sl7-cpufreq.conf
Source19:       04-iscsi
Requires:       iptsd dracut python3 util-linux device-mapper bluez
# Wi-Fi: the board data of the Surface Laptop 7 (17cb:1107, board-id 255) is in
# board-2.bin only from linux-firmware 20261124 (missing in the Fedora 45 release one)
Requires:       atheros-firmware >= 20261124

%description
Surface Laptop 7 defaults: keyboard drivers in the initramfs (LUKS prompt),
s2idle sleep, iptsd kept running for the QSPI touchpad, touchpad tuning and a
resume hook re-binding the touchpad only if it failed to come back.

sl7-firmware copies the non-redistributable Microsoft/Qualcomm firmware
(GPU, audio/battery DSP, video, IR camera patch, sensor configuration) from
your own Windows installation.

%install
install -D -m644 %{SOURCE0} %{buildroot}%{_prefix}/lib/dracut/dracut.conf.d/90-sl7-keyboard.conf
install -D -m644 %{SOURCE13} %{buildroot}%{_prefix}/lib/dracut/dracut.conf.d/90-sl7-firmware.conf
install -D -m644 %{SOURCE1} %{buildroot}%{_prefix}/lib/systemd/sleep.conf.d/90-sl7-s2idle.conf
install -D -m644 %{SOURCE2} %{buildroot}%{_prefix}/lib/systemd/system/iptsd@.service.d/50-sl7.conf
install -D -m644 %{SOURCE3} %{buildroot}%{_prefix}/lib/udev/rules.d/60-sl7-iptsd.rules
install -D -m644 %{SOURCE4} %{buildroot}%{_sysconfdir}/iptsd.d/90-sl7-touchpad.conf
install -D -m755 %{SOURCE5} %{buildroot}%{_prefix}/lib/systemd/system-sleep/sl7-trackpad-rebind
install -D -m755 %{SOURCE6} %{buildroot}%{_bindir}/sl7-firmware
install -D -m755 %{SOURCE7} %{buildroot}%{_bindir}/sl7-ir-firmware
install -D -m644 %{SOURCE8} %{buildroot}%{_unitdir}/sl7-firmware.service
install -D -m644 %{SOURCE15} %{buildroot}%{_unitdir}/sl7-firmware-initramfs.service
install -D -m755 %{SOURCE16} %{buildroot}%{_libexecdir}/sl7-bt-address
install -D -m644 %{SOURCE17} %{buildroot}%{_unitdir}/sl7-bt-address.service
install -d %{buildroot}%{_sharedstatedir}/sl7-firmware
install -D -m644 %{SOURCE18} %{buildroot}%{_prefix}/lib/modules-load.d/90-sl7-cpufreq.conf
install -D -m755 %{SOURCE19} %{buildroot}%{_sysconfdir}/NetworkManager/dispatcher.d/04-iscsi
install -D -m644 %{SOURCE9} %{buildroot}%{_presetdir}/90-sl7.preset
install -D -m755 %{SOURCE12} %{buildroot}%{_prefix}/lib/kernel/install.d/91-sl7-cmdline.install
install -D -m644 %{SOURCE11} %{buildroot}%{_datadir}/sl7-base/copy-sl7-firmware.ps1
install -D -m644 %{SOURCE14} %{buildroot}%{_datadir}/sl7-base/copy-sl7-firmware.cmd
install -D -m644 %{SOURCE10} %{buildroot}%{_datadir}/dnf5/libdnf.conf.d/90-sl7-no-fedora-kernel.conf

%post
%systemd_post sl7-firmware.service sl7-firmware-initramfs.service sl7-bt-address.service
# 1.0-4 and older: the firmware is there but not the new marker; do not copy it again
if [ $1 -gt 1 ] && [ -f %{_prefix}/lib/firmware/updates/qcom/x1e80100/microsoft/Romulus/qcadsp8380.mbn ]; then
	touch %{_sharedstatedir}/sl7-firmware/done
fi

%preun
%systemd_preun sl7-firmware.service sl7-firmware-initramfs.service sl7-bt-address.service

%files
%{_prefix}/lib/dracut/dracut.conf.d/90-sl7-keyboard.conf
%{_prefix}/lib/dracut/dracut.conf.d/90-sl7-firmware.conf
%{_prefix}/lib/systemd/sleep.conf.d/90-sl7-s2idle.conf
%{_prefix}/lib/systemd/system/iptsd@.service.d/50-sl7.conf
%{_prefix}/lib/udev/rules.d/60-sl7-iptsd.rules
%config(noreplace) %{_sysconfdir}/iptsd.d/90-sl7-touchpad.conf
%{_prefix}/lib/systemd/system-sleep/sl7-trackpad-rebind
%{_bindir}/sl7-firmware
%{_bindir}/sl7-ir-firmware
%{_unitdir}/sl7-firmware.service
%{_unitdir}/sl7-firmware-initramfs.service
%{_unitdir}/sl7-bt-address.service
%{_libexecdir}/sl7-bt-address
%dir %{_sharedstatedir}/sl7-firmware
%{_presetdir}/90-sl7.preset
%{_sysconfdir}/NetworkManager/dispatcher.d/04-iscsi
%{_prefix}/lib/modules-load.d/90-sl7-cpufreq.conf
%{_datadir}/dnf5/libdnf.conf.d/90-sl7-no-fedora-kernel.conf
%{_datadir}/sl7-base/
%{_prefix}/lib/kernel/install.d/91-sl7-cmdline.install

%changelog
* Thu Dec 17 2026 SL7 Fedora - 1.0-9
- Login screen no longer waits for the network: NetworkManager's 04-iscsi hook only
  reloads iscsi.service when it is running

* Tue Dec 15 2026 SL7 Fedora - 1.0-8
- Load scmi-cpufreq at boot (no CPU frequency scaling without it)
- sl7-firmware --boot: starting the CDSP alone no longer restarts sl7-sensors without
  /dev/fastrpc-adsp (it still fail-looped when booted from USB-C)
- sl7-firmware --boot: never stop the ADSP kept from UEFI. The stop fails (-22) after
  the kernel closed its channels: no battery, charger or USB-C until the next boot

* Tue Dec 15 2026 SL7 Fedora - 1.0-7
- sl7-firmware --boot: no sensor service restart while /dev/fastrpc-adsp is missing
  (sl7-sensors fail-looped into start-limit-hit when booted from USB-C)
- sl7-firmware: log the IR camera reprobe in the service journal

* Mon Dec 14 2026 SL7 Fedora - 1.0-6
- sl7-firmware: probe the IR camera again once its firmware patch is there (the
  driver had failed with -ENOENT, keeping the RGB camera unlinked too)
- sl7-firmware --boot: restart the ADSP kept from UEFI with the Windows firmware
  (audio, sensors, battery) unless the boot disk is on a USB-C port
  (sl7.no-adsp-restart to never do it), then restart the sensor services

* Mon Dec 14 2026 SL7 Fedora - 1.0-5
- sl7-firmware.service runs again at the next boot when interrupted: condition on
  /var/lib/sl7-firmware/done, written as the last step (was: firmware file present)
- sl7-firmware: timeout on every step, TimeoutStartSec 90 s, mounts under
  /run/sl7-firmware always undone (also on SIGTERM; stale ones cleaned at start),
  firmware files copied atomically
- At boot the initramfs is rebuilt by sl7-firmware-initramfs.service, outside the
  boot path, until it succeeds
- sl7-bt-address.service: stable Bluetooth address if the controller has none

* Mon Dec 14 2026 SL7 Fedora - 1.0-4
- sl7-firmware.service no longer hangs 5 min at boot: the sensor services are
  restarted without waiting (they are ordered after sl7-firmware.service)
- Require atheros-firmware >= 20261124 (Wi-Fi board data of the Surface Laptop 7)

* Mon Dec 14 2026 SL7 Fedora - 1.0-3
- sl7-firmware also finds the firmware on USB sticks filled by copy-sl7-firmware
  (FAT/exFAT/NTFS, Ventoy data partition included)
- copy-sl7-firmware.ps1 is interactive (drive choice, checks), copy-sl7-firmware.cmd launcher

* Mon Dec 14 2026 SL7 Fedora - 1.0-2
- Put the DSP/GPU firmware copied by sl7-firmware in the initramfs

* Sun Dec 13 2026 SL7 Fedora - 1.0-1
- First version
