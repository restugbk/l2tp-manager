<h1 align="center">🔐 L2TP VPN Server Manager</h1>

<p align="center">
  <b>Auto installer &amp; manager L2TP VPN server multi-distro, menu interaktif.</b><br>
  Akses router MikroTik tanpa IP publik lewat tunnel + port forwarding.
</p>

<p align="center">
  <img alt="bash" src="https://img.shields.io/badge/shell-bash-121011?logo=gnu-bash&logoColor=white">
  <img alt="platform" src="https://img.shields.io/badge/platform-Linux-informational?logo=linux&logoColor=white">
  <img alt="distro" src="https://img.shields.io/badge/distro-multi-success">
  <img alt="powered by" src="https://img.shields.io/badge/POWERED%20BY-RESTUGBK-ff2d95">
</p>

---

## ✨ Fitur

- **Instalasi otomatis** L2TP server (xl2tpd, tanpa IPsec) — satu menu, ketik nomor.
- **Multi-distro** — Debian/Ubuntu, RHEL/CentOS/Rocky/Alma, Fedora, openSUSE, Arch.
- **Manajemen user** — tambah/hapus/edit/list user L2TP.
- **Port forwarding** (socat) — akses Winbox/API MikroTik dari luar lewat VPS.
- **Generate config MikroTik** — langsung kasih perintah `/interface l2tp-client` per user.
- **Backup & restore** konfigurasi.
- **Monitoring** status server real-time + diagnosa port.
- Integrasi **systemd**, firewall & IP forwarding dikonfigurasi otomatis.

## 🐧 Distro yang didukung

| Keluarga | Package Manager | Catatan |
|---|---|---|
| Debian, Ubuntu (+derivatif) | `apt` | iptables-persistent |
| RHEL, CentOS, Rocky, AlmaLinux | `dnf` / `yum` | xl2tpd dari **EPEL** (auto-enable) |
| Fedora | `dnf` | — |
| openSUSE | `zypper` | — |
| Arch | `pacman` | xl2tpd mungkin perlu AUR (`yay -S xl2tpd`) |

> Butuh init **systemd** + akses **root/sudo** + IP publik di VPS.

## 🚀 Cara pakai

```bash
git clone https://github.com/restugbk/l2tp-manager/
cd l2tp-manager
chmod +x l2tp-manager.sh
sudo ./l2tp-manager.sh
```

Alur cepat: menu **[1]** install → **[4]** tambah user → **[8]** port forward → **[15]** ambil config MikroTik.

## 📋 Menu

```
🔧 INSTALL & STATUS          🔀 PORT FORWARDING
[1]  Install & Configure     [8]  Add Port Forward
[2]  Detailed Status         [9]  Delete Port Forward
[3]  Uninstall               [10] List Forwards
                             [11] Restart Forwards
👥 USER MANAGEMENT
[4]  Add User                ⚙️  SERVICE CONTROL
[5]  Delete User             [12] Start Services
[6]  Edit User               [13] Stop Services
[7]  List Users              [14] Restart Services

🧰 TOOLS
[15] Generate MikroTik Client Config
[16] Backup Configuration
[17] Restore Configuration
[0]  Exit
```

## 🌐 Konfigurasi jaringan

- **Server IP (gateway VPN)**: `172.16.101.1`
- **Range client**: `172.16.101.10 - 172.16.101.100`
- **DNS**: `8.8.8.8`, `8.8.4.4`
- **Port L2TP**: `UDP 1701`

Range `172.16.101.0/24` dipilih biar gak bentrok sama `10.x`/`192.168.x` yang umum dipakai router.

## 📱 Konek MikroTik ke VPS

Menu **[15]** bakal nge-generate perintah siap-paste, contohnya:

```
/interface l2tp-client
add connect-to=IP_VPS name=l2tp-user user=USERNAME password=PASSWORD disabled=no add-default-route=no
```

Contoh akses Winbox lewat VPS: port forward `IP_VPS:6000 → 172.16.101.10:8291`, lalu konek Winbox ke `IP_VPS:6000`.

## 🧩 File konfigurasi

- `/etc/xl2tpd/xl2tpd.conf` — konfigurasi L2TP server
- `/etc/ppp/options.xl2tpd` — opsi PPP
- `/etc/ppp/chap-secrets` — database user
- `/etc/l2tp-forwards.conf` — konfigurasi port forwarding
- `/etc/systemd/system/l2tp-forwards.service` — service port forwarding (sekalian restore firewall pas boot)

## 🛠️ Troubleshooting

```bash
systemctl status xl2tpd          # cek service
journalctl -u xl2tpd -f          # log real-time
iptables -L -n                   # verifikasi firewall
systemctl status l2tp-forwards   # service forwarding
```

> **Catatan firewalld/nftables:** di distro yang pakai **firewalld** default (RHEL/Fedora), rule iptables dari script bisa ketimpa firewalld. Kalau port forward gak jalan, pastiin firewalld mengizinkan port terkait atau nonaktifkan firewalld.

## 🔒 Keamanan

- Autentikasi **CHAP** (tanpa IPsec PSK lebih simpel).
- Validasi input buat cegah injection.
- Firewall & IP forwarding dikonfigurasi otomatis.

---

<p align="center">
  <sub>Made with ☕ by <a href="https://github.com/restugbk">RESTUGBK</a></sub>
</p>
