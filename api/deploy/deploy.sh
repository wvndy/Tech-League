#!/usr/bin/env bash
# Mengirim commit terakhir folder api/ ke VPS. Jalankan dari mana saja di dalam repo.
# Kembali ke rilis lama di VPS: ln -sfn ~/jala/rilis/NAMA ~/jala/kini, lalu restart layanan jala-*.
set -euo pipefail
TUJUAN="${JALA_VPS:-jala@43.157.203.128}"
KUNCI="${JALA_KUNCI:-$HOME/.ssh/jala_vps}"
SSH=(ssh -i "$KUNCI" -o BatchMode=yes "$TUJUAN")
RILIS="$(date +%Y%m%d-%H%M%S)-$(git rev-parse --short HEAD)"

git -C "$(git rev-parse --show-toplevel)" archive HEAD:api |
    "${SSH[@]}" "mkdir -p ~/jala/rilis/$RILIS && tar -x -C ~/jala/rilis/$RILIS"

"${SSH[@]}" bash -s "$RILIS" <<'VPS'
set -euo pipefail
export PATH="$HOME/bin:$PATH" PHP_BINARY="$HOME/bin/php" XDG_RUNTIME_DIR="/run/user/$(id -u)"
bersama="$HOME/jala/bersama"
cd "$HOME/jala/rilis/$1"
[ -f "$bersama/.env" ] || { echo "Isi dulu $bersama/.env"; exit 1; }

mkdir -p "$bersama"/storage/{logs,app/{private,public},framework/{cache/data,sessions,views}}
rm -rf storage
ln -s "$bersama/storage" storage
ln -s "$bersama/.env" .env

php ~/bin/composer.phar install --no-dev --classmap-authoritative --no-interaction --no-scripts --no-progress --quiet
php artisan package:discover --quiet
php artisan storage:link --quiet
php artisan config:cache --quiet
php artisan route:cache --quiet
php artisan migrate --force

ln -sfn "$PWD" "$HOME/jala/kini"
mkdir -p ~/.config/systemd/user
cp deploy/*.service ~/.config/systemd/user/
systemctl --user daemon-reload
systemctl --user enable --quiet jala-web jala-agen@1 jala-agen@2 jala-jadwal
systemctl --user restart jala-web jala-agen@1 jala-agen@2 jala-jadwal

for _ in $(seq 1 20); do
    kode=$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:8100/up || true)
    [ "$kode" = 200 ] && break
    sleep 1
done
echo "Rilis $1, /up menjawab $kode"
[ "$kode" = 200 ]

# Simpan tiga rilis terakhir.
ls -1d "$HOME"/jala/rilis/* | head -n -3 | xargs -r rm -rf
VPS
