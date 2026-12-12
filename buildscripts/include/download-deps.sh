#!/bin/bash -e

. ./include/depinfo.sh

[ -z "$WGET" ] && WGET=wget

mkdir -p deps && cd deps

# mbedtls
[ ! -d mbedtls ] && git clone --depth 1 --branch v$v_mbedtls --recurse-submodules https://github.com/Mbed-TLS/mbedtls.git mbedtls

# dav1d
[ ! -d dav1d ] && git clone --depth 1 --branch $v_dav1d https://code.videolan.org/videolan/dav1d.git dav1d

# ffmpeg
[ ! -d ffmpeg ] && git clone --depth 1 --branch n$v_ffmpeg https://github.com/FFmpeg/FFmpeg.git ffmpeg

# freetype2
[ ! -d freetype ] && git clone --depth 1 --branch VER-$v_freetype https://gitlab.freedesktop.org/freetype/freetype.git freetype

# fribidi
[ ! -d fribidi ] && git clone --depth 1 --branch v$v_fribidi https://github.com/fribidi/fribidi.git fribidi

# harfbuzz
[ ! -d harfbuzz ] && git clone --depth 1 --branch $v_harfbuzz https://github.com/harfbuzz/harfbuzz.git harfbuzz

# libunibreak
if [ ! -d libunibreak ]; then
	mkdir libunibreak
	$WGET https://github.com/adah1972/libunibreak/releases/download/libunibreak_${v_libunibreak}/libunibreak-${v_libunibreak//_/.}.tar.gz -O - | \
		tar -xz -C libunibreak --strip-components=1
fi

# libxml2
[ ! -d libxml2 ] && git clone --depth 1 --branch v$v_libxml2 https://gitlab.gnome.org/GNOME/libxml2.git libxml2

# fontconfig
[ ! -d fontconfig ] && git clone --depth 1 --branch $v_fontconfig https://gitlab.freedesktop.org/fontconfig/fontconfig.git fontconfig

# libass
[ ! -d libass ] && git clone --depth 1 --branch $v_libass https://github.com/libass/libass.git libass

# lua
if [ ! -d lua ]; then
	mkdir lua
	$WGET https://www.lua.org/ftp/lua-$v_lua.tar.gz -O - | \
		tar -xz -C lua --strip-components=1
fi

[ ! -d libplacebo ] && git clone --depth 1 --branch v$v_libplacebo --recurse-submodules https://code.videolan.org/videolan/libplacebo.git libplacebo

# curl (release tarball, the git repo has no generated configure script)
if [ ! -d curl ]; then
	mkdir curl
	$WGET https://curl.se/download/curl-$v_curl.tar.gz -O - | \
		tar -xz -C curl --strip-components=1
fi

# mpv
if [ ! -d mpv ]; then
    git init -q mpv
    git -C mpv fetch --depth 1 https://github.com/mpv-player/mpv.git "$v_mpv"
    git -C mpv checkout --detach FETCH_HEAD
    (cd mpv && python3 ../../include/disc_stream.py)
fi
test "$(git -C mpv rev-parse HEAD)" = "$v_mpv" || exit 1

disc_source() {
    local package=$1 version=$2 digest=$3 file="$1-$2.tar.xz"
    [ ! -d "$package" ] || return 0
    $WGET "https://download.videolan.org/pub/videolan/$package/$version/$file" -O "$file"
    echo "$digest  $file" | sha256sum -c -
    tar -xf "$file"
    mv "$package-$version" "$package"
}
disc_source libdvdread 7.1.1 a0d47876548bec806774bbf8dbf20bb19ba139464383156b32eb8e59915b90a9
disc_source libdvdnav 7.0.0 a2a18f5ad36d133c74bf9106b6445806fa253b09141a46392550394b647b221e
disc_source libbluray 1.5.0 f676408e91a5d321abf8b8d4dfdae36205c297dab5c54c3ec519639025f474a2

cd ..
