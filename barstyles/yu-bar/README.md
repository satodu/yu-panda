# Yu Bar

A Ryoku top bar in three styles: Oriental Brutalismo, Galdr and Shizuka. Colours
come from your colour scheme.

- Oriental Brutalismo and Galdr: each panel wears its own composition of the
  notification card's language (marks, dots and seals; brackets, ruler,
  runes, stone and crystal).
- Batteries on the left: the laptop's and wireless devices' (UPower); the
  weakest shows, resting on it lists them.
- Full bar or floating islands, 28 to 60 px, with nine workspace marks.
- Quick menu on the left button: brightness of each monitor (laptop panel or
  DDC), night light and its warmth, do not disturb, keep awake, game mode, Ryoku's
  screenshot tool, launcher and settings. The wheel on the button changes this
  monitor's brightness. The button can be the launcher instead, or absent.
- Hover panels: calendar, music, system, sound, Bluetooth, network,
  notifications, power, launcher, workspaces, active window and phone.
- System tray: 0 to 10 icons with an arrow to the rest (0: the arrow alone), in
  three sizes, in the style's colour or their own; each app's menu drawn in the
  style.
- Sound source: with two or more players, the music panel chooses which one the
  bar, Yu Launcher and Yu Dock show (`Auto` follows the shell). Kept in
  `~/.local/state/yu-panda/media-source.json`.
- Power: lock and suspend at a click; log out, restart and shut down are held.
- Calendar: Ryoku's events and holidays, week numbers, year progress, forecast.
- Phone, over KDE Connect: battery, notifications, ring, send files and
  clipboard, browse, ping, pairing.
- In Ryoku's game mode nothing animates.
- Every item can be moved to the left, middle or right, or off the bar, by
  dragging it in Yu Settings; the clock holds the centre while it is in the
  middle. Each item has its own options there. All per style. English and
  Brazilian Portuguese.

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
| `ddcutil` and access to `/dev/i2c-*` | monitor brightness (Ryoku's service) | the menu says no monitor accepts it |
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
- The menu uses the shell's own services for brightness, night light and the
  desktop switches, runs `ryoku-cmd-ryoshot` for the screenshot and
  `ryoku-shell settings` on its button. Monitors are read only while the menu
  is open or just after the wheel. `~/.local/state/ryoku/flags.json` is read for
  game mode.
- Session actions, notifications and the tray (clicks and menus) go through the
  shell's own services.
- Reads `~/.config/yu-panda/bar.json` and `style.json`, `/proc/uptime`,
  `/proc/cpuinfo`, and the launchers' usage counts.
- Writes `~/.local/state/yu-panda/kde-device` (the phone you picked) and, when
  you add or remove one, Ryoku's calendar events.
- Battery levels come from UPower; nothing is written there.
- No network requests of its own.

## Limits

- No battery item.
- Sending a file shows "Sending", without progress.
- Below about 1300 px of width the middle and the right side can overlap.
- Tried on Hyprland only.

## Licence

GPL-3.0-or-later; see `LICENSE`.

The phone reading in `bin/kde-poll.sh` is adapted from the kdeconnect-status
plugin, MIT, Copyright (c) 2026 vampirejsv; that licence is in
`lib/phone.LICENSE`.
