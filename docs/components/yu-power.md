# Yu Power

The session slip `ryoku-shell power` opens (kind `powerMenu`): Lock, Log out,
Suspend, Restart and Shut down in a row over a dimmed desktop, in the four styles
of yu-panda. Colours come from your colour scheme.

- Lock and Suspend run at once. Log out, Restart and Shut down go to the shell's
  own confirmation first, on the monitor the slip opened on.
- Arrows, Tab and Shift+Tab move; Enter or Space runs the chosen action; Esc or a
  click outside closes it.
- The window exists only while the slip is open or closing.
- Adwaita draws a GNOME-style dialog: no border, round corners, a fade with a small
  settle. Reduced motion and Ryoku's game mode remove the movement.

## Install

It comes with the yu-panda item and its preset (`"powerMenu": "yu-power"`). To pick
it alone, choose **Yu Power** for the power menu in Ryoku Hub; choose Ryoku's again to
go back.

## What it runs and touches

Nothing is started by the slip itself: it asks the shell (`SessionActions.run` for
Lock and Suspend, `ShellState.askSessionAction` for the other three). It reads
`~/.config/yu-panda/style.json` for the style, and nothing else.

## Maintenance

Maintained by Panda (GitHub: [satodu](https://github.com/satodu)). Report
problems at <https://github.com/satodu/yu-panda/issues>.

## Licence

GPL-3.0-or-later; see `LICENSE`.
