# Interval Timer

A small timer for [Omarchy](https://omarchy.org) 4 that counts the time between
rounds, whatever a round is for you. One key starts it, the time left fills the
window, and at the end the window lights up in the accent colour with a sound
and a notification. Then it counts how long ago that was, until the same key
starts the next round.

![A running timer](pictures/dark-running.webp)

## Install, open, remove

    ./install.sh                                    # this user only, no sudo
    ~/.local/share/interval-timer/uninstall.sh      # keeps your timers
    ~/.local/share/interval-timer/uninstall.sh --with-timers

Open **Interval Timer** from the Omarchy launcher, or run `interval-timer`.

| What | Where |
| --- | --- |
| Your timers | `~/.config/interval-timer/timers.json` |
| The run that is going on | `~/.local/state/interval-timer/run.json` |
| The app | `~/.local/share/interval-timer/` and `~/.local/bin/interval-timer` |
| The launcher entry and icon | `interval-timer.desktop` and `interval-timer.svg` under `~/.local/share/` |

## Good to know

- A timer has one or more times, each with a label if you want one; a number of
  rounds, or no end; and a sound. The next time starts with Space or by itself.
- Write a time as `1:30`, `90` (seconds), `5m` or `1h 5m`.
- If you close the window during a countdown, the countdown goes on and gives its
  signal. Open the app again within an hour and you are back in the same round.
- The screen does not lock during a countdown, nor for 15 minutes after its end.
- `interval-timer press` is the Space key from anywhere, for a key binding of
  your own in `~/.config/hypr/bindings.lua`:

      o.bind("SUPER + ALT + T", "Interval timer", "interval-timer")
      o.bind("SUPER + ALT + N", "Interval timer: start, pause or next", "interval-timer press")

## How it is made

A [Quickshell](https://quickshell.org) app in QML, as Omarchy's own shell is.
`app/Commons` and `app/Ui` are links to the theme tokens and controls of that
shell in `/usr/share/omarchy/shell`, so the app gets the same fonts, colours,
borders and spacing, and follows them. The price is that an Omarchy update that
changes these controls can break the app.

- `app/Engine.js` has the timing rules, without any window: `node --test tests/`
- `bin/interval-timer` starts the app or talks to the one that is open. It gives
  Hyprland a rule to float the window, in memory only.
- `tools/make-sounds.py` draws the sounds.
