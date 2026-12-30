---
name: release
description: Publish a version of pomodoro on GitHub. Use only when the user asks for a release, or when one failed halfway.
---

# Release

Everything here is public at once. Only do it when the user asked for a release.

1. **Look at what is new:** `git log --oneline $(git describe --tags --abbrev=0)..`. If nothing a user would notice changed, say so and ask.
2. **Choose the version,** unless the user named one. While it begins with 0: a new feature raises the second number, only fixes raise the third.
3. **Write the notes** into `build/notes.md`, which Git ignores. They are for people who use the app, not for those who write it: what they can do now, in a few short lines, the most important first. No commit messages, nothing about code. No title either, the version is one.
4. **Run it:** `mise run release <version> build/notes.md`. It checks, pushes the tag, and waits until GitHub has built and published the app, a few minutes.
5. **Check what people get.** Download it into a new, empty folder, unpack it with `ditto -x -k`, and check `codesign --verify --strict`, that `codesign -d -r-` names a `certificate leaf`, the same as in the version before, the version in `Info.plist` and `lipo -archs`. Never open it.

## If it fails

- **Before the tag was pushed:** fix it and start again. If the tag is already here, remove it with `git tag -d v<version>`.
- **After that, and nothing was published:** the reason is on https://github.com/diachkow/pomodoro.blood/actions. Fix it, commit, delete the tag here and with `git push origin :v<version>`, and run it again with the same version.
- **Published, but Homebrew doesn't have it:** `mise run cask <version>`.
- **Once it is published, never move the tag** or replace the file. People already have it. Publish the next version.
