#!/bin/sh

set -eu

ARCH=$(uname -m)

echo "Installing package dependencies..."
echo "---------------------------------------------------------------"
pacman -Syu --noconfirm \
	base-devel             \
	clang                  \
	cmake                  \
	dav1d                  \
	desktop-file-utils     \
	appstream              \
	git                    \
	gst-plugin-pipewire    \
	gst-plugins-bad        \
	gst-plugins-base       \
	gst-plugins-good       \
	gst-plugins-ugly       \
	gstreamer              \
	just                   \
	libdrm                 \
	libevent               \
	libglvnd               \
	libinput               \
	libjpeg-turbo          \
	libtiff                \
	libxkbcommon           \
	libyaml                \
	mesa                   \
	meson                  \
	nasm                   \
	ninja                  \
	openssl                \
	pkgconf                \
	python-jinja           \
	python-ply             \
	python-yaml            \
	rust                   \
	seatd                  \
	systemd-libs           \
	vulkan-icd-loader      \
	wayland                \
	cosmic-icon-theme

echo "Installing debloated packages..."
echo "---------------------------------------------------------------"
# Do not debloat llvm-libs: rustc links against the full LLVM and dies with
# "undefined symbol: LLVMInitialize...TargetInfo" otherwise.
get-debloated-pkgs --add-common --prefer-nano ! llvm-libs

# Arch ships libcamera 0.7.2, but Camera 1.12.0 requires the 0.8.0 crates,
# so build libcamera 0.8.0 from source with the same options as upstream CI.
echo "Building libcamera 0.8.0..."
echo "---------------------------------------------------------------"
git clone --depth 1 --branch v0.8.0 \
	https://git.libcamera.org/libcamera/libcamera.git /tmp/libcamera
cd /tmp/libcamera
test "$(git rev-parse HEAD)" = df8e348d64b4932a0676256ed24f0da3ee9438bc
meson setup build \
	-Dprefix=/usr        \
	-Dpipelines=uvcvideo,simple \
	-Dipas=softisp       \
	-Dgstreamer=disabled \
	-Dtest=false         \
	-Dcam=disabled       \
	-Dqcam=disabled      \
	-Dlc-compliance=disabled \
	-Dtracing=disabled   \
	-Ddocumentation=disabled \
	-Dpycamera=disabled
ninja -C build
ninja -C build install
ldconfig
test "$(pkg-config --modversion libcamera)" = 0.8.0

# Build the latest upstream release of COSMIC Camera.
echo "Building cosmic-ext-camera v1.12.0..."
echo "---------------------------------------------------------------"
git clone --depth 1 --branch v1.12.0 \
	https://github.com/cosmic-ext-orbit/cosmic-ext-camera.git /tmp/camera
cd /tmp/camera
export RUSTUP_TOOLCHAIN=stable
just build-release --locked
just install

VERSION=$(awk -F'"' '/^version =/{print $2; exit}' Cargo.toml)
echo "$VERSION" > ~/version
echo "Built Camera version: $VERSION"
