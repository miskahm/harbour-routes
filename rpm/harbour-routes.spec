Name:       harbour-routes
Summary:    Local GPS workout recorder for Sailfish OS
Version:    0.1.0
Release:    8
License:    MIT
Source0:    %{name}-%{version}.tar.bz2

BuildRequires:  cmake
BuildRequires:  gcc-c++
BuildRequires:  pkgconfig(sailfishapp)
BuildRequires:  pkgconfig(Qt5Core)
BuildRequires:  pkgconfig(Qt5Qml)
BuildRequires:  pkgconfig(Qt5Quick)
BuildRequires: pkgconfig(Qt5Sql)
BuildRequires: pkgconfig(Qt5Positioning)
BuildRequires: pkgconfig(Qt5Multimedia)
Requires: qt5-qtmultimedia-plugin-audio-pulseaudio
BuildRequires: pkgconfig(keepalive)
Requires: qt5-plugin-position-geoclue
Requires: qt5-plugin-sqldriver-sqlite

%description
Offline GPS workout history, GPX export and local Oura summary exchange.

%prep
%setup -q -n %{name}-%{version}

%build
%cmake
make %{?_smp_mflags}

%install
rm -rf %{buildroot}
%cmake_install

%files
%defattr(-,root,root,-)
%{_bindir}/%{name}
%{_datadir}/%{name}/qml
%{_datadir}/icons/hicolor/86x86/apps/%{name}.png
%{_datadir}/icons/hicolor/108x108/apps/%{name}.png
%{_datadir}/icons/hicolor/128x128/apps/%{name}.png
%{_datadir}/icons/hicolor/172x172/apps/%{name}.png
%{_datadir}/applications/%{name}.desktop
%changelog
* Wed Dec 30 2026 harbour-routes contributors <noreply@example.org> - 0.1.0-8
- Add selectable kilometre alerts with distinct 5 km and 10 km chimes.

* Wed Dec 30 2026 harbour-routes contributors <noreply@example.org> - 0.1.0-7
- Add a cancellable run countdown and optional workout sound cues.

* Wed Dec 30 2026 harbour-routes contributors <noreply@example.org> - 0.1.0-6
- Align the interface with Oura and start the chosen workout from the cover.

* Wed Dec 30 2026 harbour-routes contributors <noreply@example.org> - 0.1.0-5
- Initial GPS recorder with offline maps, GPX export and Oura summary exchange.
