[![BloodPkg](https://bloodpkg.org/badge/diachkow/pomodoro.blood.svg)](https://bloodpkg.org/pkg/diachkow/pomodoro.blood/)

<p align="center"><img src="docs/images/icon.png" width="128" alt=""></p>

<h1 align="center">pomodoro.blood</h1>

<p align="center"><b>A pomodoro timer that lives in the menu bar of your Mac.</b><br>
A red moon to focus, a white one to rest.</p>

<p align="center"><a href="https://diachkow.github.io/pomodoro.blood/">Try it on the web page</a></p>

<p align="center"><picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-dark.png">
  <img src="docs/images/hero-light.png" width="800" alt="The panel under the icon in the menu bar, twice. During focus it shows a large red moon and the time that is left, during a break a white one. Below are pause, skip and stop.">
</picture></p>

Work for 25 minutes, rest for 5, and take a longer break after a few rounds. That is all it does. It tells you when an interval is over, and stays out of your way until then.

## The moon is the timer

<p align="center"><picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/menu-bar-dark.png">
  <img src="docs/images/menu-bar-light.png" width="800" alt="The icon at five moments of a focus, going from all red to none, and at five moments of a break, going back to red.">
</picture></p>

You see how far you are without opening anything. The moon in the menu bar is red when you start, and the red shrinks until it is time for a break. Then it comes back. The minutes stand next to it, unless you turn them off.

## Your own rhythm

<p align="center"><picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/presets-dark.png">
  <img src="docs/images/presets-light.png" width="800" alt="The panel with three presets, 25/5, 50/10 and 40/20, and a menu to edit or delete one. Next to it the page of a preset, with the minutes of focus, break and long break, and the number of rounds.">
</picture></p>

- **Up to four presets.** Click one to use it, right-click to change it, drag to put them in order.
- **⌃⌥P starts and pauses** from any app.
- **A sound and a notification** when an interval ends. Breaks start by themselves, focus waits for you, and you can change both.
- **Light and dark,** as your Mac is. It works with the keyboard and VoiceOver too.
- **No account.** Your settings stay on your Mac.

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

[What it does in detail](docs/SPEC.md) · [Why it looks like this](docs/DESIGN.md) · [How to work on it](docs/DEVELOPMENT.md)

Written in [Blood](https://github.com/anomalyco/blood). Free to use and change under the [MIT license](LICENSE). The fonts, Anton and OpenMono, have their own: the [SIL Open Font License](assets/fonts).
