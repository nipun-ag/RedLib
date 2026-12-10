#!/bin/sh
# Set up RedLib on a Debian server that has nginx. Run as root from this folder's copy on the server. Safe to run again.
set -eu
here=$(dirname "$(readlink -f "$0")")
export DEBIAN_FRONTEND=noninteractive

if ! command -v doppler >/dev/null; then
  curl -sLf --retry 3 https://packages.doppler.com/public/cli/gpg.DE2A7741A397C129.key | gpg --dearmor --yes -o /usr/share/keyrings/doppler.gpg
  echo "deb [signed-by=/usr/share/keyrings/doppler.gpg] https://packages.doppler.com/public/cli/deb/debian any-version main" > /etc/apt/sources.list.d/doppler.list
fi
apt-get update -qq
apt-get install -y -qq doppler git python3-venv >/dev/null

id redlib >/dev/null 2>&1 || useradd --system --home /var/lib/redlib --shell /usr/sbin/nologin redlib
# redlib may pass through nipun's home to its code, but cannot list it.
chmod 711 /home/nipun
sudo -u nipun mkdir -p /home/nipun/apps
[ -d /home/nipun/apps/redlib/.git ] || sudo -u nipun git clone --quiet https://github.com/nipun-ag/RedLib.git /home/nipun/apps/redlib
sudo -u nipun sh -c 'umask 022; cd /home/nipun/apps/redlib && git pull --quiet origin main && { [ -d venv ] || python3 -m venv venv; } && venv/bin/pip install --quiet -r requirements.txt'

install -m 755 "$here/redlib-token" /usr/local/sbin/redlib-token
cp "$here/redlib.service" /etc/systemd/system/redlib.service
[ -f /etc/nginx/sites-available/redlib ] || cp "$here/nginx.conf" /etc/nginx/sites-available/redlib
ln -sf /etc/nginx/sites-available/redlib /etc/nginx/sites-enabled/redlib
nginx -t
systemctl daemon-reload
systemctl enable redlib
systemctl reload nginx
[ ! -f /etc/redlib/doppler.env ] || systemctl restart redlib
