##################
# Image Identity #
##################
ARG BASE_IMAGE_NAME="silverblue"
ARG FEDORA_MAJOR_VERSION="45"
ARG IMAGE_NAME="evergreen"
ARG IMAGE_PRETTY_NAME="Evergreen"
ARG IMAGE_VENDOR="alexhaydock"
ARG UBLUE_IMAGE_TAG="stable"

################
# Import Stage #
################
FROM ghcr.io/getsops/sops:v3.13.3-alpine@sha256:ae501277bf742f1662e0f881f43dd8fd6798b489a8058e921dbf6cda597140ea as sops
FROM docker.io/anchore/syft:latest@sha256:1be4f32a53fdf0e20751603b88a26853044648089a017cc5cad7f5778a9fda03 as syft
FROM docker.io/anchore/grype:latest@sha256:4a04a5aa499cf7b31034a7a64adc098d642ab35b76535db878503dfacf8e9a77 as grype

#################
# Context Stage #
#################
FROM scratch AS ctx

COPY scripts /scripts
COPY rootfs /rootfs

# Copy static binaries into container
COPY --from=sops /usr/local/bin/sops /system_files/shared/usr/bin/sops
COPY --from=syft /syft /system_files/shared/usr/bin/syft
COPY --from=grype /grype /system_files/shared/usr/bin/grype

###############
# Build Stage #
###############
FROM quay.io/fedora-ostree-desktops/silverblue:45@sha256:dffe788dae226d3d39c736c97e3484298587a1d91f6e1052c4720104b2663ca5

# Re-declare ARGs for this stage (Docker requires ARG re-declaration per stage)
ARG BASE_IMAGE_NAME
ARG FEDORA_MAJOR_VERSION
ARG IMAGE_NAME
ARG IMAGE_PRETTY_NAME
ARG IMAGE_VENDOR
ARG UBLUE_IMAGE_TAG

# Per-build metadata - redeclare separately so they don't bust the base cache
ARG SHA_HEAD_SHORT=""
ARG VERSION=""

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    --mount=type=cache,dst=/var/cache/rpm-ostree \
    --mount=type=tmpfs,dst=/boot \
    --mount=type=tmpfs,dst=/tmp \
    bash -euo pipefail -c ' \
        dnf5 config-manager setopt keepcache=1 install_weak_deps=0 && \
        /ctx/scripts/build.sh \
    '

### /opt
## Makes /opt writeable by default. Needs to be here to make the main image
## build strict (no /opt there). This is for downstream images/stuff like k0s.
## If you need /opt as an immutable real directory for build-time packages
## (e.g. google-chrome, docker-desktop), replace the next line with:
##   RUN rm /opt && mkdir /opt
RUN rm -rf /opt && ln -s /var/opt /opt

### INIT
## Required for bootc images
CMD ["/sbin/init"]

## Verify final image and contents are correct. --fatal-warnings catches issues.
RUN bootc container lint --fatal-warnings
