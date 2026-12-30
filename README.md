# pomodoro.blood

A pomodoro timer that lives in the menu bar of your Mac. The moon in the menu bar is red when you start, and turns white until it is time for a break.

## Install

You need macOS 15 or later on a Mac with Apple silicon. With [Homebrew](https://brew.sh):

```sh
brew install --cask diachkow/tap/pomodoro-blood
```

Or [download it](https://github.com/diachkow/pomodoro.blood/releases/latest/download/pomodoro-blood.zip), and move pomodoro.blood to your Applications folder.

**The first time you open it,** macOS refuses, because pomodoro.blood isn't registered with Apple. Click Done, and allow it in System Settings → Privacy & Security → Open Anyway. After an update, macOS may ask again.

Written in [Blood](https://github.com/anomalyco/blood). [How to work on it](docs/DEVELOPMENT.md)
