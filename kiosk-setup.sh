#!/bin/bash
# Sets up the screen on the Umbrel box: a normal browser window that opens
# Umbrel, plus a print folder (~/Imprimir) whose PDFs are sent to the printer.
#
# umbrelOS updates wipe packages and settings outside its data folder, so this
# script is run at every boot by the custom pre-start hook (see
# kiosk-install.sh). It only changes what is missing, so running it again is
# safe.

set -u

PRINTER="DeskJet2130"
KIOSK_USER="kiosk"
KIOSK_HOME="/home/$KIOSK_USER"
PACKAGES="xorg openbox chromium lightdm cups-client curl"

log() { echo "[vergutz-kiosk] $*"; }

# Keep installed packages across normal reboots. Updates still reset the
# system, which is why this script runs again at every boot.
if command -v rugix-ctrl >/dev/null 2>&1; then
  rugix-ctrl state overlay force-persist true || log "could not set overlay persistence"
fi

missing=""
for p in $PACKAGES; do
  dpkg -s "$p" >/dev/null 2>&1 || missing="$missing $p"
done

if [ -n "$missing" ]; then
  log "installing:$missing"
  # Wait up to two minutes for the network after boot.
  for _ in $(seq 60); do
    getent hosts deb.debian.org >/dev/null 2>&1 && break
    sleep 2
  done
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -q || { log "apt-get update failed"; exit 1; }
  # shellcheck disable=SC2086
  apt-get install -y -q $missing || { log "package install failed"; exit 1; }
fi

if ! id "$KIOSK_USER" >/dev/null 2>&1; then
  log "creating user $KIOSK_USER"
  useradd -m -s /bin/bash "$KIOSK_USER"
fi

install -d -o "$KIOSK_USER" -g "$KIOSK_USER" "$KIOSK_HOME/.config/openbox" "$KIOSK_HOME/Imprimir"

# Log in automatically as the kiosk user into an Openbox session.
install -d /etc/lightdm/lightdm.conf.d
cat > /etc/lightdm/lightdm.conf.d/50-kiosk.conf <<EOF
[Seat:*]
autologin-user=$KIOSK_USER
autologin-user-timeout=0
user-session=openbox
EOF

# Session start: wait for Umbrel, open the browser (reopened if closed), and
# print every PDF saved into ~/Imprimir. Printing goes through lp because the
# browsers' own print path drops jobs on this box.
cat > "$KIOSK_HOME/.config/openbox/autostart" <<EOF
xset s off -dpms
for i in \$(seq 30); do curl -sf -o /dev/null http://localhost && break; sleep 2; done
while true; do chromium --start-maximized --no-first-run --noerrdialogs http://localhost; sleep 2; done &
while true; do for f in "\$HOME"/Imprimir/*.pdf; do [ -e "\$f" ] && lp -d $PRINTER "\$f" && rm -f "\$f"; done; sleep 3; done &
EOF
chown "$KIOSK_USER:$KIOSK_USER" "$KIOSK_HOME/.config/openbox/autostart"

systemctl set-default graphical.target >/dev/null 2>&1
if ! systemctl is-active --quiet lightdm; then
  log "starting the screen session"
  systemctl start lightdm
fi

log "done"
