# Source0 is made by build-all.sh: tar -C desktop/extensions -cJf sl7-gnome-extensions.tar.xz .
Name:           sl7-gnome-extensions
Version:        1.0
Release:        2%{?dist}
Summary:        GNOME Shell extensions for the Surface Laptop 7 (battery icon, lock screen)
License:        MIT
URL:            https://github.com/Alexis-VS-CSharp/fedora-surface-laptop-7
Source0:        sl7-gnome-extensions.tar.xz
Source1:        zz_sl7-gnome-extensions.gschema.override
BuildArch:      noarch
Requires:       gnome-shell >= 51

%description
precise-battery@sl7-fedora: battery icon in 5 % steps, also on the lock screen.
lock-screen-delay@sl7-fedora: the lock screen stays visible for 5 minutes
without fading to black, and the screen goes black immediately on suspend.
Both are enabled by default.

%prep
%setup -q -c

%build

%install
for e in precise-battery@sl7-fedora lock-screen-delay@sl7-fedora; do
    install -d %{buildroot}%{_datadir}/gnome-shell/extensions/$e
    cp -a $e/. %{buildroot}%{_datadir}/gnome-shell/extensions/$e/
done
install -D -m644 %{SOURCE1} %{buildroot}%{_datadir}/glib-2.0/schemas/zz_sl7-gnome-extensions.gschema.override

%files
%{_datadir}/gnome-shell/extensions/precise-battery@sl7-fedora/
%{_datadir}/gnome-shell/extensions/lock-screen-delay@sl7-fedora/
%{_datadir}/glib-2.0/schemas/zz_sl7-gnome-extensions.gschema.override

%changelog
* Tue Dec 15 2026 SL7 Fedora <sl7-fedora@localhost> - 1.0-2
- Override renamed zz_: Fedora's org.gnome.shell override replaced our extension list

* Sun Dec 13 2026 SL7 Fedora <sl7-fedora@localhost> - 1.0-1
- Initial package
