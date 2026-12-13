Name:           iptsd
Version:        3
Release:        1.sl7.2.git3663e96%{?dist}
Summary:        Userspace daemon for Surface touch devices (SL7 QSPI touchpad fork)
License:        GPL-2.0-or-later
URL:            https://github.com/alex-lentz/iptsd
%global commit 3663e96e758145801c3cb1ce7c72f362d0d4a5f5
Source0:        https://github.com/alex-lentz/iptsd/archive/%{commit}/iptsd-%{commit}.tar.gz
# ItsLucas SL7 patch 0002: preserve contact and button state
Patch0:         0001-sl7-preserve-contact-and-button-state.patch
# Preset 045E:0C77 from ItsLucas/surface-laptop-7-linux-maintenance
Source1:        surface-laptop-7-qspi.conf

BuildRequires:  meson ninja-build gcc-c++
BuildRequires:  pkgconfig(systemd) pkgconfig(udev) systemd-rpm-macros
BuildRequires:  cli11-devel eigen3-devel fmt-devel spdlog-devel inih-devel
BuildRequires:  guidelines-support-library-devel

%description
iptsd processes raw touch data (heatmaps) from Microsoft Surface touch devices
and exposes them as Linux multitouch input devices. This build carries the
Surface Laptop 7 QSPI touchpad (045E:0C77) changes.

%prep
%autosetup -p1 -n iptsd-%{commit}
cp %{SOURCE1} etc/presets/
# Fedora's GSL only ships a CMake config; it is header-only.
mkdir -p .pc
printf 'Name: Microsoft.GSL\nDescription: GSL\nVersion: 4.2.0\nCflags:\n' > .pc/Microsoft.GSL.pc

%build
export PKG_CONFIG_PATH=$PWD/.pc
%meson -Dservice_manager=systemd -Dsample_config=true -Ddebug_tools=calibrate,dump,perf
%meson_build

%install
%meson_install

%post
%systemd_post 'iptsd@.service'
udevadm control --reload >/dev/null 2>&1 || :
udevadm trigger --action=add --subsystem-match=hidraw >/dev/null 2>&1 || :

%preun
%systemd_preun 'iptsd@*.service'

%postun
udevadm control --reload >/dev/null 2>&1 || :

%files
%license LICENSE
%config(noreplace) %{_sysconfdir}/iptsd.conf
%dir %{_sysconfdir}/iptsd.d
%{_bindir}/iptsd*
%{_datadir}/iptsd/
%{_unitdir}/iptsd@.service
%{_udevrulesdir}/50-iptsd.rules
%{_prefix}/lib/systemd/system-sleep/iptsd

%changelog
* Fri Nov 06 2026 SL7 Fedora - 3-1.sl7.2.git3663e96
- Rebuild for Fedora 45 (the fc44 build was removed by the system upgrade)
- Add ItsLucas SL7 patch 0002 and the surface-laptop-7-qspi preset
