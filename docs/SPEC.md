# pomodoro: spec

A pomodoro timer in the menu bar of a Mac, similar to [TomatoBar](https://github.com/ivoronin/TomatoBar), with presets.

## The timer

- **A preset** says how long you focus and how long you rest: `25/5`. It also has a long break, and how many rounds of focus come before it.
- **Start** begins with the first round. After every focus there is a break, and after the last round of the set a long one. Then the set begins again.
- **Pause** keeps what is left. **Skip** goes on to the next interval, which starts at once. **Stop** goes back to the beginning.
- **When an interval ends** you hear a sound and see a notification. Then the break starts by itself, but the next focus waits for you. Both can be changed.
- The button in the notification skips the break, or starts what waits. A click on the notification opens the panel.
- **The timer goes by the clock on the wall,** so it is right after the Mac has slept. If a break is over by then too, the next focus waits. Focus never starts by itself after sleep.
- Quitting the app stops the timer.

## Presets

- At first there are 25/5, 50/10 and 40/20. You can change and delete each of them, and have up to four. One always stays.
- Drag them into the order you like, or move the one the keyboard is on with ⌥← and ⌥→.
- Type a number, or press − and + for one more or less. Holding them goes on until you let go, and gets faster. ↑ and ↓ do the same in the field. Too much becomes the most there can be.
- Focus and the long break take 1 to 60 minutes, a break 1 to 30, and a set 1 to 8 rounds.
- The one you used last is chosen the next time.

## The menu bar

- The icon shows how much is left, and whether you focus or rest. While the timer runs, or is paused, minutes and seconds stand next to it.
- A click opens the panel. ⌃⌥P starts, pauses and goes on from anywhere, without opening it. If another app has taken it, the settings say so.

## Settings

| | At first |
|---|---|
| Time in the menu bar | on |
| Auto-start breaks | on |
| Auto-start focus | off |
| Sound at the end | on |
| Open at login | off |

Everything is saved at once, in `~/Library/Application Support/Pomodoro/settings.json`. If that file can't be understood, it is kept as `settings.json.broken`, and the app starts with the usual settings.

## Left out on purpose

Ticking and winding up, which TomatoBar has. Statistics. Another shortcut than ⌃⌥P.
