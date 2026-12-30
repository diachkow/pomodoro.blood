# Developing pomodoro

It is written in [Blood](https://github.com/anomalyco/blood), a young language that still changes with every version. [SPEC.md](SPEC.md) says what the app does, [DESIGN.md](DESIGN.md) how it looks, and [ROADMAP.md](ROADMAP.md) what comes next.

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
| `mise run desktop` | drives the app on throwaway data, in a hidden window |
| `mise run app` | builds the app for release |
| `mise run install` | installs it into `/Applications`. Quit it from its icon first |
| `mise run release 0.2.0 notes.md` | publishes that version on GitHub and in Homebrew |

**The app never shows up on your screen while it is tested.** Look at it through screenshots: `mise run desktop shot home`. They need the Screen Recording permission for your terminal, and `mise run desktop tree` needs Accessibility. The script is in `.agents/skills/verify-desktop/scripts`, next to the skill that explains it.

The pictures in the README are such screenshots on a plain background, by day and by night. They are 1600 pixels wide and shown at 800: at any other size, the dots of the moon shimmer.

The web page is in `site/`: plain files without a build, so `open site/index.html` shows it. A push to `main` that changes it publishes it, with `.github/workflows/site.yml`. It draws the moon as `engraving.blood` does and the icon as `mac.m` does, and the panels are screenshots. If the app looks different, change them too.

What gets a test, and what doesn't, is in "Testing" in [AGENTS.md](../AGENTS.md).

## Release

The app is called `pomodoro.blood` wherever people read its name, and `pomodoro-blood` where a name has to be technical, as in the download and in Homebrew. The settings stay in the folder `Pomodoro`, where they have always been.

`mise run release <version> <notes>` checks what is on `main` and pushes a tag with the notes in it. GitHub then builds the app and publishes it, in `.github/workflows/release.yml`, so no Mac of ours needs a token. The task waits until the download is there, and then points Homebrew at it with `mise run cask <version>`. The `release` skill says how to choose the version and write the notes.

The version of the app is the last tag, and its build number is the number of commits. The app is for Apple silicon only, and signed without an Apple Developer account, so macOS asks for approval the first time.

The cask is in [diachkow/homebrew-tap](https://github.com/diachkow/homebrew-tap). Homebrew's own collection takes only apps that are registered with Apple.

## Blood

Blood is pre-alpha, and nothing you remember about it is reliable. Look things up instead:

- `blood guide <topic>` prints short guides: `language`, `effects`, `ownership`, `ffi`, `testing`, `packages`, `ui`, `traps`, `std`.
- `blood map --sig 'std.text.*pad*'` finds functions by name, and `blood show --docs std.sys.run_batch` explains one.
- The `blood` skill explains the language, its errors and its traps. It is an unchanged copy from [Blood's repository](https://github.com/anomalyco/blood/tree/v0.0.26/skills/blood) at the tag of our version, with the repository's licence.
- The `blood-style` skill has our rules and the traps we already hit. They win where the two differ.

The version is `0.0.26`, pinned in `workspace.blood` and `mise.toml`. Upgrade both together, and the `blood` skill with them, in a commit of its own, never on the way to something else. Blood's own packages follow with `source: .Blood`: run `blood pkg update`, then look at `pkg/drive/drive.m` and `pkg/mac/mac.m`, which rely on what pkg/ui does inside.

## Architecture

```
pkg/core           pomodoro              the rules of the timer, and the services the outside world provides
pkg/local          pomodoro.local        keeps the settings in a file
pkg/panel          pomodoro.panel        the panel under the icon, its pictures, and what it does
pkg/mac            pomodoro.mac          the menu bar icon, the shortcut, notifications, light or dark, opening at login
pkg/drive          pomodoro.drive        hides and drives the window of a development build
apps/desktop       pomodoro_desktop      the app that gets installed
apps/desktop-dev   pomodoro_desktop_dev  the same on throwaway data, driven by a script
tools/icon.swift                         draws the app's icon, for `mise run app`
tests/apps                               runs the built programs
tests/rules                              proofs about the core
```

- **Every rule of the timer is in the core.** The panel shows its state and says what the user did.
- **Dependencies point inward.** Everything may depend on `pomodoro`, which depends on nothing. Apps never depend on each other: Blood gives the whole machine, `std.sys.Host`, only to a program no other package depends on. So what the two share is in `pkg/panel`.
- **The outside world is a `service`,** in our own words. An implementation is a `layer`, and only an app's `main` names one, in its `provide`.
- **A package begins where C code, a capability or an optional dependency begins,** not around every topic.
- **A signature tells what a function touches.** In the core, `needs` may name the core's own services and `std.sys.Clock`, nothing else.
- **No type of a library in the core's surface.** `std` types are fine.
- **One window, always there, mostly hidden.** pkg/ui listens to `wake` only while a window exists, and with a second one it wakes up 60 times a second.
