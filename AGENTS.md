# pomodoro

A pomodoro timer that lives in the menu bar of a Mac, similar to [TomatoBar](https://github.com/ivoronin/TomatoBar), in [Blood](https://github.com/anomalyco/blood).

How it looks and responds is in `docs/DESIGN.md`, and what comes next in `docs/ROADMAP.md`. Read both before writing code, and if the code has to differ, change them in the same commit. What it does is in the code, and nowhere else.

**Use the words in `docs/GLOSSARY.md`, and no others for the same thing:** in the code, in documents, in commit messages and when you talk to the user. They are the user's words. A new thing gets its name there first.

`../chill` is the user's other app in Blood. Look there for working examples (settings, SQLite, notifications, a movable clock, end-to-end tests), but it is read-only, on Blood 0.0.22, and neither its looks nor its structure are the model here: it is several programs that share code, and this is one.

## Design

Calm, minimal, nothing that asks for attention without need. When in doubt, leave it out: every element, colour, movement, setting and notification has to earn its place. The details are in `docs/DESIGN.md`.

## Development

**Read `docs/DEVELOPMENT.md` before you write or build anything.** It has the tasks, how to look things up in Blood, and the architecture with its rules. They hold for you too. The one thing to know here: outside a shell with mise, prefix a command with `mise exec --`, such as `mise exec -- blood check`.

**Keep it simple.** This is one small app: `src/` is the app, `dev/` its development build, `tests/` the few tests. Don't add packages, layers, interfaces or options for something that might come later. Three similar lines are better than an abstraction with one use. The `blood-style` skill has the details, under "Structure".

`README.md` is for people who have never seen the app. Nothing about development goes there.

## Testing

**Few tests, and only for what would really hurt.** This is the user's rule and overrides Blood's guides, its `new` templates and any general testing skill. A pile of tests written by an AI is worth less than none: nobody reads them, and they slow down every change.

1. **New features are tested by using the app.** Click, type and look, on the built app: `mise run dev` with the `verify-app` skill. A change to something visible isn't done until you have looked at it. This leaves no test behind.
2. **A written test only guards against something severe:** a timer that doesn't end or ends at the wrong time, losing what the user set or recorded, or a development build that touches real data. Before writing one, name the harm it prevents in a sentence. If that sentence is weak, don't write it. Wording, layout, order, limits, error texts and arguments get none.
3. **Where a rule has more cases than anyone can list, let Blood prove it instead of adding examples.** `requires` and `ensures` on the function, a type with a rule, `verify.property` for "always true", and a `verify.Model` for things that happen at once. One of those replaces a page of examples. The same bar applies: only for severe harm.

- When you touch a test, ask whether it still earns its place, and delete it if not. Never add one for coverage, for a bug that can't come back, or because a feature is new.
- Tests live only in `tests/`.
- Always use `mise run test`, which builds every program first. `blood test` alone would test an old build or none.

**Never get in the user's way,** not even for one test. They work and watch videos on this Mac while you test. A window of ours opens only through `mise run dev`, which keeps it under the wallpaper. Never open the app in any other way, and never take the keyboard, mouse, clipboard or browser, or play a sound.

**Never touch real data.** Development builds use only throwaway data, in `build/dev`, and must refuse to run anywhere else. That folder is fixed in the code: no environment variables or arguments, in any build. Never open what `mise run app` builds, and never run `mise run install` unless the user asks: it replaces the app they use. The same goes for `mise run release`, which is public and can't be taken back.

## Commits

- Commit without asking, straight to `main`, and push after every commit. If there is no remote yet, only commit.
- Each commit is one complete increment: it builds, passes `mise run check`, and leaves an app you could install and use.
- Write messages with the `gitmoji-commit` skill.
- **Never use `gh` in this repo.** It is signed in to the user's work account. Plain `git` over SSH uses the personal one, so keep `origin` on an SSH URL. Don't change git or `gh` accounts.

## Skills

| Skill | Use it when |
|---|---|
| `blood` | writing or reviewing any Blood: the language, by its makers. Where it differs from `blood-style` or this file, ours win, above all on tests |
| `blood-style` | the same, and the Objective-C next to it: our rules |
| `verify-app` | anything visible in the app may have changed |
| `gitmoji-commit` | committing |
| `release` | the user asks for a release |
