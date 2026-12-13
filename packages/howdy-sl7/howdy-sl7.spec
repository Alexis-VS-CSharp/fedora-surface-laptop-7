Name:           howdy-sl7
Version:        1.0
Release:        1%{?dist}
Summary:        Surface Laptop 7 IR camera (VD55G0) support for Howdy face unlock
License:        MIT AND GPL-2.0-only
BuildArch:      noarch
Source0:        vd55g0_reader.py
Source1:        howdy-sl7-integrate
Requires:       howdy python3-numpy v4l-utils kernel-sl7 sl7-base

%description
Lets Howdy use the Surface Laptop 7 Windows Hello IR camera (ST VD55G0 driven
by the vd55g0 kernel driver of kernel-sl7): a Howdy recorder reading the
Y10P stream through CAMSS, its integration into Howdy (re-applied after every
Howdy update).
The sensor firmware patch comes from Windows: run `sudo sl7-firmware` (sl7-base).

%install
install -D -m644 %{SOURCE0} %{buildroot}%{_datadir}/howdy-sl7/vd55g0_reader.py
install -D -m755 %{SOURCE1} %{buildroot}%{_libexecdir}/howdy-sl7-integrate

%triggerin -- howdy
%{_libexecdir}/howdy-sl7-integrate || :

%post
%{_libexecdir}/howdy-sl7-integrate || :

%files
%{_datadir}/howdy-sl7
%{_libexecdir}/howdy-sl7-integrate

%changelog
* Sun Dec 13 2026 SL7 Fedora - 1.0-1
- First version
