# pomodoro: spec

A pomodoro timer in the menu bar of a Mac, similar to [TomatoBar](https://github.com/ivoronin/TomatoBar), with presets.

## The timer

- **A preset** says how long you focus and how long you rest: `25/5`. It also has a long break, and how many rounds of focus come before it. You can give it a name of up to 14 letters, such as `deep work`. Without one it is called `25/5`.
- **Start** begins with the first round. After every focus there is a break, and after the last round of the set a long one. Then the set begins again.
- **While you focus,** the panel says which round it is and when it ends: `deep work 2/3 until 17:21`.
- **Pause** keeps what is left. **Skip** goes on to the next interval, which starts at once. **Stop** goes back to the beginning.
- **When an interval ends** you hear a sound and see a notification. Then the break starts by itself, but the next focus waits for you. Both can be changed.
- The button in the notification skips the break, or starts what waits. A click on the notification opens the panel.
- **The timer goes by the clock on the wall,** so it is right after the Mac has slept. If a break is over by then too, the next focus waits. Focus never starts by itself after sleep.
- Quitting the app stops the timer. Only "quit" in the panel does that, which is there while nothing runs. ⌘Q just puts away the panel or the settings window, and the timer goes on.

## Presets

- At first there are 25/5, 50/10 and 40/20. You can have up to four. One always stays.
- **A click with the right button** opens a menu on a preset, where the pointer is: edit, which opens the settings window on that preset, or delete. ⌃ and a click does too, and ⌃Return for the one the keyboard is on.
- **A change counts at once,** as everywhere in the settings. Only the timer goes on with what it started with, until you start again. "new preset" there adds one of 15/5 and opens it.
- Drag them into the order you like, or move the one the keyboard is on with ⌥↑ and ⌥↓.
- Type a number, or press − and + for one more or less. Holding them goes on until you let go, and gets faster. ↑ and ↓ do the same in the field. Too much becomes the most there can be.
- Focus and the long break take 1 to 60 minutes, a break 1 to 30, and a set 1 to 8 rounds.
- The one you used last is chosen the next time.

## The menu bar

- The icon shows how much is left, and whether you focus or rest. While the timer runs, or is paused, minutes and seconds stand next to it, or only the minutes, such as `17m`.
- A click opens the panel. ⌘, opens the settings from there. ⌃⌥P starts, pauses and goes on from anywhere, without opening it.

## Settings

They have a window of their own, with a column on the left: the general ones, sounds, every preset, and about, which says the version, who made the app and where its source is. ⌘W closes it, and so does ⌘Q. The app isn't in the Dock, so closing it gives the keyboard back to the app you came from.

| | At first |
|---|---|
| Start/pause anywhere | ⌃⌥P |
| Moon in the menu bar | plain, not red |
| Time in the menu bar | with seconds, not only minutes or off |
| Auto-start breaks | on |
| Auto-start focus | off |
| Notifications | on |
| Open at login | off |
| Sound after focus | Glass |
| Sound after a break | Glass |

**To change the shortcut,** click it and press other keys. They need ⌃, ⌥ or ⌘, unless it is one of F1 to F20, or you couldn't type any more. Esc keeps the old ones, and so does a click elsewhere. ⌫ leaves it empty. If another app has taken them, the settings say so, as far as macOS tells.

**For the sounds,** you choose among the 14 that come with macOS, none, or a file of your own. A click plays one, and the list stays open, so you can compare. There is room for one file, which both can use. The app copies it, so you can move or delete yours, and plays 10 seconds of it at most. Whatever you do with the timer ends the sound. If the copy is gone, you hear Glass.

If macOS doesn't allow notifications, the settings say so in place of the switch, with a link to where you can.

These are saved at once, in `settings.json`, and your own sound in a folder `sound`. Both are in `~/Library/Application Support/Pomodoro`. If `XDG_CONFIG_HOME` is set, the settings are in `$XDG_CONFIG_HOME/pomodoro-blood` instead, and if `XDG_DATA_HOME` is, the sound is in `$XDG_DATA_HOME/pomodoro-blood`. What was in the usual folder is copied there the first time. macOS doesn't give apps the variables of your shell, so set them with `launchctl setenv` at every login, before the app opens. If `settings.json` can't be understood, it is kept as `settings.json.broken`, and the app starts with the usual settings.

## Left out on purpose

Ticking and winding up, which TomatoBar has. Statistics. More than one shortcut. How loud the sound is, which the Mac sets. Ringing again if you don't come back, and more minutes before a break.
