# Binary package: slbounce.efi and qebspilaa64.efi are built by build-el2-efi.sh
# into %%{_sourcedir}/efi before rpmbuild.
Name:           sl7-el2
Version:        1.0
Release:        1%{?dist}
Summary:        Optional experimental EL2 (KVM) boot mode for the Surface Laptop 7
License:        MIT AND BSD-3-Clause AND GPL-2.0-only
URL:            https://github.com/Alexis-VS-CSharp/fedora-surface-laptop-7
Source0:        sl7-el2
Source1:        95-sl7-el2.install
Source2:        efi/slbounce.efi
Source3:        efi/qebspilaa64.efi
Source4:        efi/sltest.efi
ExclusiveArch:  aarch64
Requires:       kernel-sl7 sl7-base edk2-shell-aa64 grub2-tools-extra grub2-efi-aa64-modules efibootmgr util-linux
%global debug_package %{nil}

%description
Adds the "sl7-el2" command. "sudo sl7-el2 enable" installs a separate UEFI
boot entry that starts Linux at EL2, so KVM virtualization works (GNOME Boxes,
virt-manager). It uses slbounce (Nikita Travkin, BSD-3-Clause) with Windows'
tcblaunch.exe, and qebspil (Stephan Gerhold, GPL-2.0) to start the audio and
battery DSPs. Experimental: your normal boot entry is never modified.

%prep

%build

%install
install -D -m755 %{SOURCE0} %{buildroot}%{_bindir}/sl7-el2
install -D -m755 %{SOURCE1} %{buildroot}%{_prefix}/lib/kernel/install.d/95-sl7-el2.install
install -D -m644 %{_sourcedir}/efi/slbounce.efi %{buildroot}%{_prefix}/lib/sl7-el2/slbounce.efi
install -D -m644 %{_sourcedir}/efi/qebspilaa64.efi %{buildroot}%{_prefix}/lib/sl7-el2/qebspilaa64.efi
install -D -m644 %{_sourcedir}/efi/sltest.efi %{buildroot}%{_prefix}/lib/sl7-el2/sltest.efi

%preun
if [ $1 -eq 0 ] && [ -f /etc/sl7-el2/enabled ]; then
    echo "sl7-el2 is still enabled: run 'sudo sl7-el2 disable' from a normal boot to remove its boot entry." >&2
fi

%files
%{_bindir}/sl7-el2
%{_prefix}/lib/kernel/install.d/95-sl7-el2.install
%{_prefix}/lib/sl7-el2/

%changelog
* Sun Dec 13 2026 SL7 Fedora <sl7-fedora@localhost> - 1.0-1
- Initial package
