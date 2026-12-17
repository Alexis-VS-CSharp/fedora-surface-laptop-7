Name:           howdy-sl7
Version:        1.0
Release:        3%{?dist}
Summary:        Surface Laptop 7 IR camera (VD55G0) support for Howdy face unlock
License:        MIT AND GPL-2.0-only
BuildArch:      noarch
Source0:        vd55g0_reader.py
Source1:        howdy-sl7-integrate
Source2:        howdy-sl7.cil
Requires:       howdy python3-numpy v4l-utils kernel-sl7 sl7-base
Requires:       selinux-policy-targeted
Requires(post): policycoreutils selinux-policy-targeted
Requires(postun): policycoreutils

%description
Lets Howdy use the Surface Laptop 7 Windows Hello IR camera (ST VD55G0 driven
by the vd55g0 kernel driver of kernel-sl7): a Howdy recorder reading the
Y10P stream through CAMSS, its integration into Howdy (re-applied after every
Howdy update).
The sensor firmware patch comes from Windows: run `sudo sl7-firmware` (sl7-base).

%install
install -D -m644 %{SOURCE0} %{buildroot}%{_datadir}/howdy-sl7/vd55g0_reader.py
install -D -m755 %{SOURCE1} %{buildroot}%{_libexecdir}/howdy-sl7-integrate
install -D -m644 %{SOURCE2} %{buildroot}%{_datadir}/selinux/packages/howdy-sl7.cil

%triggerin -- howdy
%{_libexecdir}/howdy-sl7-integrate || :

%post
%{_libexecdir}/howdy-sl7-integrate || :
# face unlock on the lock and login screens (loads the policy only if SELinux is on)
semodule -s targeted -i %{_datadir}/selinux/packages/howdy-sl7.cil || :

%postun
if [ $1 -eq 0 ]; then
	semodule -s targeted -r howdy-sl7 || :
fi

%files
%{_datadir}/howdy-sl7
%{_datadir}/selinux/packages/howdy-sl7.cil
%{_libexecdir}/howdy-sl7-integrate

%changelog
* Thu Dec 17 2026 SL7 Fedora - 1.0-3
- SELinux module: let GDM map the video devices, face unlock was refused on the
  lock screen (it worked with sudo only)

* Tue Dec 15 2026 SL7 Fedora - 1.0-2
- howdy-sl7-integrate: find Howdy in /usr/lib/python3.X/site-packages (it looked
  only in /usr/local, so the IR camera was never wired: "code 14" in Face Unlock)

* Sun Dec 13 2026 SL7 Fedora - 1.0-1
- First version
