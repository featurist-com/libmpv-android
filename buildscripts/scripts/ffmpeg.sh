#!/bin/bash -e

. ../../include/depinfo.sh
. ../../include/path.sh

if [ "$1" == "build" ]; then
	true
elif [ "$1" == "clean" ]; then
	rm -rf _build$ndk_suffix
	exit 0
else
	exit 255
fi

mkdir -p _build$ndk_suffix
cd _build$ndk_suffix

cpu=armv7-a
[[ "$ndk_triple" == "aarch64"* ]] && cpu=armv8-a
[[ "$ndk_triple" == "x86_64"* ]] && cpu=generic
[[ "$ndk_triple" == "i686"* ]] && cpu="i686 --disable-asm"

cpuflags=
[[ "$ndk_triple" == "arm"* ]] && cpuflags="$cpuflags -mfpu=neon -mcpu=cortex-a8"

../configure \
	--target-os=android --enable-cross-compile --cross-prefix=$ndk_triple- --cc=$CC \
	--arch=${ndk_triple%%-*} --cpu=$cpu --pkg-config=pkg-config --nm=llvm-nm \
	--extra-cflags="-I$prefix_dir/include $cpuflags" --extra-ldflags="-L$prefix_dir/lib" \
	--enable-{jni,mediacodec,mbedtls,libdav1d,libxml2} --disable-vulkan \
	--disable-static --enable-shared --disable-gpl --disable-nonfree --enable-version3 \
	--disable-{stripping,doc,programs} \
	--disable-{muxers,encoders,devices,filters} \
	--enable-muxer=matroska,mp4,mpegts,mp3,adts,ogg,opus,flac,wav,ipod,mov,ac3,eac3 \
	--enable-filter=astats,asplit,amerge,bandpass,pan,aformat,aresample,equalizer,volume,bwdif,yadif,scale,format,dynaudnorm,loudnorm,acompressor,alimiter,crossfeed,extrastereo,stereotools,highpass,lowpass,channelmap,channelsplit,join,ebur128,unsharp,idet \
	--disable-v4l2-m2m

for flag in GPL NONFREE HQDN3D_FILTER; do
    grep -Eq "^#define CONFIG_${flag} 0$" config.h config_components.h || exit 1
done
for filter in ASTATS BWDIF YADIF UNSHARP IDET EQUALIZER LOUDNORM; do
    grep -Eq "^#define CONFIG_${filter}_FILTER 1$" config_components.h || exit 1
done
make -j$cores
make DESTDIR="$prefix_dir" install

ln -sf "$prefix_dir"/lib/libswresample.so "$native_dir"
ln -sf "$prefix_dir"/lib/libpostproc.so "$native_dir"
ln -sf "$prefix_dir"/lib/libavutil.so "$native_dir"
ln -sf "$prefix_dir"/lib/libavcodec.so "$native_dir"
ln -sf "$prefix_dir"/lib/libavformat.so "$native_dir"
ln -sf "$prefix_dir"/lib/libswscale.so "$native_dir"
ln -sf "$prefix_dir"/lib/libavfilter.so "$native_dir"
ln -sf "$prefix_dir"/lib/libavdevice.so "$native_dir"
