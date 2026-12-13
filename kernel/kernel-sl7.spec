# Binary packaging of the kernel built by build-kernel.sh (source: Ubuntu
# tag Ubuntu-7.3.0-5.5 + the patches in kernel/patches, config-7.3.0-rc3-sl7).
%{!?sl7_kver: %global sl7_kver 7.3.0-rc3-sl7}
%global debug_package %{nil}
%global __strip /bin/true
%global _build_id_links none

Name:           kernel-sl7
Version:        7.3.0~rc3
Release:        1%{?dist}
Summary:        Linux kernel for the Microsoft Surface Laptop 7 (Snapdragon X Elite)
License:        GPL-2.0-only
URL:            https://github.com/
ExclusiveArch:  aarch64
AutoReqProv:    no
Provides:       kernel-uname-r = %{sl7_kver}
Provides:       installonlypkg(kernel)
Requires(posttrans): systemd-udev dracut grubby
Requires(preun): systemd-udev

%description
Linux %{sl7_kver} for the Surface Laptop 7 (13.8" romulus13 and 15" romulus15):
Ubuntu 7.3 base + the ItsLucas SL7 series (QSPI touchpad, Wi-Fi), DSP attach
series (EL2/KVM), pmic_glink/RTC fixes, USB-C orientation fix (ps883x),
VD55G0 IR camera driver and device trees with the RGB/IR cameras and the
13.8" I2C touchscreen. Normal boot uses a stubble image that picks the right
device tree; /lib/modules/%{sl7_kver}/Image-el2 is for the optional EL2 mode.

%install
mkdir -p %{buildroot}
cp -a %{sl7_stage}/. %{buildroot}/

%posttrans
/usr/bin/kernel-install add %{sl7_kver} /lib/modules/%{sl7_kver}/vmlinuz || exit $?

%preun
/usr/bin/kernel-install remove %{sl7_kver} || exit $?

%files
/lib/modules/%{sl7_kver}

%changelog
* Sun Dec 13 2026 SL7 Fedora - 7.3.0~rc3-1
- First kernel-sl7 package
