Name:           face-unlock-settings
Version:        1.0
Release:        3%{?dist}
Summary:        Graphical settings for Howdy face recognition
License:        MIT
BuildArch:      noarch
Source0:        face-unlock-settings
Source1:        face-unlock-helper
Source2:        org.sl7.FaceUnlock.policy
Source3:        org.sl7.FaceUnlock.desktop
Source4:        face-unlock-settings-fr.po
URL:            https://github.com/Alexis-VS-CSharp/fedora-surface-laptop-7
BuildRequires:  desktop-file-utils gettext
Requires:       howdy python3-gobject libadwaita >= 1.6 gtk4 polkit python3-numpy

%description
GTK 4 / libadwaita front-end for Howdy: enrol, rename and remove face models
with a live infrared preview, test recognition, choose where it is used
(GDM login/lock screen, sudo) and tune advanced settings. Privileged changes
go through a small pkexec helper restricted to the calling user.

%install
install -D -m755 %{SOURCE0} %{buildroot}%{_bindir}/face-unlock-settings
install -D -m755 %{SOURCE1} %{buildroot}%{_libexecdir}/face-unlock-helper
install -D -m644 %{SOURCE2} %{buildroot}%{_datadir}/polkit-1/actions/org.sl7.FaceUnlock.policy
desktop-file-install --dir=%{buildroot}%{_datadir}/applications %{SOURCE3}
install -d %{buildroot}%{_datadir}/locale/fr/LC_MESSAGES
msgfmt -o %{buildroot}%{_datadir}/locale/fr/LC_MESSAGES/face-unlock-settings.mo %{SOURCE4}
%find_lang %{name}

%files -f %{name}.lang
%{_bindir}/face-unlock-settings
%{_libexecdir}/face-unlock-helper
%{_datadir}/polkit-1/actions/org.sl7.FaceUnlock.policy
%{_datadir}/applications/org.sl7.FaceUnlock.desktop

%changelog
* Tue Dec 15 2026 SL7 Fedora <sl7-fedora@localhost> - 1.0-3
- "Add a face" no longer crashes: handler arguments shadowed gettext's _()
- Error toasts show their text (markup-escaped; a traceback left them empty)
- Helper: GDM 49+ ships its PAM files in /usr/lib/pam.d: edit a copy in /etc/pam.d,
  and remove that copy when it becomes identical to the vendor file again

* Sun Dec 13 2026 SL7 Fedora <sl7-fedora@localhost> - 1.0-2
- English interface with French translation

* Sun Dec 13 2026 SL7 Fedora <sl7-fedora@localhost> - 1.0-1
- First version
