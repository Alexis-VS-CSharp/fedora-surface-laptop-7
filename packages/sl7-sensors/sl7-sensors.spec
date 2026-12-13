%global privlib /usr/lib/sl7-sensors
%global debug_package %{nil}

Name:           sl7-sensors
Version:        1.1.0
Release:        1%{?dist}
Summary:        Ambient light / color sensor support for Surface Laptop 7 (X Elite)
License:        MIT AND BSD-3-Clause
URL:            https://github.com/valeronm/sl7-sensors
# tarball made by build-all.sh: git clone --recursive --branch v1.1.0 (includes the fastrpc submodule)
Source0:        %{name}-%{version}.tar.gz
ExclusiveArch:  aarch64

BuildRequires:  autoconf automake libtool pkgconf-pkg-config gcc make
BuildRequires:  libbsd-devel libyaml-devel chrpath
BuildRequires:  systemd-rpm-macros
Requires:       python3 python3-gobject

%description
FastRPC file service (adsprpcd attached to the ADSP sensors PD) serving the
Qualcomm Sensor Core configuration extracted from the local Windows
partition, plus a net.hadess.SensorProxy D-Bus daemon so GNOME
auto-brightness works on the Surface Laptop 7.

%prep
%autosetup -n %{name}-%{version}

%build
cd fastrpc
autoreconf -fi
%configure --disable-dependency-tracking
%make_build

%install
install -D -m755 fastrpc/src/adsprpcd %{buildroot}%{privlib}/adsprpcd
install -m644 fastrpc/src/.libs/libadsprpc.so.1.0.0 %{buildroot}%{privlib}/libadsprpc.so.1
install -m644 fastrpc/src/.libs/libadsp_default_listener.so.1.0.0 %{buildroot}%{privlib}/libadsp_default_listener.so.1
for f in %{buildroot}%{privlib}/adsprpcd %{buildroot}%{privlib}/lib*.so.1; do chrpath -d $f || true; done
install -D -m755 sl7-sensors %{buildroot}%{_bindir}/sl7-sensors
for f in setup read-sensor sensor-proxy backlight-resync; do install -m755 $f %{buildroot}%{privlib}/$f; done
install -m644 ssc.py %{buildroot}%{privlib}/ssc.py
install -D -m644 sl7-sensors.service %{buildroot}%{_unitdir}/sl7-sensors.service
install -D -m644 sl7-sensor-proxy.service %{buildroot}%{_unitdir}/sl7-sensor-proxy.service
install -D -m644 sl7-backlight-resync.service %{buildroot}%{_userunitdir}/sl7-backlight-resync.service
install -D -m644 99-sl7-sensors.rules %{buildroot}%{_udevrulesdir}/99-sl7-sensors.rules
install -D -m644 default/sl7-sensor-proxy %{buildroot}%{_sysconfdir}/default/sl7-sensor-proxy
install -D -m644 sl7-sensors-dbus.conf %{buildroot}%{_datadir}/dbus-1/system.d/sl7-sensors-dbus.conf
install -D -m644 debian/sl7-sensors.tmpfiles %{buildroot}%{_tmpfilesdir}/sl7-sensors.conf
install -D -m644 sl7-sensors.1 %{buildroot}%{_mandir}/man1/sl7-sensors.1
install -d %{buildroot}/var/lib/sl7-sensors

%post
%systemd_post sl7-sensor-proxy.service
%systemd_user_post sl7-backlight-resync.service
%tmpfiles_create sl7-sensors.conf
udevadm control --reload >/dev/null 2>&1 || :

%preun
%systemd_preun sl7-sensors.service sl7-sensor-proxy.service
%systemd_user_preun sl7-backlight-resync.service

%postun
%systemd_postun_with_restart sl7-sensor-proxy.service

%files
%license LICENSE
%doc README.md protocol/README.md
%{_bindir}/sl7-sensors
%{privlib}
%{_unitdir}/sl7-sensors.service
%{_unitdir}/sl7-sensor-proxy.service
%{_userunitdir}/sl7-backlight-resync.service
%{_udevrulesdir}/99-sl7-sensors.rules
%config(noreplace) %{_sysconfdir}/default/sl7-sensor-proxy
%{_datadir}/dbus-1/system.d/sl7-sensors-dbus.conf
%{_tmpfilesdir}/sl7-sensors.conf
%{_mandir}/man1/sl7-sensors.1*
%dir /var/lib/sl7-sensors

%changelog
* Thu Dec 03 2026 SL7 Fedora - 1.1.0-1
- Package valeronm/sl7-sensors v1.1.0+2 for Fedora aarch64
