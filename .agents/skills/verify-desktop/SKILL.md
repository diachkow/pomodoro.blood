---
name: verify-desktop
description: Check the pomodoro macOS app by running it in a hidden window, clicking, pressing keys and looking at real macOS screenshots. Use after every change that could affect the app (UI, keys, theme, core behaviour it shows), and whenever asked how it looks, whether it works, or to debug something visual, even if screenshots aren't mentioned.
---

# Verify the macOS app

`mise run desktop` runs the development build on throwaway data. Its popover is real, but lies under the wallpaper, so the user never sees it, and it never takes their keyboard, mouse, clipboard or browser, nor puts an icon in their menu bar. **Start the app in no other way.**

## Loop

```sh
mise run desktop reset          # wipe the throwaway data
mise run desktop start          # build and launch. The popover is closed, as after a real launch
mise run desktop icon           # open it
mise run desktop shot home      # prints the PNG path
mise run desktop tree           # what is there, and where to click
mise run desktop click 120 20
mise run desktop shot clicked
mise run desktop stop
```

1. **Open every PNG with the `read` tool.** A screenshot nobody looked at is not verification.
2. Compare it with `docs/DESIGN.md`.
3. Fix, `start` again (it rebuilds and restarts), and take the same shots.
4. Repeat in the other theme: `look light`, `look dark`. Then with the keyboard alone: `press tab`, `press space`.
5. `stop`, and say what you checked and what you couldn't.

## Commands

`mise run desktop` alone lists them. What they don't say:

- `icon` opens and closes the popover. So do `press escape` and `leave` for closing. Not sure which it is? `tree` fails when it is closed.
- Commands go to the window that was shown last: the settings after `press cmd+,`, or the popover after `icon`. `press cmd+w` closes the settings. Give a window half a second to open before you click in it, or the click goes to the one before.
- `click` counts in points from the top left corner of the window. `tree` prints the numbers to use. In a screenshot it is `x / 2 - 24` and `y / 2 - 24` on a Retina display.
- `hover` shows what the pointer does to something, and `log` then says which cursor it would show. It stays there for the next shots.
- `down`, `drag` and `up` are the parts of a click, for holding a button and for dragging. Always end with `up`.
- `press` takes a key by its place on a US keyboard. A sequence is separate keys: `press tab space`. Without a key, as in `press ctrl+shift`, it only holds those. `type` writes into the focused field only.
- `tree` prints what VoiceOver sees. It says what exists, the screenshot says whether it looks right. You need both.
- `look` lasts until the next `start`. `less-motion` after it turns on Reduce Motion.
- The throwaway data is in `build/desktop/data` and survives `start`, so you can check that something is remembered.
- `touch build/desktop/data/notices-off` pretends that notifications aren't allowed. ⌃⌥⌘T pretends to be taken by another app.
- `pick <path>` answers when the app asks for a file, and `pick` alone cancels. A path to nothing acts like a file that isn't a sound.
- `log` prints what the app wrote. It says what would have reached the user: `would notify`, `would ring` with the file, `would ask for a file`, `would ask for notifications`, `would open`.
- `later 1500` moves the app's clock ahead by 25 minutes, as if the Mac had slept. That is how to see the end of an interval. It stays ahead until `reset`.
- `icon-shot` draws the icon and its time on a light and a dark menu bar. It is what the app gives to macOS, not a picture of the real menu bar.

## How it works

`scripts/desktop` starts the program in `dev/` and writes commands into a pipe. That app calls `Drive.start` before anything touches AppKit, and ends if it is false. `dev/drive.m` then replaces what would reach the user, and turns each line of the pipe into events. `scripts/capture.swift` takes the pictures, and `scripts/tree.swift` reads the accessibility tree. Both are compiled when they change.

When the app uses something new that reaches the user, such as a sound, a notification or a global hotkey, first make the development build do without it: a pretended layer in `dev/main.blood`, as for opening at login, or a replaced method in `drive.m`.

Things that were hard to find out:

- **The window has to be ten levels below the desktop.** One level below is the wallpaper itself, and the window lies on top of it. And macOS 26 lets no app move a window to another desktop (Space).
- **The first picture of a hidden window shows an older state.** macOS brings it up to date only once somebody captures it. So `capture` throws the first one away, and then takes more until two are the same. Don't replace that with a sleep.
- **The window never gets the keyboard,** so `drive.m` tells it when it would have got or lost it. The popover closes when it loses it, so this matters.

`shot` fails if a window is above the wallpaper. If that ever happens, `stop` at once and fix it first.

## Limits

- Don't use `screencapture`. `shot` captures only our popover, and nothing else of the user's screen.
- `shot` waits until two pictures 0.1 seconds apart are the same, for up to 3 seconds. A flash or a jump on the way doesn't show, and something that never rests can't be captured.
- The icon in the real menu bar, where the popover opens, the shortcut, the sound, notifications, opening at login, staying out of the Dock, and who gets the keyboard when the settings close only exist in the installed app.
- These need the user: a real keyboard and mouse, and how movements feel. Ask instead of claiming them.

## Problems

- *No Screen Recording or Accessibility permission:* the user must grant it to their terminal in System Settings → Privacy & Security, then restart the terminal.
- *No window:* the popover is closed, or the display is asleep or locked.
- *The app exited during startup:* the log is printed, and kept in `build/desktop/log`.
