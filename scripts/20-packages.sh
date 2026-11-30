#!/usr/bin/env bash

echo "::group:: ===$(basename "$0")==="
trap 'echo "::endgroup::"' EXIT

set -ouex pipefail
shopt -s nullglob

# Source helper functions
# shellcheck source=/dev/null
source /ctx/scripts/copr-helpers.sh

# Install uupd from ublue-os/packages
copr_install_isolated "ublue-os/packages" "uupd"

# Install ssh-tpm-agent from alexhaydock/ssh-tpm-agent
copr_install_isolated "alexhaydock/ssh-tpm-agent" "ssh-tpm-agent"

# Upgrade NetworkManager from networkmanager/NetworkManager-main
# (Originally here to bring in CLAT support before Fedora 45 landed
# but kept as a good example of using COPR to replace system packages)
#copr_upgrade_isolated "networkmanager/NetworkManager-main" "NetworkManager"

# Define package install set
FEDORA_PACKAGES=(
    age
    ansible
    ansible-lint
    bat # Like cat, but cooler
    beets
    below
    binwalk
    bpftop
    conntrack-tools
    crun-krun # Provides krun backend for Podman to start microVMs
    dnsconfd-unbound # Bring in Unbound and the corresponding dnsconfd management service
    fakeroot
    fastfetch
    fedora-packager # Fedora RPM packaging tools: https://docs.fedoraproject.org/en-US/package-maintainers/Installing_Packager_Tools/
    fedora-packager-kerberos # Provides `fkinit` for signing in to Fedora for fedpkg usage
    go
    go-vendor-tools+all # Fedora packaging helper for Golang: https://gitlab.com/fedora/sigs/go/go2rpm/-/tree/f9ec6df89c0e39bad6b0c4b27d7d5284dd80c900#bundled-vendored-dependencies
    go2rpm+vendor # Fedora packaging helper for Golang: https://gitlab.com/fedora/sigs/go/go2rpm/-/tree/f9ec6df89c0e39bad6b0c4b27d7d5284dd80c900#bundled-vendored-dependencies
    greenboot
    greenboot-default-health-checks
    hadolint
    iperf3
    just
    links2
    make
    mediainfo
    nmap
    nyancat
    opentofu
    optipng
    pre-commit
    quickemu # Also pulls in QEMU
    rpminspect
    rsgain  # ReplayGain tool for audio files
    rust2rpm # Fedora packaging helper for Rust Crates: https://docs.fedoraproject.org/en-US/packaging-guidelines/Rust/#_rust2rpm
    ShellCheck
    socat
    sshfs
    tcpdump
    vhs # For creating shell recordings for documentation
    waypipe # Wayland session forwarding
    wireshark
    yamllint
    yq
    yt-dlp
    yubikey-manager
)

# Install all Fedora packages (bulk - safe from COPR injection)
echo "Installing ${#FEDORA_PACKAGES[@]} packages from Fedora repos..."
dnf5 -y install --allowerasing "${FEDORA_PACKAGES[@]}"

# Packages to exclude - common to all versions
EXCLUDED_PACKAGES=(
    cups
    fedora-bookmarks
    fedora-chromium-config
    fedora-chromium-config-gnome
    gnome-extensions-app
    gnome-shell-extension-background-logo
    gnome-software
    gnome-software-rpm-ostree
    gnome-terminal-nautilus
    gnome-tour
    podman-docker
    sssd-client
    sssd-common
    sssd-kcm
    sssd-krb5-common
    sssd-nfs-idmap
    yelp
)

# Remove excluded packages if they are installed
if [[ "${#EXCLUDED_PACKAGES[@]}" -gt 0 ]]; then
    readarray -t INSTALLED_EXCLUDED < <(rpm -qa --queryformat='%{NAME}\n' "${EXCLUDED_PACKAGES[@]}" 2>/dev/null || true)
    if [[ "${#INSTALLED_EXCLUDED[@]}" -gt 0 ]]; then
        dnf5 -y remove "${INSTALLED_EXCLUDED[@]}"
    else
        echo "No excluded packages found to remove."
    fi
fi

# Add the Flathub Flatpak remote
flatpak remote-add --system --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo

shopt -u nullglob
