# Binary packaging of the kernel built by build-kernel.sh (source: Ubuntu
# tag Ubuntu-7.3.0-5.5 + the patches in kernel/patches, config-7.3.0-rc3-sl7.aarch64).
%{!?sl7_kver: %global sl7_kver 7.3.0-rc3-sl7.aarch64}
%global debug_package %{nil}
%global __strip /bin/true
%global _build_id_links none

Name:           kernel-sl7
Version:        7.3.0~rc3
Release:        6%{?dist}
Summary:        Linux kernel for the Microsoft Surface Laptop 7 (Snapdragon X Elite)
License:        GPL-2.0-only
URL:            https://github.com/Alexis-VS-CSharp/fedora-surface-laptop-7
ExclusiveArch:  aarch64
AutoReqProv:    no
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
# Boot loader entry template, as in Fedora's kernel-core: 51-dracut-rescue.install
# copies it for the rescue entry and fails (failing the whole dnf/anaconda
# transaction) when it is missing.
. /etc/os-release
cat > %{buildroot}/lib/modules/%{sl7_kver}/bls.conf <<BLS
title ${NAME} (%{sl7_kver}) ${VERSION_ID}
version %{sl7_kver}
linux /vmlinuz-%{sl7_kver}
initrd /initramfs-%{sl7_kver}.img
options \$kernelopts
grub_users \$grub_users
grub_arg --unrestricted
grub_class ${ID}
BLS

%posttrans
/usr/bin/kernel-install add %{sl7_kver} /lib/modules/%{sl7_kver}/vmlinuz || exit $?

%preun
/usr/bin/kernel-install remove %{sl7_kver} || exit $?

%files
/lib/modules/%{sl7_kver}

%changelog
* Tue Dec 15 2026 SL7 Fedora - 7.3.0~rc3-6
- SELinux is the default LSM (the Ubuntu config had AppArmor: SELinux never started)
- Video decoder (Iris) enabled at EL1, with the firmware copied from Windows

* Mon Dec 14 2026 SL7 Fedora - 7.3.0~rc3-5
- 0017: at EL1 without the ADSP firmware, keep the UEFI ADSP (pmic_glink, USB-C orientation)

* Sun Dec 13 2026 SL7 Fedora - 7.3.0~rc3-4
- Kernel release renamed 7.3.0-rc3-sl7.aarch64 (lorax needs vmlinuz-<version>.<arch>)

* Sun Dec 13 2026 SL7 Fedora - 7.3.0~rc3-3
- vmlinuz without .osrel: kernel-install saw a UKI and nothing was put in /boot

* Sun Dec 13 2026 SL7 Fedora - 7.3.0~rc3-2
- Ship bls.conf (dracut-config-rescue needs it; its absence failed the ISO build)

* Sun Dec 13 2026 SL7 Fedora - 7.3.0~rc3-1
- First kernel-sl7 package
