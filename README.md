<p align="center"><img src="docs/images/icon.png" width="128" alt=""></p>

<h1 align="center">pomodoro.blood</h1>

<p align="center"><b>A pomodoro timer that lives in the menu bar of your Mac.</b><br>
A red moon to focus, a white one to rest.</p>

<p align="center"><a href="https://diachkow.github.io/pomodoro.blood/">Try it on the web page</a></p>

<p align="center"><picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-dark.png">
  <img src="docs/images/hero-light.png" width="800" alt="The popover under the icon in the menu bar, twice. During focus it shows a large red moon and the time that is left, during a break a white one. Below are pause, skip and stop, and the settings.">
</picture></p>

Work for 25 minutes, rest for 5, and take a longer break after a few rounds. That is all it does. It tells you when an interval is over, and stays out of your way until then.

## The moon is the timer

<p align="center"><picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/menu-bar-dark.png">
  <img src="docs/images/menu-bar-light.png" width="800" alt="The icon at four moments of a focus, going from a full moon to only its outline, and at four moments of a break, growing back.">
</picture></p>

You see how far you are without opening anything. The moon in the menu bar is full when you start, and wanes until it is time for a break. Then it grows back. It has the colour of the icons next to it, or is red, if you like that better. The time stands next to it, with seconds, only in minutes, or not at all.

## Your own rhythm

<p align="center"><picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/presets-dark.png">
  <img src="docs/images/presets-light.png" width="800" alt="The popover with three presets, 25/5, deep work and 40/20, and a menu to edit or delete one. Behind it the settings window, with the name of a preset, its minutes of focus, break and long break, and the number of rounds.">
</picture></p>

- **Up to four presets,** with names if you like. Click one to use it, right-click to change it, drag to put them in order.
- **⌃⌥P starts and pauses** from any app, or whatever keys you like better.
- **A sound and a notification** when an interval ends. Choose among the sounds of macOS, or bring your own. Breaks start by themselves, focus waits for you, and you can change all of it.
- **Light and dark,** as your Mac is. It works with the keyboard and VoiceOver too.
- **No account.** Your settings and your history stay on your Mac.

## How much you focused

<p align="center"><picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/statistics-dark.png">
  <img src="docs/images/statistics-light.png" width="800" alt="The statistics in the settings window: how long you focused today and in how many rounds, a bar for every day of this week, and a small moon for every day of the month, fuller the more you focused.">
</picture></p>

Today, this week and this month, in the settings when you want to know. Every day of the month is a small moon, fuller the more you focused. Only time with the Mac awake counts. There are no goals, no days in a row to keep up, and nothing reminds you. A day off is fine.

## Install

You need macOS 15 or later, on a Mac with Apple silicon.

**The smooth way:** paste this into Terminal. The app lands in your Applications folder and opens right away. To update, run it again.

```sh
curl -fsSL https://diachkow.github.io/pomodoro.blood/install.sh | sh
```

macOS doesn't check what you install like this, so have a look at [the script](site/install.sh) if you want to be sure.

**With [Homebrew](https://brew.sh):** for those who like a package manager to look after their apps.

```sh
brew install --cask diachkow/tap/pomodoro-blood
```

The downside: macOS blocks the app the first time you open it, because it isn't registered with Apple. Click Done, then allow it in System Settings → Privacy & Security → Open Anyway. After an update, you may have to do that again. The same goes for the zip on the [releases page](https://github.com/diachkow/pomodoro.blood/releases).

## More

[Why it looks like this](docs/DESIGN.md) · [How to work on it](docs/DEVELOPMENT.md)

Written in [Blood](https://github.com/anomalyco/blood). Free to use and change under the [MIT license](LICENSE). The fonts, Anton and OpenMono, have their own: the [SIL Open Font License](assets/fonts).
