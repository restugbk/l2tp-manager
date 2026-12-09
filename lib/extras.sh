#!/bin/bash
# Extra Tools Library
# POWERED BY RESTUGBK
# GitHub: https://github.com/restugbk
#
# Fitur tambahan: generate config MikroTik, backup & restore konfigurasi.

ROUTES_CONFIG_FILE="/etc/l2tp-routes.conf"

# =============================================
# Generate config MikroTik buat 1 user
# =============================================
generate_mikrotik_config() {
    echo -e "\n${CYAN}=== Generate MikroTik Client Config ===${NC}\n"

    local users_list
    users_list=$(grep -v "^#" "$CHAP_SECRETS" 2>/dev/null | grep -v "^$")
    if [[ -z "$users_list" ]]; then
        warning "Belum ada user L2TP. Tambah dulu via menu [4]."
        return 1
    fi

    echo -e "${YELLOW}Daftar user:${NC}"
    local i=1
    local -a unames
    while read -r line; do
        [[ -z "$line" ]] && continue
        local u ip
        u=$(echo "$line" | awk '{print $1}')
        ip=$(echo "$line" | awk '{print $4}')
        unames+=("$u")
        printf "  ${GREEN}%2d.${NC} %-20s ${GRAY}%s${NC}\n" "$i" "$u" "$ip"
        i=$((i+1))
    done <<< "$users_list"
    echo

    read -p "Pilih nomor user: " sel
    if ! [[ "$sel" =~ ^[0-9]+$ ]] || (( sel < 1 || sel > ${#unames[@]} )); then
        error "Pilihan gak valid."
        return 1
    fi

    local uname line upass uip
    uname="${unames[$((sel-1))]}"
    line=$(grep "^$uname[[:space:]]" "$CHAP_SECRETS")
    upass=$(echo "$line" | awk '{print $3}')
    uip=$(echo "$line" | awk '{print $4}')

    [[ -z "$PUBLIC_IP" || "$PUBLIC_IP" == "Unable to detect" ]] && PUBLIC_IP=$(get_public_ip)

    echo -e "\n${CYAN}===============================================================${NC}"
    echo -e "${BGREEN}  Config MikroTik untuk user: ${uname}${NC}"
    echo -e "${CYAN}===============================================================${NC}"
    echo -e "${YELLOW}# Paste perintah ini di terminal MikroTik:${NC}\n"
    echo "/interface l2tp-client"
    echo "add connect-to=${PUBLIC_IP} name=l2tp-${uname} user=${uname} \\"
    echo "    password=${upass} disabled=no add-default-route=no"
    echo
    echo -e "${YELLOW}# IP tunnel user ini di sisi VPS:${NC} ${GREEN}${uip}${NC}"

    echo -e "\n${YELLOW}# Port forward aktif menuju ${uip}:${NC}"
    local found=0
    if [[ -f "$FORWARDS_CONFIG" ]]; then
        while IFS=':' read -r name ext_port int_ip int_port desc; do
            is_comment_or_empty "$name" && continue
            if [[ "$int_ip" == "$uip" ]]; then
                echo -e "   ${GREEN}${PUBLIC_IP}:${ext_port}${NC} → ${int_ip}:${int_port}  ${GRAY}(${desc})${NC}"
                found=1
            fi
        done < "$FORWARDS_CONFIG"
    fi
    [[ $found -eq 0 ]] && echo -e "   ${GRAY}(belum ada; tambah via menu [8] Add Port Forward)${NC}"
    echo -e "${CYAN}===============================================================${NC}"
}

# =============================================
# Backup semua file konfigurasi
# =============================================
backup_config() {
    echo -e "\n${CYAN}=== Backup Configuration ===${NC}\n"

    local ts out
    ts=$(date +%Y%m%d-%H%M%S)
    out="/root/l2tp-backup-${ts}.tar.gz"

    local files=()
    for f in "$L2TP_CONFIG" "$PPP_CONFIG" "$CHAP_SECRETS" "$FORWARDS_CONFIG" "$ROUTES_CONFIG_FILE"; do
        [[ -f "$f" ]] && files+=("$f")
    done

    if [[ ${#files[@]} -eq 0 ]]; then
        warning "Gak ada file konfigurasi buat di-backup. Install L2TP dulu."
        return 1
    fi

    # -P simpan path absolut biar restore balik ke lokasi asli
    if tar -czPf "$out" "${files[@]}" 2>/dev/null; then
        log "Backup dibuat: $out"
        echo -e "${GREEN}✓ Tersimpan di:${NC} ${out}"
        echo -e "${GRAY}  Isi (${#files[@]} file): ${files[*]}${NC}"
    else
        error "Gagal bikin backup."
        return 1
    fi
}

# =============================================
# Restore konfigurasi dari backup
# =============================================
restore_config() {
    echo -e "\n${CYAN}=== Restore Configuration ===${NC}\n"

    local -a backups
    mapfile -t backups < <(ls -1t /root/l2tp-backup-*.tar.gz 2>/dev/null)
    if [[ ${#backups[@]} -eq 0 ]]; then
        warning "Gak ada file backup di /root (pola: l2tp-backup-*.tar.gz)."
        return 1
    fi

    echo -e "${YELLOW}Backup tersedia:${NC}"
    local i=1
    for b in "${backups[@]}"; do
        printf "  ${GREEN}%2d.${NC} %s\n" "$i" "$b"
        i=$((i+1))
    done
    echo

    read -p "Pilih nomor backup (0=batal): " sel
    [[ "$sel" == "0" ]] && { info "Dibatalkan."; return 0; }
    if ! [[ "$sel" =~ ^[0-9]+$ ]] || (( sel < 1 || sel > ${#backups[@]} )); then
        error "Pilihan gak valid."
        return 1
    fi

    local file="${backups[$((sel-1))]}"
    echo -ne "${YELLOW}Restore dari $(basename "$file")? Ini akan menimpa config sekarang (y/N): ${NC}"
    read -r c
    [[ ! "$c" =~ ^[yY]$ ]] && { info "Dibatalkan."; return 0; }

    if tar -xzPf "$file" 2>/dev/null; then
        log "Restore selesai dari $file"
        echo -e "${YELLOW}Restart service biar config kebaca...${NC}"
        systemctl restart xl2tpd 2>/dev/null
        systemctl restart l2tp-forwards 2>/dev/null
        echo -e "${GREEN}✓ Restore & restart service selesai.${NC}"
    else
        error "Gagal restore dari $file."
        return 1
    fi
}
