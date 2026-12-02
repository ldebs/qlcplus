#!/bin/bash
#
# Builds the arm64 .deb packages (Raspberry Pi 5, Debian 12 "bookworm") from
# an x86_64 host, using an emulated arm64 Debian 12 container (docker + qemu).
# Building inside a genuine bookworm userland guarantees the packages link
# against the same libraries (Qt 6.4, glibc 2.36) as the target.
#
# Usage:
#   ./create-deb-arm64.sh [v4|v5]     (default: v4)
#
# Output: ./out-arm64/*.deb

set -e

FLAVOUR=${1:-v4}
ROOT_DIR=$(cd "$(dirname "$0")" && pwd)
OUT_DIR="$ROOT_DIR/out-arm64"

case "$FLAVOUR" in
    v4|v5) ;;
    *) echo "Usage: $0 [v4|v5]" >&2; exit 1 ;;
esac

# Register the qemu arm64 emulator with the kernel (needs no host packages)
if [ ! -e /proc/sys/fs/binfmt_misc/qemu-aarch64 ]; then
    docker run --privileged --rm tonistiigi/binfmt --install arm64
fi

mkdir -p "$OUT_DIR"

# The source tree is copied inside the container so that the host tree
# (build/, debian/changelog, ...) isn't polluted.
docker run --rm --platform linux/arm64 \
    -v "$ROOT_DIR":/src:ro \
    -v "$OUT_DIR":/out \
    -e FLAVOUR="$FLAVOUR" \
    -e DEB_BUILD_OPTIONS="parallel=$(nproc)" \
    -e HOST_UID="$(id -u)" -e HOST_GID="$(id -g)" \
    debian:bookworm bash -ec '
        export DEBIAN_FRONTEND=noninteractive
        apt-get update
        apt-get install -y --no-install-recommends \
            build-essential fakeroot devscripts equivs rsync ca-certificates cmake
        rsync -a --exclude=.git --exclude=build --exclude="out-arm64" /src/ /work/
        cd /work
        cp debian/changelog-$FLAVOUR debian/changelog
        mk-build-deps -i -r -t "apt-get -y --no-install-recommends" debian/control
        # CMake randomly fails to find Qt6 components under qemu emulation
        # (they are there), so wrap cmake to retry the configure step.
        cat > /usr/local/bin/cmake <<EOF
#!/bin/bash
for try in 1 2 3 4 5 6 7 8 9 10; do
    /usr/bin/cmake "\$@" && exit 0
    case "\$*" in *--build*|*--install*) exit 1 ;; esac
    echo "cmake failed, retrying (\$try)..." >&2
done
exit 1
EOF
        chmod +x /usr/local/bin/cmake
        dpkg-buildpackage -rfakeroot -b -us -uc -a arm64 --jobs=$(nproc)
        cp ../*.deb /out/
        chown "$HOST_UID:$HOST_GID" /out/*.deb
    '

echo "Packages written to $OUT_DIR"
