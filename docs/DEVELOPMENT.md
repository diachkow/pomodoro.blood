# Developing pomodoro

It is written in [Blood](https://github.com/anomalyco/blood), a young language that still changes with every version. [DESIGN.md](DESIGN.md) says how the app looks and responds, [GLOSSARY.md](GLOSSARY.md) what we call things, and [ROADMAP.md](ROADMAP.md) what comes next.

## Set up

You need a Mac with Apple silicon, Xcode, and [mise](https://mise.jdx.dev), which installs the rest:

```sh
mise trust
mise install
```

## Tasks

[mise](https://mise.jdx.dev) manages everything: versions in `mise.toml`, tasks in `mise-tasks/`. Add a tool or a task there, not to a shell profile.

| Task | What it does |
|---|---|
| `mise run check` | type check, lint and tests. Before every commit |
| `mise run test` | builds every program and runs the few tests there are |
| `mise run dev` | drives the app on throwaway data, in a hidden window |
| `mise run app` | builds the app for release |
| `mise run install` | installs it into `/Applications`. Quit it from its icon first |
| `mise run release 0.2.0 notes.md` | publishes that version on GitHub and in Homebrew |

**The app never shows up on your screen while it is tested.** Look at it through screenshots: `mise run dev shot home`. They need the Screen Recording permission for your terminal, and `mise run dev tree` needs Accessibility. The script is in `.agents/skills/verify-app/scripts`, next to the skill that explains it.

The pictures in the README are such screenshots on a plain background, by day and by night. They are 1600 pixels wide and shown at 800: at any other size, the dots of the moon shimmer.

The web page is in `site/`: plain files without a build, so `open site/index.html` shows it. A push to `main` that changes it publishes it, with `.github/workflows/site.yml`. It draws the moon as `engraving.blood` does and the icon as `menu_bar.blood` does, and the popovers are screenshots. If the app looks different, change them too.

What gets a test, and what doesn't, is in "Testing" in [AGENTS.md](../AGENTS.md).

## Release

The app is called `pomodoro.blood` wherever people read its name, and `pomodoro-blood` where a name has to be technical, as in the download and in Homebrew. The settings stay in the folder `Pomodoro`, where they have always been.

`mise run release <version> <notes>` checks what is on `main` and pushes a tag with the notes in it. GitHub then builds the app and publishes it, in `.github/workflows/release.yml`, so no Mac of ours needs a token. The task waits until the download is there, and then points Homebrew at it with `mise run cask <version>`. The `release` skill says how to choose the version and write the notes.

The version of the app is the last tag, and its build number is the number of commits. The app is for Apple silicon only, and signed without an Apple Developer account. So macOS blocks what a browser or Homebrew downloaded until you allow it in System Settings. It doesn't check what `curl` downloads, which is why `site/install.sh` is the way to install that we recommend.

Releases are signed with a certificate of our own, in the secret `SIGNING_CERTIFICATE` of the repo. Homebrew compares it, and only if it is the same as before does an update open without another approval. So keep a copy of it, and never make a new one without need. It is a `.p12` with the password `pomodoro`, as `base64`, for the name `pomodoro.blood`.

The cask is in [diachkow/homebrew-tap](https://github.com/diachkow/homebrew-tap). Homebrew's own collection takes only apps that are registered with Apple.

## Blood

Blood is pre-alpha, and nothing you remember about it is reliable. Look things up instead:

- `blood guide <topic>` prints short guides: `language`, `effects`, `ownership`, `ffi`, `testing`, `packages`, `ui`, `traps`, `std`.
- `blood map --sig 'std.text.*pad*'` finds functions by name, and `blood show --docs std.sys.run_batch` explains one.
- The `blood` skill explains the language, its errors and its traps. It is an unchanged copy from [Blood's repository](https://github.com/anomalyco/blood/tree/v0.0.30/skills/blood) at the tag of our version, with the repository's licence.
- The `blood-style` skill has our rules and the traps we already hit. They win where the two differ.

The version is `0.0.30`, pinned in `workspace.blood` and `mise.toml`. Upgrade both together, and the `blood` skill with them, in a commit of its own, never on the way to something else. Blood's own packages follow with `source: .Blood`: run `blood pkg update`, then look at `dev/drive.m` and `src/desktop/desktop.m`, which rely on what pkg/ui does inside.

## Architecture

There are three packages:

```
package.blood, src/   pomodoro        the app
  src/                                the timer, presets, settings, the shortcut, the history and its statistics, where they are saved, and `main`
  src/interface/                      the popover, the settings window, the icon and the time in the menu bar, and the pictures
  src/desktop/                        what pkg/ui doesn't offer: the menu bar icon, the shortcut, notifications, opening at login, links
dev/                  pomodoro_dev    the app on throwaway data, in a hidden window that a script drives
tests/                pomodoro_tests  the few tests there are
assets/                               the fonts and Info.plist, for `mise run app`
tools/icon.swift                      draws the app's icon, for `mise run app`
```

- **A folder is enough to keep things apart.** `dev` is a package so that nothing in it can end up in the installed app, and `tests` because it needs a dependency and rights that the app doesn't. A new package needs a reason like these.
- **The timer knows nothing of the interface or the desktop.** Files directly in `src/`, except `main.blood`, use nothing from `src/interface`, `src/desktop` or `pkg/ui`. No compiler checks this. The interface shows the timer's state and says what the user did.
- **A `service` is for what the development build has to replace:** notifications, the shortcut, opening at login, the clock, and the folder for the settings and the history. The two `main` functions choose, in their `provide`.
- **The history is a line of JSON for every interval,** in `history.jsonl` next to the settings. The app only adds to it, until you clear the statistics, which deletes the file, and it skips a line it can't read. The statistics are counted from it each time, so a new one covers the past too.
- **How long an interval ran goes by the clock that stands still while the Mac sleeps,** and when it ends by the one on the wall. So focus time has no hours in it with the lid closed.
- **The app has to stay at the root of the workspace.** Blood gives the whole machine, `std.sys.Host`, only to a program that no other package depends on, or to the one in the root `package.blood`. `dev` depends on the app.
- **The popover always exists, mostly hidden, and the settings window only while it is open.** pkg/ui listens to `wake` only while a window exists, and with a second one, even a hidden one, it wakes up 60 times a second.
