# yu-panda

Personal customizations for the [Ryoku](https://ryoku.dev) desktop, kept in one
place and built piece by piece. Docks come first, then whatever comes next.

> Hobby project. Nothing here is critical.

## What is inside

| Part | Status | Folder |
| --- | --- | --- |
| Notification card (solid, no border, countdown outline) | working | `notifications/` |
| `Notifs` service overlay (pause timer on hover) | working | `services/` |
| Docks inspired by the `art-concept` styles | working (`yu-dock`) | `docks/` |
| App launcher in the same three styles | working (`yu-launcher`) | `launchers/` |
| Yu Settings: style, launcher, dock, top bar and notification options | working | `app/` |
| Top bar with hover panels, power menu, calendar and KDE Connect (`yu-bar`) | working | `barstyles/` |
| Notification card as a store item (`yu-card`) | packed, not published | `notifications/yu-card/` |

## Install

```sh
./install.sh
```

Copies the parts into `~/.config/ryoku/user_edits/quickshell/shell/`, then runs
`ryoku materialize` and `ryoku-shell reload`. Safe to run again.

## Yu Settings

```sh
app/install-app.sh
```

Adds **Yu Settings** to the app menu. Choose the style first; the launcher, dock
and top bar options are kept per style (`launcher.json`, `dock.json` and
`bar.json` in `~/.config/yu-panda/`). The **Top bar** page only writes the
options; the bar itself is chosen elsewhere.

Yu Settings, the launcher and the dock follow the language set in Ryoku
(English and Brazilian Portuguese).

## Only Yu Settings, without the bar

Installing **Yu Bar** from the store already brings Yu Settings. Without the
bar, for the other items:

```sh
git clone https://github.com/satodu/yu-panda ~/.local/share/yu-panda && ~/.local/share/yu-panda/app/install-app.sh
```

## Undo

```sh
ryoku reset quickshell/shell/modules/notifications/NotificationCard.qml
```

and delete the other copied files from the overlay (see `docs/WORKFLOW.md`).

## Store

Nothing is published. See [`docs/STORE.md`](docs/STORE.md).

## Licence

GPL-3.0-or-later ([`LICENSE`](LICENSE)); third-party work is listed in
[`NOTICE`](NOTICE).

## For agents

Start with [`AGENTS.md`](AGENTS.md). Everything an agent needs is in `docs/`.
