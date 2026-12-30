# pomodoro: design

What the app does is in [SPEC.md](SPEC.md). This is how it looks and responds. **The look is number 2, Blood moon, in [sketches/3-five-and-five.html](sketches/3-five-and-five.html),** a page you can click through in a browser. Where the app and the page differ, the page is right, unless this file says otherwise. Don't build from the other nine.

## Idea

**The moon is the timer.** In the panel it is always full and stays as it is: red to focus, white in a break. How far you are is what the moon in the menu bar shows, so you know without opening anything. The page still lets the big one wane, which left the panel nearly empty at the start of a break.
- **The icon in the menu bar is the same moon, with craters, and changes sides.** It is all red when you start to focus, and while nothing runs. White comes in from the right, and at the end it is all white: time for a break. Then red comes in the same way. So the left part is always what is left of now, and the right one what comes next. On a light menu bar, white is black.

- **Red is focus, bone is rest, grey is what isn't chosen or is gone.** Bone is white by night and black by day. There is no other colour.
- **A preset is a small moon.** A full one is an hour: first the focus in red, then the break in bone. So 50/10 and 40/20 look different, though they take equally long.
- **The style is that of [blood-lang.org](https://blood-lang.org):** engraved pictures, rough stamps, a poster face for the time, small letters. The word blood, drops and splashes stay out.

## Look

The colours are in `pkg/panel/look.blood`, by role. Light and dark follow the system, without a setting.

- **Type:** Anton for the time, 74 in the panel. OpenMono Kinky for words, 13. Both come with the app, under the SIL Open Font License. The menu bar and the notifications use the system's typeface and ordinary capitals, like their neighbours.
- **The pictures** are computed in `engraving.blood`: a brightness for every cell of 1.5 points, turned into flat ink by a pattern of 8 × 8. They must stand exactly on the pixels of the screen, or they blur.
- **The main button is a stamp,** white on red. There is one on every page, and the other commands are plain words.
- **Controls look like controls.** In the settings and on the page of a preset, being usable comes before the style: switches as macOS has them, fields with a line around them, buttons of 28 points. Whatever you can use stands out from the ground by 3 to 1, and words by 4.5 to 1. Keys that are only shown have no line, so they don't look like something to press.
- **Whatever you can press answers to the pointer:** the hand, and a change of its own. A stamp gets darker, a word redder, and everything else gets a ground.
- **Commands are lines,** with their keys on the right, as in every menu of the Mac. **Leaving a page is always "back",** at the lower left. Nothing that ends the app may stand there.
- **The time** has a rim in the colour of the ground, which cuts it out of the moon. Every digit has a column of its own, so nothing trembles.
- **The panel** is 280 points wide, and 358 high. While the timer runs it is 271, since there is less to choose from. The arrow on top adds 9, and always points at the icon.
- **The app's icon** is the full moon with the leaves of a tomato, number 5 in [sketches/4-icons.html](sketches/4-icons.html). `tools/icon.swift` draws it, every size with cells of its own. It is the only tomato: the menu bar keeps its moon, which has to show the time.

## How it responds

- **Calm.** Nothing asks for attention, except the end of an interval. Nothing moves, apart from the seconds, the icon, and what you move yourself.
- **It lives in the menu bar.** An icon and a panel under it. No window, and nothing in the Dock.
- **Everything works from the keyboard,** with a ring around what it acts on, and with VoiceOver. Return and Space start and pause as long as the keyboard is on nothing else.
- Esc closes a menu, then leaves the settings or the preset, and then closes the panel. So does a click elsewhere, or another one on the icon.
