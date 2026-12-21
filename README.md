# yu-panda

Personal customizations for the [Ryoku](https://ryoku.dev) desktop, packaged as
one Ryoku 2 store item. A top bar, dock, launcher, volume pill, clipboard panel,
notification card and Super+Escape menu, each drawn in four styles: Oriental
Brutalismo, Galdr, Shizuka and Adwaita.

> Hobby project. Nothing here is critical. Nothing is published.

## What is inside

| Component | Kind | Folder |
| --- | --- | --- |
| Top bar with hover panels, power menu, calendar and KDE Connect, plus Yu Settings | bar | `package/qml/components/bar/yu-bar/` |
| Dock (app strip on a screen edge) | dock | `package/qml/components/dock/yu-dock/` |
| App launcher | launcher | `package/qml/components/launcher/yu-launcher/` |
| Volume and brightness pill | osd | `package/qml/components/osd/yu-osd/` |
| Clipboard panel | clipboard | `package/qml/components/clipboard/yu-clipboard/` |
| Notification card | notification | `package/qml/components/notification/yu-card/` |
| Super+Escape menu | sidebar | `package/qml/components/sidebar/yu-menu/` |
| Power menu | powerMenu | `package/qml/components/powerMenu/yu-power/` |

Each component has its own README in `docs/components/`.

## Install (this machine only)

```sh
dev/package-local.sh check     # checks the shared copies and the package
dev/package-local.sh install   # installs the item here; selects nothing
dev/package-local.sh remove    # uninstalls it
```

Yu Settings is part of the bar component. It follows the language set in Ryoku
(English and Brazilian Portuguese) and stores its options in `~/.config/yu-panda/`.

## Licence

GPL-3.0-or-later ([`LICENSE`](LICENSE)); third-party work is listed in
[`NOTICE`](NOTICE).

## For agents

Start with [`AGENTS.md`](AGENTS.md). Everything an agent needs is in `docs/`.
