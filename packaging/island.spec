# Wraps what build.sh has already built and tested; the libraries it needs are found by rpm.
%global debug_package %{nil}
Name:     island
Version:  %{version}
Release:  1%{?dist}
Summary:  Dynamic Island style bar for niri
License:  GPL-3.0-or-later AND LGPL-2.1-only
URL:      https://github.com/dybdeskarphet/island
Requires: wireplumber adwaita-icon-theme
Recommends: glib-networking

%description
A small pill at the top of the screen that opens into a grid of modules, and a notification
daemon, for the niri compositor.

%install
cp -a %{stage}/. %{buildroot}/

%files
/usr/bin/island
/usr/lib/systemd/user/island.service
/usr/share/doc/island
%license /usr/share/licenses/island
