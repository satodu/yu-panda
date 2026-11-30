# Yu Bar

A Ryoku top bar in three styles: Oriental Brutalismo, Galdr and Shizuka. Colours
come from your colour scheme.

- Full bar or floating islands, 28 to 60 px, with nine workspace marks.
- Hover panels: calendar, music, system, sound, Bluetooth, network,
  notifications, power, launcher, workspaces, active window and phone.
- Power: lock and suspend at a click; log out, restart and shut down are held.
- Calendar: Ryoku's events and holidays, week numbers, year progress, forecast.
- Phone, over KDE Connect: battery, notifications, ring, send files and
  clipboard, browse, ping, pairing.
- Every item can be switched off, per style. English and Brazilian Portuguese.

## Install

RyoStore -> Bar styles -> **Yu Bar**, then Ryoku Settings -> Bar Studio -> BAR
STYLE -> **Yu Bar** -> Save. To go back, pick another bar there.

## Style and options: Yu Settings

The style and this item's options are chosen in **Yu Settings**, a small app that
the store cannot install. Get it once, from the project's repository:

```sh
git clone https://github.com/satodu/yu-panda ~/.local/share/yu-panda && ~/.local/share/yu-panda/app/install-app.sh
```

It adds **Yu Settings** to the app menu. Keep the folder: the app runs from it.
Without it the item uses the Oriental Brutalismo style and its default options.

## What it needs

| Command | Used for | Without it |
| --- | --- | --- |
| `kdeconnect` (`kdeconnect-cli`, `kdeconnect-app`, the daemon) | the phone panel | the phone item stays away |
| `busctl`, `jq` | reading the phone over the session bus | same |
| `zenity` | choosing files to send | **Send** does nothing; dropping a file still works |
| `top`, `ip` | the processes and address in two panels | those lines stay empty |

## What it runs and touches

- `bash bin/kde-poll.sh` while the phone item is on (every 15 s, 3 s with its
  panel open). It only reads from `org.kde.kdeconnect` on the session bus.
- `kdeconnect-cli` and `busctl call` for the phone, only on a click or a drop:
  ring, ping, clipboard, share, refresh, browse, dismiss, accept or refuse a
  pairing.
- `zenity`, `kdeconnect-app`, `top`, `ip -j -4 route get 1.1.1.1` (a local
  routing question, nothing is sent), `ryoku-shell hub open connections`, the
  shell's Bluetooth pairing command, `mkdir`.
- Session actions and notifications go through the shell's own services.
- Reads `~/.config/yu-panda/bar.json` and `style.json`, `/proc/uptime`,
  `/proc/cpuinfo`, and the launchers' usage counts.
- Writes `~/.local/state/yu-panda/kde-device` (the phone you picked) and, when
  you add or remove one, Ryoku's calendar events.
- No network requests of its own.

## Limits

- No system tray and no battery item.
- Sending a file shows "Sending", without progress.
- Below about 1300 px of width the middle and the right side can overlap.
- Tried on Hyprland only.

## Licence

GPL-3.0-or-later; see `LICENSE`.

The phone reading in `bin/kde-poll.sh` is adapted from the kdeconnect-status
plugin, MIT, Copyright (c) 2026 vampirejsv; that licence is in
`lib/phone.LICENSE`.
