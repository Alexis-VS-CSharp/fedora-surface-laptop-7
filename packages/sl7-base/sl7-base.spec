Name:           sl7-base
Version:        1.0
Release:        1%{?dist}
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
Requires:       iptsd dracut python3 util-linux

%description
Surface Laptop 7 defaults: keyboard drivers in the initramfs (LUKS prompt),
s2idle sleep, iptsd kept running for the QSPI touchpad, touchpad tuning and a
resume hook re-binding the touchpad only if it failed to come back.

sl7-firmware copies the non-redistributable Microsoft/Qualcomm firmware
(GPU, audio/battery DSP, video, IR camera patch, sensor configuration) from
your own Windows installation.

%install
install -D -m644 %{SOURCE0} %{buildroot}%{_prefix}/lib/dracut/dracut.conf.d/90-sl7-keyboard.conf
install -D -m644 %{SOURCE1} %{buildroot}%{_prefix}/lib/systemd/sleep.conf.d/90-sl7-s2idle.conf
install -D -m644 %{SOURCE2} %{buildroot}%{_prefix}/lib/systemd/system/iptsd@.service.d/50-sl7.conf
install -D -m644 %{SOURCE3} %{buildroot}%{_prefix}/lib/udev/rules.d/60-sl7-iptsd.rules
install -D -m644 %{SOURCE4} %{buildroot}%{_sysconfdir}/iptsd.d/90-sl7-touchpad.conf
install -D -m755 %{SOURCE5} %{buildroot}%{_prefix}/lib/systemd/system-sleep/sl7-trackpad-rebind
install -D -m755 %{SOURCE6} %{buildroot}%{_bindir}/sl7-firmware
install -D -m755 %{SOURCE7} %{buildroot}%{_bindir}/sl7-ir-firmware
install -D -m644 %{SOURCE8} %{buildroot}%{_unitdir}/sl7-firmware.service
install -D -m644 %{SOURCE9} %{buildroot}%{_presetdir}/90-sl7.preset
install -D -m755 %{SOURCE12} %{buildroot}%{_prefix}/lib/kernel/install.d/91-sl7-cmdline.install
install -D -m644 %{SOURCE11} %{buildroot}%{_datadir}/sl7-base/copy-sl7-firmware.ps1
install -D -m644 %{SOURCE10} %{buildroot}%{_datadir}/dnf5/libdnf.conf.d/90-sl7-no-fedora-kernel.conf

%post
%systemd_post sl7-firmware.service

%preun
%systemd_preun sl7-firmware.service

%files
%{_prefix}/lib/dracut/dracut.conf.d/90-sl7-keyboard.conf
%{_prefix}/lib/systemd/sleep.conf.d/90-sl7-s2idle.conf
%{_prefix}/lib/systemd/system/iptsd@.service.d/50-sl7.conf
%{_prefix}/lib/udev/rules.d/60-sl7-iptsd.rules
%config(noreplace) %{_sysconfdir}/iptsd.d/90-sl7-touchpad.conf
%{_prefix}/lib/systemd/system-sleep/sl7-trackpad-rebind
%{_bindir}/sl7-firmware
%{_bindir}/sl7-ir-firmware
%{_unitdir}/sl7-firmware.service
%{_presetdir}/90-sl7.preset
%{_datadir}/dnf5/libdnf.conf.d/90-sl7-no-fedora-kernel.conf
%{_datadir}/sl7-base/
%{_prefix}/lib/kernel/install.d/91-sl7-cmdline.install

%changelog
* Sun Dec 13 2026 SL7 Fedora - 1.0-1
- First version
