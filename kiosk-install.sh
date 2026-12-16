#!/bin/bash
# One-time installer for the Umbrel screen setup (browser + print folder).
#
# Run on the Umbrel as:
#   curl -fsSL https://raw.githubusercontent.com/Vergutz/UmbrelPrintServer/main/kiosk-install.sh | sudo bash
#
# It saves kiosk-setup.sh in umbrelOS's custom hooks folder, which survives
# OS updates, adds it to the pre-start hook so it runs at every boot, and runs
# it once now.

set -eu

HOOKS="/home/umbrel/umbrel/custom-hooks"
SETUP="$HOOKS/vergutz-kiosk-setup.sh"
PRESTART="$HOOKS/pre-start"
URL="https://raw.githubusercontent.com/Vergutz/UmbrelPrintServer/main/kiosk-setup.sh"
# Runs the setup as its own background unit, so a long package install
# after an update does not hold up Umbrel's start.
HOOK_LINE="systemd-run --unit=vergutz-kiosk --collect /bin/bash $SETUP"

if [ "$(id -u)" -ne 0 ]; then
  echo "Run with sudo." >&2
  exit 1
fi

install -d -m 755 "$HOOKS"
curl -fsSL "$URL" -o "$SETUP"
chmod 755 "$SETUP"

if [ ! -f "$PRESTART" ]; then
  printf '#!/bin/bash\n' > "$PRESTART"
fi
if ! grep -qF "$SETUP" "$PRESTART"; then
  printf '%s\n' "$HOOK_LINE" >> "$PRESTART"
fi
chmod 755 "$PRESTART"

echo "Hook installed in $PRESTART. Running the setup now (this can take a few minutes)..."
/bin/bash "$SETUP"
