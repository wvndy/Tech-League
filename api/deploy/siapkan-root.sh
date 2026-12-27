#!/usr/bin/env bash
# Dijalankan SATU KALI sebagai root di VPS. Aman diulang.
# Memasang MySQL lokal, membuat database JALA, dan menambah satu alamat di Caddy yang sudah ada.
set -euo pipefail
DOMAIN=jala.43.157.203.128.sslip.io
[ "$(id -u)" = 0 ] || { echo "Jalankan dengan sudo."; exit 1; }

echo "== 1. MySQL"
# Tanpa ini apt bisa me-restart layanan proyek lain.
export DEBIAN_FRONTEND=noninteractive NEEDRESTART_SUSPEND=1
if ! command -v mysqld >/dev/null; then
    apt-get update -q
    apt-get install -y -q --no-install-recommends mysql-server
fi
cat > /etc/mysql/mysql.conf.d/zz-jala.cnf <<'CNF'
[mysqld]
bind-address = 127.0.0.1
mysqlx = OFF
performance_schema = OFF
innodb_buffer_pool_size = 128M
max_connections = 40
default-time-zone = '+07:00'
skip-log-bin
CNF
systemctl enable --quiet mysql
systemctl restart mysql
mysql <<'SQL'
CREATE DATABASE IF NOT EXISTS jala CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE DATABASE IF NOT EXISTS jala_test CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS 'jala'@'localhost' IDENTIFIED WITH auth_socket;
GRANT ALL ON `jala`.* TO 'jala'@'localhost';
GRANT ALL ON `jala\_test`.* TO 'jala'@'localhost';
SQL
echo "Database siap."

echo "== 2. Layanan JALA tetap hidup setelah restart"
loginctl enable-linger jala

echo "== 3. Caddy"
batal() { echo "BERHENTI, Caddy tidak diubah: $1"; exit 1; }
PID=$(pgrep -x caddy || true)
[ "$(echo "$PID" | grep -c .)" = 1 ] || batal "proses caddy tidak tepat satu."
WADAH=$(grep -oE '[0-9a-f]{64}' "/proc/$PID/cgroup" | head -1 || true)
if [ -n "$WADAH" ]; then
    [ "$(docker inspect -f '{{.HostConfig.NetworkMode}}' "$WADAH")" = host ] || batal "wadah Caddy tidak memakai jaringan host."
    BERKAS=$(docker inspect -f '{{range .Mounts}}{{.Destination}}|{{.Source}}{{"\n"}}{{end}}' "$WADAH" |
        awk -F'|' '$1=="/etc/caddy/Caddyfile"{print $2} $1=="/etc/caddy"{print $2"/Caddyfile"}' | head -1)
    C=(docker exec "$WADAH" caddy)
else
    BERKAS=/etc/caddy/Caddyfile
    C=(caddy)
fi
[ -n "$BERKAS" ] && [ -f "$BERKAS" ] || batal "Caddyfile di VPS tidak ditemukan."
echo "Caddyfile: $BERKAS"

situs() {
    curl -s http://127.0.0.1:2019/config/ | grep -oE '"host":\[[^]]*\]' | grep -oE '"[^"]+\.[^"]+"' | tr -d '"' | sort -u |
        grep -vxF "$DOMAIN" | while read -r h; do
        echo "$h $(curl -sk -o /dev/null -m 10 -w '%{http_code}' --resolve "$h:443:127.0.0.1" "https://$h/" || true)"
    done
}

if grep -qF "$DOMAIN" "$BERKAS"; then
    echo "Alamat JALA sudah ada."
else
    SEBELUM=$(situs)
    CADANGAN="/root/Caddyfile.sebelum-jala.$(date +%Y%m%d-%H%M%S)"
    cp -p "$BERKAS" "$CADANGAN"
    printf '\n%s {\n\treverse_proxy 127.0.0.1:8100\n}\n' "$DOMAIN" >> "$BERKAS"
    # Ditulis dengan cat supaya berkas yang terpasang di wadah tetap berkas yang sama.
    if ! "${C[@]}" validate --config /etc/caddy/Caddyfile --adapter caddyfile >/tmp/jala-caddy.log 2>&1 ||
        ! "${C[@]}" reload --config /etc/caddy/Caddyfile --adapter caddyfile >>/tmp/jala-caddy.log 2>&1; then
        cat "$CADANGAN" > "$BERKAS"
        tail -5 /tmp/jala-caddy.log
        echo "BERHENTI: Caddy menolak, isi lama sudah dikembalikan."
        exit 1
    fi
    sleep 3
    SESUDAH=$(situs)
    echo "Cadangan: $CADANGAN"
    if [ "$SEBELUM" = "$SESUDAH" ]; then
        echo "Situs lain menjawab sama seperti sebelumnya:"; echo "$SESUDAH"
    else
        echo "PERIKSA, jawaban situs lain berubah:"; diff <(echo "$SEBELUM") <(echo "$SESUDAH") || true
    fi
fi
echo "SELESAI"
