Name:           surface-kbd-autolight
Version:        1.0
Release:        2.sl7%{?dist}
Summary:        Automatic Surface keyboard backlight from the ambient light sensor
License:        MIT
BuildArch:      noarch
Source0:        surface-kbd-autolight
Source1:        surface-kbd-autolight.service
Source2:        surface-kbd-autolight.default
BuildRequires:  systemd-rpm-macros
Requires:       python3 python3-gobject sl7-sensors

%description
Turns the Surface Laptop 7 keyboard backlight on in the dark and off in
bright light, using the ambient light sensor exposed by sl7-sensors and the
keyboard's HID backlight report (consumer usage 0x7B).

%install
install -D -m755 %{SOURCE0} %{buildroot}%{_libexecdir}/surface-kbd-autolight
install -D -m644 %{SOURCE1} %{buildroot}%{_unitdir}/surface-kbd-autolight.service
install -D -m644 %{SOURCE2} %{buildroot}%{_sysconfdir}/default/surface-kbd-autolight

%post
%systemd_post surface-kbd-autolight.service

%preun
%systemd_preun surface-kbd-autolight.service

%postun
%systemd_postun_with_restart surface-kbd-autolight.service

%files
%{_libexecdir}/surface-kbd-autolight
%{_unitdir}/surface-kbd-autolight.service
%config(noreplace) %{_sysconfdir}/default/surface-kbd-autolight

%changelog
* Fri Dec 04 2026 SL7 Fedora - 1.0-2.sl7
- Handle the keyboard backlight key (KEY_KBDILLUMTOGGLE/UP/DOWN)

* Fri Dec 04 2026 SL7 Fedora - 1.0-1.sl7
- Initial package
