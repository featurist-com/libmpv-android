#!/bin/bash -e

. ../../include/depinfo.sh
. ../../include/path.sh

build=_build$ndk_suffix

if [ "$1" == "build" ]; then
	true
elif [ "$1" == "clean" ]; then
	rm -rf $build
	exit 0
else
	exit 255
fi

unset CC CXX # meson wants these unset

# Link navigation into this libmpv, without an additional player or service.
build_disc_lib() {
    local src="../$1" out="../$1/$build"
    shift
    meson setup "$out" "$src" --cross-file "$prefix_dir/crossfile.txt" \
        --prefix=/usr --libdir=lib --default-library=static -Db_staticpic=true "$@"
    ninja -C "$out" -j"$cores"
    DESTDIR="$prefix_dir" ninja -C "$out" install
}
build_disc_lib libbluray/contrib/libudfread
build_disc_lib libbluray -Denable_tools=false -Dbdj_jar=disabled -Dfontconfig=disabled -Dfreetype=disabled -Dlibxml2=disabled
pkg-config --exists libbluray libudfread

meson setup $build --cross-file "$prefix_dir"/crossfile.txt \
	--default-library shared \
	-Diconv=disabled -D{lua,libcurl}=enabled \
	-Dlibmpv=true -Dcplayer=false -Dgpl=false -Ddvdnav=disabled -Dlibbluray=enabled \
	-Dmanpage-build=disabled

ninja -C $build -j$cores
DESTDIR="$prefix_dir" ninja -C $build install

# mpv constructs prefixed option names dynamically.
if grep -Eq '^#define HAVE_(GPL|DVDNAV) 1$' "$build/config.h"; then
    echo "Unexpected GPL or DVD navigation support"; exit 1
fi
for opt in LIBBLURAY; do
    grep -Eq "^#define HAVE_${opt} 1$" "$build/config.h" || { echo "Missing mpv feature: $opt"; exit 1; }
done
ln -sf "$prefix_dir"/lib/libmpv.so "$native_dir"
