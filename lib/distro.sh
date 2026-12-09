#!/bin/bash
# Distro / Package-Manager Abstraction Library
# POWERED BY RESTUGBK
# GitHub: https://github.com/restugbk
#
# Bikin install/uninstall paket jalan di banyak distro, bukan cuma Debian/Ubuntu.
# Didukung: apt (Debian/Ubuntu), dnf/yum (RHEL/CentOS/Rocky/Alma/Fedora),
#           zypper (openSUSE), pacman (Arch).

PKG=""

# Deteksi package manager (sekali aja, hasilnya disimpan di $PKG)
detect_pkg_mgr() {
    [[ -n "$PKG" ]] && return 0
    if   command -v apt-get >/dev/null 2>&1; then PKG="apt"
    elif command -v dnf     >/dev/null 2>&1; then PKG="dnf"
    elif command -v yum     >/dev/null 2>&1; then PKG="yum"
    elif command -v zypper  >/dev/null 2>&1; then PKG="zypper"
    elif command -v pacman  >/dev/null 2>&1; then PKG="pacman"
    else PKG="unknown"; fi
}

# Update index paket
pkg_update() {
    detect_pkg_mgr
    case "$PKG" in
        apt)    apt-get update -qq ;;
        dnf)    dnf -y makecache >/dev/null 2>&1 || true ;;
        yum)    yum -y makecache >/dev/null 2>&1 || true ;;
        zypper) zypper --non-interactive refresh >/dev/null 2>&1 || true ;;
        pacman) pacman -Sy --noconfirm >/dev/null 2>&1 || true ;;
        *)      return 1 ;;
    esac
}

# Pastiin EPEL aktif (xl2tpd ada di EPEL buat keluarga RHEL)
ensure_epel() {
    case "$PKG" in
        dnf) rpm -q epel-release >/dev/null 2>&1 || dnf -y install epel-release >/dev/null 2>&1 || true ;;
        yum) rpm -q epel-release >/dev/null 2>&1 || yum -y install epel-release >/dev/null 2>&1 || true ;;
    esac
}

# Install paket (list dipisah spasi)
pkg_install() {
    detect_pkg_mgr
    local pkgs="$*"
    case "$PKG" in
        apt)    DEBIAN_FRONTEND=noninteractive apt-get install -y $pkgs ;;
        dnf)    dnf -y install $pkgs ;;
        yum)    yum -y install $pkgs ;;
        zypper) zypper --non-interactive install $pkgs ;;
        pacman) pacman -S --noconfirm --needed $pkgs ;;
        *)      return 1 ;;
    esac
}

# Hapus paket
pkg_remove() {
    detect_pkg_mgr
    local pkgs="$*"
    case "$PKG" in
        apt)    apt-get remove --purge -y $pkgs >/dev/null 2>&1; apt-get autoremove -y >/dev/null 2>&1 ;;
        dnf)    dnf -y remove $pkgs >/dev/null 2>&1 ;;
        yum)    yum -y remove $pkgs >/dev/null 2>&1 ;;
        zypper) zypper --non-interactive remove $pkgs >/dev/null 2>&1 ;;
        pacman) pacman -Rns --noconfirm $pkgs >/dev/null 2>&1 ;;
    esac
}

# Paket persistence firewall (cuma Debian/Ubuntu yang pakai iptables-persistent).
# Distro lain: rule tetap di-restore otomatis oleh service l2tp-forwards saat boot,
# jadi gak wajib ada paket khusus.
fw_persist_pkg() {
    detect_pkg_mgr
    case "$PKG" in
        apt) echo "iptables-persistent" ;;
        *)   echo "" ;;
    esac
}
