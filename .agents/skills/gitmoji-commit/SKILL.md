---
name: gitmoji-commit
description: Commit work in the pomodoro repo with gitmoji messages and small, complete increments. Use for every commit here, whether the user asks for one or you reach a finished increment yourself.
---

# Commit

## Is it ready?

One commit is one finished increment. If someone installed the app from it, everything visible would work.

- It does one thing. If the message needs "and", split it.
- It includes its document changes and its `package.lock` changes.
- `mise run check` passes. Skip it only if no Blood, C, Java or script file changed.
- If the app could look or behave differently, you have looked at it.

If a feature is too big, slice it so that each part is useful alone: a timer that runs first, then one you can pause. Don't slice by layer, which leaves code nothing uses.

## Message

```
<emoji> [(scope):] <message>

[why, if the message doesn't say it]
```

- Use the emoji itself, not the `:shortcode:`.
- Imperative, capitalised, no final full stop, about 50 characters and 72 at most.
- Scope is optional: `timer`, `popover`, `settings`, `desktop`, `dev` or `site`.
- Choose by intention, not by file type. A bug fixed in a stylesheet is 🐛.

```
✨ (popover): Add a button to skip a break
🐛 (timer): End an interval on time after sleep
💄 (popover): Give the time room to breathe
```

| | Use for | | Use for |
|---|---|---|---|
| 🎉 | Begin a project | ⚡️ | Improve performance |
| ✨ | New feature | 🔥 | Remove code or files |
| 🐛 | Bug fix | ⚰️ | Remove dead code |
| 🚑️ | Critical hotfix | 🚚 | Move or rename |
| 🩹 | Small non-critical fix | ➕ ➖ | Add or remove a dependency |
| 💄 | UI and styling | ⬆️ ⬇️ | Upgrade or downgrade dependencies |
| 🚸 | Usability | 📌 | Pin a dependency |
| ♿️ | Accessibility | 🔧 | Configuration files |
| 💫 | Animation | 🔨 | Development scripts |
| 👔 | Business logic | 📦️ | Packaging |
| 🗃️ | Database changes | 🍱 | Icons and assets |
| 🦺 | Validation | 📝 | Documentation |
| 🥅 | Error handling | 💬 | User-facing text |
| ✅ | Tests | 🙈 | `.gitignore` |
| ♻️ | Refactor, same behaviour | 🔖 | Release or version tag |
| 🏗️ | Architecture | 💥 | Breaking change |
| 🎨 | Code structure or format | 🔒️ | Security or privacy |
| 🚨 | Compiler or linter warnings | ⏪️ | Revert |

The full list is at https://gitmoji.dev. Don't use 🚧 (work in progress) or 🧪 (failing test): `main` always works.

## Commit

```sh
git status --short
git add <the files of this increment>    # never `git add -A`
git diff --cached
git commit -m "✨ (popover): Add a button to skip a break"
git push
```

- Work directly on `main`. Push after every commit, if there is a remote.
- Commits are signed. If signing fails, tell the user. Don't turn it off.
- If a push is rejected, `git pull --rebase`, rerun the check and push. Never force-push.
- Never use `gh`: it is signed in to the user's work account.
