# SPDX-License-Identifier: MIT
# Fedora 45 Workstation live/install image for the Surface Laptop 7 (aarch64).
# Built by iso/build-iso.sh with livemedia-creator; @SL7REPO@ is replaced by the local
# repository made by build-all.sh.

lang en_US.UTF-8
keyboard us
timezone UTC
selinux --enforcing
firewall --enabled --service=mdns
xconfig --startxonboot
zerombr
clearpart --all
part / --size 14336 --fstype ext4
services --enabled=NetworkManager,ModemManager --disabled=sshd
network --bootproto=dhcp --device=link --activate
# shadow-utils >= 4.20: chpasswd rejects the old "--iscrypted locked" value ("!locked" = invalid hash)
rootpw --lock
shutdown

# Fedora's kernel does not support the Surface Laptop 7 yet: kernel-sl7 replaces it
# (excluded in %packages: `url` has no --excludepkgs).
url --mirrorlist=https://mirrors.fedoraproject.org/mirrorlist?repo=fedora-45&arch=aarch64
# Not named "updates": anaconda takes a kickstart repo named like a system repo as that
# system repo (mirrorlist and --excludepkgs ignored) and the 12-14 ISOs were built
# without any update (atheros-firmware without the SL7 Wi-Fi board data, sl7-base 1.0-4
# not installable).
# grub2/shim stay at the Fedora 45 release version: the ISO built with grub2 2.12-83
# from updates no longer boots through Ventoy on the SL7 (2.12-81 did).
repo --name=fedora-updates-sl7 --mirrorlist=https://mirrors.fedoraproject.org/mirrorlist?repo=updates-released-f45&arch=aarch64 --excludepkgs=kernel,kernel-core,kernel-modules,kernel-modules-core,kernel-modules-extra,kernel-uki-dtbloader,kernel-uki-virt,grub2-*,shim-*
repo --name=sl7 --baseurl=@SL7REPO@ --cost=10

%packages
@^workstation-product-environment
@anaconda-tools
anaconda-install-env-deps
anaconda-live
anaconda-webui
dracut-live
glibc-all-langpacks
livesys-scripts
-@dial-up
-@input-methods
-@standard

# Surface Laptop 7: Fedora kernel replaced by kernel-sl7
-kernel
-kernel-core
-kernel-modules
-kernel-modules-core
-kernel-modules-extra
-kernel-uki-dtbloader
-kernel-uki-virt
kernel-sl7
sl7-base
sl7-keeper
iptsd
sl7-sensors
surface-kbd-autolight
sl7-gnome-extensions
# patched Fedora packages (release .sl7.1, from the sl7 repository)
gnome-control-center
gnome-boxes
# face unlock (Howdy is not in Fedora 45: built from the howdy-beta sources)
howdy
howdy-sl7
face-unlock-settings
# optional EL2 mode: installed, NOT enabled (sudo sl7-el2 enable)
sl7-el2
# camera test tools (cam -l, gst-launch-1.0 libcamerasrc)
libcamera-tools
libcamera-gstreamer
%end

%post
# live session setup (from Fedora's fedora-live-base.ks)
systemctl enable livesys.service livesys-late.service
echo 'livesys_session="gnome"' > /etc/sysconfig/livesys

# enable the sl7 services according to their presets (firmware copy, sl7-keeper, iptsd)
systemctl preset sl7-firmware.service sl7-firmware-initramfs.service sl7-bt-address.service sl7-keeper.path sl7-keeper.service

# SELinux enforcing, whatever mode anaconda ran in on the build host
sed -i 's/^SELINUX=.*/SELINUX=enforcing/' /etc/selinux/config

# the installed system will not have the build-time repository
rm -f /etc/yum.repos.d/sl7*.repo

# written for the image build's own root file system (its UUID): the installer's
# grub2-mkconfig writes it again when it is missing
rm -f /etc/kernel/cmdline

rm -f /var/lib/rpm/__db*
echo "Packages within this LiveCD"; rpm -qa --qf '%{size}\t%{name}-%{version}-%{release}.%{arch}\n' | sort -rn | head -20
rm -f /etc/machine-id; touch /etc/machine-id
%end
