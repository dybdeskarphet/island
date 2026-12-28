#!/usr/bin/env bash
# Builds the package of the distribution it runs in: Arch, Debian or Fedora. It installs what it
# needs, so run it in a container that is thrown away:
#   docker run --rm -v "$PWD:/src:ro" -v "$PWD/dist:/out" debian:trixie /src/packaging/build.sh /out
# The Astal libraries are not packaged by these, so they are built here and linked in.
set -euo pipefail

src=$(cd "$(dirname "$0")/.." && pwd)
out=${1:?usage: build.sh OUTPUT_DIR}
version=$(cat "$src/VERSION")
work=$(mktemp -d)
chmod 755 "$work"
stage=$work/stage
astal=$work/astal
mkdir -p "$out" "$work/island"
# shellcheck source=/dev/null
. /etc/os-release

case $ID in
    arch)
        pacman -Syu --noconfirm --needed base-devel curl python gtk4 gtk4-layer-shell vala meson \
            wayland json-glib wireplumber libsoup3 gobject-introspection glib2-devel
        ;;
    debian)
        export DEBIAN_FRONTEND=noninteractive
        apt-get update
        apt-get install -y --no-install-recommends build-essential ca-certificates curl python3 \
            meson ninja-build pkg-config valac valadoc libgtk-4-dev libgtk4-layer-shell-dev \
            libwayland-dev libwayland-bin libjson-glib-dev \
            libwireplumber-0.5-dev libpipewire-0.3-dev libsoup-3.0-dev libgdk-pixbuf-2.0-dev \
            gobject-introspection libgirepository1.0-dev dpkg-dev
        ;;
    fedora)
        dnf install -y gcc curl python3 meson ninja-build vala valadoc gtk4-devel \
            gtk4-layer-shell-devel wayland-devel json-glib-devel \
            wireplumber-devel pipewire-devel libsoup3-devel gdk-pixbuf2-devel \
            gobject-introspection-devel rpm-build
        ;;
    *)
        echo "no package is made for $ID" >&2
        exit 1
        ;;
esac

# The same commit of Astal that the flake builds with.
revision=$(python3 -I -c 'import json, sys
print(json.load(open(sys.argv[1]))["nodes"]["astal"]["locked"]["rev"])' "$src/flake.lock")
mkdir "$work/source"
curl -fsSL "https://github.com/aylur/astal/archive/$revision.tar.gz" \
    | tar -xz -C "$work/source" --strip-components=1
# As flake.nix does: it asks every player for its position each second.
player=$work/source/lib/mpris/src/player.vala
grep -q 'init_position_poll();' "$player"
sed -i 's/init_position_poll();//' "$player"

build_library(){
    meson setup "$work/build-$1" "$work/source/lib/$1" --prefix="$astal" --libdir=lib \
        --buildtype=release -Ddefault_library=static "${@:2}"
    meson install -C "$work/build-$1"
}
build_library wireplumber
build_library mpris -Dcli=false

cp -r "$src"/{VERSION,LICENSE,meson.build,vala-lint.conf,src,data,protocols,tests,examples} "$work/island/"
export PKG_CONFIG_PATH=$astal/lib/pkgconfig
# One of its headers isn't where its own pkg-config file points.
export CFLAGS="-I$astal/include ${CFLAGS:-}"
# Where valac looks for the libraries' descriptions.
export XDG_DATA_DIRS=$astal/share:/usr/local/share:/usr/share
meson setup "$work/build" "$work/island" --prefix=/usr --buildtype=release
meson compile -C "$work/build"
meson test -C "$work/build" --print-errorlogs
DESTDIR=$stage meson install -C "$work/build"
strip "$stage/usr/bin/island"
# Of the libraries linked into it, which are LGPL.
cp "$work/source/LICENSE" "$stage/usr/share/licenses/island/LICENSE.astal"

describe="Dynamic Island style bar for niri"
url=https://github.com/dybdeskarphet/island
case $ID in
    arch)
        # makepkg refuses to run as root.
        useradd -m builder
        cp "$src/packaging/PKGBUILD" "$work/"
        chown -R builder "$work"
        su builder -c "cd '$work' && VERSION='$version' STAGE='$stage' PKGDEST='$work' \
            makepkg --nodeps"
        cp "$work"/island-*.pkg.tar.zst "$out/"
        ;;
    debian)
        # Which libraries it needs, read from the program itself.
        mkdir -p "$work/deps/debian"
        printf 'Source: island\n\nPackage: island\nArchitecture: any\n' > "$work/deps/debian/control"
        needs=$(cd "$work/deps" && dpkg-shlibdeps -O "$stage/usr/bin/island" \
            | sed -n 's/^shlibs:Depends=//p')
        arch=$(dpkg --print-architecture)
        # Where Debian looks for it.
        cat "$stage/usr/share/licenses/island/LICENSE" > "$stage/usr/share/doc/island/copyright"
        mkdir "$stage/DEBIAN"
        cat > "$stage/DEBIAN/control" <<END
Package: island
Version: $version
Architecture: $arch
Maintainer: dybdeskarphet <dybdeskarphet@users.noreply.github.com>
Depends: $needs, wireplumber, adwaita-icon-theme
Recommends: glib-networking
Section: x11
Priority: optional
Homepage: $url
Description: $describe
END
        dpkg-deb --root-owner-group --build "$stage" "$out/island_${version}_${arch}.deb"
        ;;
    fedora)
        rpmbuild -bb "$src/packaging/island.spec" --define "_topdir $work/rpm" \
            --define "version $version" --define "stage $stage"
        cp "$work"/rpm/RPMS/*/island-*.rpm "$out/"
        ;;
esac
ls -l "$out"
