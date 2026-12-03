#!/usr/bin/env bash

echo "::group:: ===$(basename "$0")==="
trap 'echo "::endgroup::"' EXIT

set -ouex pipefail
shopt -s nullglob

# Copy custom binaries
# We put them in /usr/bin rather than /usr/local/bin
# since /usr/local/bin is a symlink to /var/usrlocal
for bin in /ctx/system_files/shared/usr/bin/*; do
    cp -fv "$bin" /usr/bin/
    chmod +x "/usr/bin/$(basename "$bin")"
done

# Copy custom files from the rootfs/ dir in this repo
rsync -rvK /ctx/rootfs/. /

shopt -u nullglob
