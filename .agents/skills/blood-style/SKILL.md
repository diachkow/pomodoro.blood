---
name: blood-style
description: Rules and coding standards for the Blood in the pomodoro workspace, covering types, errors, effects, ownership, modules, C and Objective-C code, formatting and end-to-end tests, plus the compiler traps already hit. Use whenever writing, changing or reviewing any .blood, package.blood, .c or .m file in this repo, including small fixes.
---

# Blood in pomodoro

Blood is new and changes quickly, so trust the compiler, the `blood` skill and `blood guide`, not your memory. Read that skill before your first change, and `blood guide ffi` before touching C. What it says isn't repeated here: this file has only our own rules, and traps it doesn't mention. `blood map --sig 'std.*word*'` finds what already exists. Our rules win where they differ, above all on [tests](#tests).

Let the language carry the design: a signature with `needs` and `fails` instead of an object holding its dependencies, an enum instead of flags, a `linear` type instead of a comment that says "close this".

## Structure

This is one small app. Write the least structure that works today, and add more once something real needs it, not in case it might.

- **A new file goes into `src/`,** or into `src/interface` or `src/desktop` if it belongs there. A new folder is for several files about one thing.
- **Don't add a package** unless something must stay out of the installed app, or needs a dependency or rights that the app must not have. "It is a layer of its own", "it has C code" and "it could be reused" are no reasons.
- **Don't split into libraries and apps,** with a `pkg/` and an `apps/`. This project had that, nine packages for one app, and it was taken out. `../chill` has it because its programs share code.
- **Don't add a `service` with a single implementation** that nothing replaces. A plain function with `needs { std.sys.Fs }` does the same. `Storage` is the one exception: it remembers its folder, which is another one in the development build.
- **The same goes for smaller things:** no enum with one variant, no function that only passes a call on, no type that only wraps another without a rule of its own, no parameter that always gets the same value.
- When you meet one of these, take it out, in a commit of its own.

## Types

- **Make wrong states impossible to write.** A type of its own instead of a bare `u64` or `str`, an enum instead of two bools. No sentinels such as `""` or `-1`: use `Option`.
- **Parse at the edge, then trust the type.** Text becomes a time once. A range belongs in the type, whose `check` gives an `Option`:

```blood
/// A time of day, in minutes since midnight.
pub type Minute = u16 where self < 1440

priv fn minute(count: u16) -> Option<Minute> { Minute.check(count) }
```

- Name every variant in a `match`, without `_ =>` on our own enums, so a new variant shows every place to update.
- `@derive(Copy)` on small values. Derive `Eq` where something compares, and `Show` only on what may be printed. `"$x"` needs `Show`, so a type without it, such as one for a secret, can't slip into a message.
- `priv` on a field stops others from building the value, not from reading it.

## Errors

- `pomodoro.Problem` is enough for almost everything. Its `reason` is for a person to read: lowercase, no final full stop.
- Add another error type only when a caller does something different about it, not just to say something different.
- **An error is a struct.** If a caller tells several kinds apart, they are an enum in its field `kind`, as in `std.sys.IoError`. The reason is `catch`: among several error types it can take a struct apart, but has to list an enum's variants one by one.

```blood
@derive(Copy, Eq)
pub struct ParseError { pub kind: ParseError.Kind }

@derive(Copy, Eq)
pub enum ParseError.Kind { Empty, TooLong }

@derive(Eq)
pub struct StorageError { pub reason: str }

priv fn record(input: str) -> u64 fails { ParseError, StorageError } {
    if input.is_empty() { fail ParseError { kind: .Empty } }
    if input == "?" { fail StorageError { reason: "disk full" } }
    input.len()
}

priv fn explain(input: str) -> str {
    try { "${record(input)?}" } catch {
        ParseError { kind } => if kind is .Empty { "write something first" } else { "too long" }
        StorageError { reason } => "could not save: $reason"
    }
}
```

- A plain enum is fine for an error that never shares a `fails` with another. A single error can be bound whole: `f() catch { problem => .. }`.
- Pass on what you don't handle with `_ => ?`. Never swallow a failure with `_ => value` or `??` unless a comment says why it can't matter.
- Don't let a trap stand in for an error: `v[i]`, `Minute(x)` and plain arithmetic are for what can't go wrong. Input, files, the network and the database can. `+`, `-` and `*` stop the program when they overflow: where input could do that, use `checked_add` and its siblings, which fail with `std.Overflow`.

## Effects

- A function that touches the outside world `needs` a service, and says exactly which. `needs { std.sys.Fs }`, never `std.sys.Host`.
- **Only an entry point says which implementation is used:** `main`, or a helper of it. A test's `provide { std.sys.Host }` is for running programs.
- A layer is named after its service: `AtLogin.Live`.
- Add a service only for what the development build has to replace, such as a sound or a notification. Name its functions after what the app wants: `save the settings`, not `write a file`.
- State belongs in the layer that needs it. A layer around another of the same service adds to it, without the caller knowing.

## Files and names

- A file per topic (`timer.blood`, `settings.blood`). Its namespace is that of its folder: `pomodoro`, `pomodoro.interface` or `pomodoro.desktop`. Not per kind of code: no `types`, `utils`, `helpers`.
- Name the namespace once: `pomodoro.settings.Error`, not `SettingsError`. A type that belongs to one other is `Owner.Companion`, as in `ParseError.Kind`.
- Prefixes are as in `blood guide naming`.
- `pub` for what another folder or package uses, `priv` for everything else. Never leave an item bare: that is public today and private in a later version.
- `///` on what the name and types don't say: errors, invariants, units. Comments explain why.

## Formatting

There is no formatter, so keep to this by hand, and run `mise run check`:

- 4 spaces, lines up to about 140 characters, one blank line between definitions, one statement per line, no `;` except in a service's operations.
- A body that is one expression may stay on the line of its signature if it fits.
- If a signature doesn't fit, `needs` and `fails` each get a line of their own, indented once.
- Short lists and enums on one line with commas. Longer ones have an item per line without commas. A trailing `,` never.
- Names in `needs` and `fails`: ours first, then `std`, each in alphabetical order.
- Leave out what the compiler knows: types of locals, `return` at the end, number suffixes.
- Text over several lines goes in `"""`, whose content starts on the next line. The closing `"""` sets the indentation that is removed.

## C and Objective-C

- The Blood file next to the C file declares the `extern service`, and nothing else calls it. Its functions are `priv`.
- Use a C file only when Blood can't call the API directly. It does one thing, returns a status, copies into a buffer the caller owns, and frees what it allocates. Build it with `-Wall -Wextra -Werror`.
- `[u8]` becomes a pointer and a `size_t`, `mut n: u64` a `uint64_t *`. A `str` lends itself as `[u8]`, so pass it as it is. Reading text back as a `CStr` stops at the first NUL.
- **A C string that can be NULL is `Option<std.ffi.CStr>`,** as a parameter and as a result. A NULL in a plain `CStr` kills the program when it is read.

## Dependencies

- First the standard library, then what macOS has, then one of Blood's own packages with `source: .Blood`, which takes the tag of our version. Nothing else without asking.
- An external package gets `caps: []`, or only what it can't do without.
- Commit `package.lock`.

## Tests

As few as possible, only against severe harm, and only under `tests/`: read "Testing" in AGENTS.md before adding one. No `test` block next to the code, whatever `blood guide testing` says.

- Prefer `ensures`, or one `verify.property`, to several examples of the same rule.
- Every test that runs a program gets a new folder and closes it with `defer`. `../kasa-blood/tests/apps` shows how to run a program in one.
- Name the test after the behaviour: `test "a finished task leaves the list and can be brought back"`.
- Check what a user could see: output, exit code, the next command's answer. Don't open the database to check a result. Preparing a broken or newer file is fine.
- Never wait with a sleep, nor for a timer to end: give the program a clock.
- Don't add hidden commands for tests.
- `assert` shows what it compared, so one fact per `assert`.

## Traps

Those marked ✓ were seen on Blood 0.0.26. The others come from the user's earlier apps, on 0.0.20 to 0.0.22, and may be gone: when you hit one, or see that it is gone, update the table.

| You see | Because | Do |
|---|---|---|
| ✓ `use_after_move` after `[entry.key]` | a list literal takes its items | `[entry.key.clone()]` |
| ✓ `fork body may raise at most one error type` | a task has one error type | wrap them in one |
| ✓ `expected std.text.Char` for `' '` in a call | it is a type with a rule | `std.text.Char(' ')` |
| ✓ `unsupported construct: field_default` | a tuple can't be a default | use a small struct |
| `view_escapes` when a function gives a `view` out of an `Option` in its argument | `if x is .Some(v)` binds a copy | `let v: view T = if x is .Some(v) { v } else { return .. }` |
| ✓ `no impl of std.Eq` on `Option<Minute>` | a type with a rule gets no `Eq` of its own | write the `impl std.Eq` |
| `its state is not Shareable` | an open database in the layer of a `shareable service` | open it in every call, as `pkg/sqlite` in `../chill` |
| ✓ `trim()` leaves a no-break space | it knows only ASCII | replace `\u{a0}` and `\u{202f}` first |
| `use_after_free` when reading a buffer C filled | a `CStr` can't point into an arena | `std.text.from_utf8_lossy(out[0..len])` |
| a key bound in a window does nothing | pkg/ui drops keys beyond twice the window's `capacity` | raise `capacity` |
| the last line of text in a window is cut off below | pkg/ui counts wrapped lines too low | give it the height yourself, as `message` in `../kasa-blood/apps/desktop/controls.blood` |
| a built program is killed at once | `strip` broke its signature | don't strip |
| ✓ `no method` for a method that is there | a `priv fn T.f` is only for its own file | a private function: `priv fn f(t: T)` |
| ✓ a time measured with `std.sys.Clock.now()` is too short | it stands still while the Mac sleeps | `std.sys.Clock.wall()` |
| ✓ `v.key` never gets the space bar | it is `.Space`, not a `Char` | `v.key(.Space, ..)` |
| ✓ a button that was held never gets its `.Up` | it was disabled or removed meanwhile | end the hold yourself when that happens |
| ✓ `hover_opacity` on a picture in a button does nothing | only the button itself is hovered | ask `v.is_hovered(v.scope_id())` and show another picture |
| ✓ `v.key` does nothing while a menu is open | an `overlay` hides the keys of the window | call `v.key` again inside it |
| ✓ the `name()` of a derived `std.Name` is in lowercase | it is made that way | derive `std.Show`, whose text is `Sound.Glass` |
| ✓ a picture in a window looks blurred | it stands between two pixels | a size and a place in half points |
| ✓ `std.sys.Host is the whole machine, and only a program root grants it` | another package lists this app in its `deps` | keep the app in the `package.blood` at the root, with its `entry` |
