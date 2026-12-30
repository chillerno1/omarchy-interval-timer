# Interval Timer for Omarchy

A timer app for [Omarchy](https://omarchy.org) that counts the time between rounds, whatever a round is for you: sets in
a workout, focus and break, cups of tea. One key starts it, and the time left fills the window so you can read it from
across the room. At the end the window lights up in your theme's accent color, with a sound. Then it counts how long ago
that was, until the same key starts the next round.

![Interval Timer: counting down, a time that has ended, the list of timers, and the set-up of one](preview.png)

*Four views in two themes, Tokyo Night and Catppuccin Latte. The timers are made up. More in [pictures/](pictures).*

It's built from the same controls as Omarchy's own shell, so the fonts, colors, borders and spacing are the ones you
already have, and they change with your theme while the app is open. So does its icon.

## Requirements

- Omarchy 4 with the Omarchy shell. Made and tested on 4.6.1.
- Nothing else. The installer checks for the few tools it uses, which Omarchy already includes.

## Install

```sh
git clone https://github.com/chillerno1/omarchy-interval-timer
cd omarchy-interval-timer
./install.sh
```

It installs for your user only and never asks for `sudo`. Then open **Interval Timer** from the launcher, or run
`interval-timer`. You can delete the clone afterwards.

To update, run `git pull` and `./install.sh` again. Your timers stay.

## Use

You start with one example, a break of 1:30. Press `E` to change it, or `N` to make your own.

| Where | Keys |
|---|---|
| Timers | `↑` `↓` select, `Space` start, `Enter` open, `N` new, `E` edit, `D` delete, `Esc` close |
| A running timer | `Space` start, pause, go on or start the next one, `N` skip to the next, `R` restart this time, `S` stop, `Esc` back to the timers |
| Set-up | `↑` `↓` or `Tab` between fields, `←` `→` and `Enter` choose, `Ctrl+T` add a time, `Ctrl+S` save, `Esc` cancel |

The keys that work are always shown along the bottom of the window, and you can click them too.

Each timer has:

- **One or more times.** Give each a label if you like, such as Focus 25:00 and Break 5:00. Write a time as `1:30`, `90`
  (seconds), `5m` or `1h 5m`.
- **Rounds.** A number, or empty for no end.
- **What starts the next one.** `Space`, or by itself.
- **A sound**: chime, bell, beeps or none.
- **A notification**, for when the window isn't in front.

If you close the window during a countdown, the countdown goes on and still gives its signal. Open the app again within
an hour and you're back in the same round. The screen doesn't lock during a countdown, nor for 15 minutes after it ends.

### Keys from anywhere

`interval-timer press` does what `Space` does, without the window in front. To bind it, add lines like these to
`~/.config/hypr/bindings.lua`:

```lua
o.bind("SUPER + ALT + T", "Interval timer", "interval-timer")
o.bind("SUPER + ALT + N", "Interval timer: start, pause or next", "interval-timer press")
```

The installer doesn't add them for you.

## What it touches

There's no account, no network and no tracking. This is what it puts on your computer:

| What | Where |
|---|---|
| Your timers | `~/.config/interval-timer/timers.json` |
| The run in progress | `~/.local/state/interval-timer/run.json` |
| The app | `~/.local/share/interval-timer/` and `~/.local/bin/interval-timer` |
| The launcher entry | `~/.local/share/applications/interval-timer.desktop` |
| The icon | `~/.local/share/icons/hicolor/scalable/apps/interval-timer.svg` |

- **Your timers are plain JSON**, so you can back them up or edit them by hand. If the file has a mistake in it, the app
  says so and leaves it alone.
- **It doesn't edit your Hyprland or Omarchy config.** The window floats through a rule that exists only in the running
  Hyprland, the way Omarchy's own About window does it.

## Remove

```sh
~/.local/share/interval-timer/uninstall.sh                  # keeps your timers
~/.local/share/interval-timer/uninstall.sh --with-timers    # removes them too
```

## Develop

```sh
node --test                  # the timing rules, without a window
bin/interval-timer           # run it from the clone, without installing
tools/make-preview.sh        # rebuild preview.png from pictures/ (ImageMagick)
python3 tools/make-sounds.py # draw the three sounds again (ffmpeg)
```

It's a [Quickshell](https://quickshell.org) app in QML, as Omarchy's shell is.

- `app/Engine.js` holds the timing rules and knows nothing about windows, which is why plain Node can test it.
- `app/shell.qml` is the window. `TimerList.qml`, `RunView.qml` and `EditView.qml` are its three views.
- `app/Store.qml` reads and writes the two JSON files.
- `app/Commons` and `app/Ui` are links to the theme and controls of Omarchy's shell in `/usr/share/omarchy/shell`. That's
  how the app looks native, and it has a price: Omarchy doesn't promise to keep those controls stable, so an update can
  break the app. If it does, please [open an issue](https://github.com/chillerno1/omarchy-interval-timer/issues).

## License

MIT, see [LICENSE](LICENSE). This is a community app, not part of Omarchy.
