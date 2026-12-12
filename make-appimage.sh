#!/bin/sh

set -eu

ARCH=$(uname -m)
VERSION=$(cat ~/version)
export ARCH VERSION
export OUTPATH=./dist
export ADD_HOOKS="self-updater.hook"
export UPINFO="gh-releases-zsync|${GITHUB_REPOSITORY%/*}|${GITHUB_REPOSITORY#*/}|latest|*$ARCH.AppImage.zsync"
export ICON=/usr/share/icons/hicolor/scalable/apps/io.github.cosmic_utils.camera.svg
export DESKTOP=/usr/share/applications/io.github.cosmic_utils.camera.desktop
export USE_HOST_DRIVERS_EXPERIMENTAL=1
export DEPLOY_GSTREAMER=1
export DEPLOY_OPENGL=1
export DEPLOY_PIPEWIRE=1
export DEPLOY_VULKAN=1

# libcamera ships its IPA modules in /usr/lib/libcamera and the matching
# tuning data in /usr/share/libcamera. Both are needed for camera capture.
EXTRA_DIRS=""
for dir in /usr/lib/libcamera /usr/share/libcamera; do
	if [ -d "$dir" ]; then
		EXTRA_DIRS="$EXTRA_DIRS $dir"
	fi
done

# The PipeWire backend shells out to pw-dump to enumerate camera and audio
# nodes, so ship it instead of relying on the host having it.
EXTRA_BINS=""
if [ -x /usr/bin/pw-dump ]; then
	EXTRA_BINS="/usr/bin/pw-dump"
fi

# Deploy dependencies
# shellcheck disable=SC2086
quick-sharun \
	/usr/bin/camera          \
	/usr/share/icons/Cosmic  \
	$EXTRA_BINS              \
	$EXTRA_DIRS

# Turn AppDir into AppImage
quick-sharun --make-appimage

# Run the app under Xvfb and fail if it exits early
quick-sharun --simple-test ./dist/*.AppImage
