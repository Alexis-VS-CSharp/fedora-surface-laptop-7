Name:           sl7-keeper
Version:        1.0
Release:        3%{?dist}
Summary:        Re-applies the Surface Laptop 7 patches after Fedora updates
License:        MIT
URL:            https://github.com/Alexis-VS-CSharp/fedora-surface-laptop-7
Source0:        sl7-keeper
Source1:        sl7-keeper.service
Source2:        sl7-keeper.path
Source3:        sl7-keeper.sysusers
Source4:        90-sl7-keeper.preset
Source10:       face-unlock-row.patch
Source20:       boxes-same-arch.patch
Source21:       gnome-boxes-sl7-aarch64.patch
Source22:       gnome-boxes-sl7-eject-resize.patch
Source30:       libcamera-simple-stale-link-flags.patch
BuildArch:      noarch
BuildRequires:  systemd-rpm-macros
Requires:       NetworkManager rpm-build dnf5-plugins cpio python3 libnotify util-linux procps-ng
%{?sysusers_requires_compat}

%description
GNOME Settings (face unlock row) and GNOME Boxes (aarch64 fixes) carry SL7
patches. When Fedora ships a new version of one of them, sl7-keeper downloads
the new Fedora source package, applies the SL7 patches, rebuilds it as an
unprivileged user and installs it. If the patches no longer apply, the Fedora
version stays and a notification is shown.

%prep

%build

%install
install -D -m755 %{SOURCE0} %{buildroot}%{_libexecdir}/sl7-keeper
install -D -m644 %{SOURCE1} %{buildroot}%{_unitdir}/sl7-keeper.service
install -D -m644 %{SOURCE2} %{buildroot}%{_unitdir}/sl7-keeper.path
install -D -m644 %{SOURCE3} %{buildroot}%{_sysusersdir}/sl7-keeper.conf
install -D -m644 %{SOURCE4} %{buildroot}%{_presetdir}/90-sl7-keeper.preset
P=%{buildroot}%{_datadir}/sl7-keeper/patched
install -D -m644 %{SOURCE10} $P/gnome-control-center/face-unlock-row.patch
install -D -m644 %{SOURCE20} $P/gnome-boxes/boxes-same-arch.patch
install -D -m644 %{SOURCE21} $P/gnome-boxes/gnome-boxes-sl7-aarch64.patch
install -D -m644 %{SOURCE22} $P/gnome-boxes/gnome-boxes-sl7-eject-resize.patch
install -D -m644 %{SOURCE30} $P/libcamera/libcamera-simple-stale-link-flags.patch
install -d -m755 %{buildroot}%{_localstatedir}/cache/sl7-keeper %{buildroot}%{_sharedstatedir}/sl7-keeper

%pre
%sysusers_create_compat %{SOURCE3}

%post
%systemd_post sl7-keeper.path sl7-keeper.service

%preun
%systemd_preun sl7-keeper.path sl7-keeper.service

%files
%{_libexecdir}/sl7-keeper
%{_unitdir}/sl7-keeper.service
%{_unitdir}/sl7-keeper.path
%{_sysusersdir}/sl7-keeper.conf
%{_presetdir}/90-sl7-keeper.preset
%{_datadir}/sl7-keeper/
%dir %attr(0755,sl7-build,sl7-build) %{_localstatedir}/cache/sl7-keeper
%dir %{_sharedstatedir}/sl7-keeper

%changelog
* Thu Dec 17 2026 SL7 Fedora <sl7-fedora@localhost> - 1.0-3
- Do not pull network-online.target into the boot (login screen up to 60 s late
  without network): wait for the network in the script, only when needed
- A failed download is retried next time instead of being recorded as a failed build

* Tue Dec 15 2026 SL7 Fedora <sl7-fedora@localhost> - 1.0-2
- Keep libcamera patched: the simple pipeline no longer trusts cached link flags
  (camera "busy" after using the other camera, both share msm_csid0)

* Sun Dec 13 2026 SL7 Fedora <sl7-fedora@localhost> - 1.0-1
- Initial package
