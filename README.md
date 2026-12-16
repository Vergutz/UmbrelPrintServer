# Vergutz Umbrel App Store

A community app store for umbrelOS with one app:

- **CUPS Print Server** (`vergutz-cups`): shares the USB printers plugged into the Umbrel with every device on the local network.

## Add this store to Umbrel

1. In Umbrel, open **App Store**, click the three dots in the top-right corner and choose **Community App Stores**.
2. Paste `https://github.com/Vergutz/UmbrelPrintServer` and click **Add**.
3. Open the store and install **CUPS Print Server**.

## Using the print server

1. Open the app from the Umbrel home screen (it runs at `http://umbrel.local:6631`, behind your Umbrel login).
2. Go to **Administration → Add Printer** and log in as `admin` with the password Umbrel shows for the app.
3. Choose the USB printer under **Local Printers**, pick its driver and tick **Share This Printer**.
4. Phones, tablets and Macs should find the printer on their own. On Windows, add it by address: `http://umbrel.local:631/printers/<printer name>`.

## How it is built

| What | Why |
| --- | --- |
| Image `anujdatar/cups:26.12.01` | Maintained multi-arch CUPS image with HP, Gutenprint and foo2zjs drivers |
| `network_mode: host` | Clients reach IPP on port 631 and printers are announced on the LAN |
| `web` relay (nginx) on app port 6631 | Opens the CUPS web UI behind the Umbrel login, and works over Tailscale, where CUPS would refuse the hostname on port 631 |
| `/dev/bus/usb` mount with cgroup rule `c 189:* rmw` | USB printer access, including printers plugged in later, without running privileged |
| `/run/dbus` (read-only) | Publishes shared printers through umbrelOS's own Avahi for AirPrint/Bonjour discovery |
| `${APP_DATA_DIR}/data/cups` → `/etc/cups` | Added printers and settings survive restarts and updates |

The image is pinned by tag only, not by digest. To update, change the tag in `vergutz-cups/docker-compose.yml` and `version` in `vergutz-cups/umbrel-app.yml` to a newer monthly release (`YY.MM.01`).

## Screen on the Umbrel box (browser + print folder)

`kiosk-install.sh` sets up a normal browser window on the Umbrel's own screen and a print folder: any PDF saved into `Imprimir` (in the kiosk user's home folder) is printed on `DeskJet2130` and then deleted. In the browser: Ctrl+P, **Save as PDF**, save into `Imprimir`.

umbrelOS updates wipe what is installed on the system, so the installer registers `kiosk-setup.sh` in umbrelOS's `custom-hooks/pre-start` hook (umbrelOS 1.7.2 or newer), which runs it at every boot and reinstalls whatever is missing. Install once, in the umbrelOS terminal:

```
curl -fsSL https://raw.githubusercontent.com/Vergutz/UmbrelPrintServer/main/kiosk-install.sh | sudo bash
```
