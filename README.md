# yu-panda

Personal customizations for the [Ryoku](https://ryoku.dev) desktop, kept in one
place and built piece by piece. Docks come first, then whatever comes next.

> Hobby project. Nothing here is critical.

## What is inside

| Part | Status | Folder |
| --- | --- | --- |
| Notification card (solid, no border, countdown outline) | working | `notifications/` |
| `Notifs` service overlay (pause timer on hover) | working | `services/` |
| Docks inspired by the `art-concept` styles | planned, first goal | `docks/` |

## Install

```sh
./install.sh
```

Copies the parts into `~/.config/ryoku/user_edits/quickshell/shell/`, then runs
`ryoku materialize` and `ryoku-shell reload`. Safe to run again.

## Undo

```sh
ryoku reset quickshell/shell/modules/notifications/NotificationCard.qml
```

and delete the other copied files from the overlay (see `docs/WORKFLOW.md`).

## For agents

Start with [`AGENTS.md`](AGENTS.md). Everything an agent needs is in `docs/`.
