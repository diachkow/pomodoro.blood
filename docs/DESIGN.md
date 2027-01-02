# pomodoro: design

This is how the app looks and responds, in the words of [GLOSSARY.md](GLOSSARY.md). The look is called Blood moon: black and red, printed in dots.

## Idea

**The moon is the timer.** In the popover it is always full and stays as it is: red to focus, white in a break. How far you are is what the moon in the menu bar shows, so you know without opening anything. A big moon that wanes would leave the popover nearly empty at the start of a break.
- **The icon in the menu bar is the same moon, and wanes.** It is full when you start to focus, and while nothing runs. At the end only its outline is left: time for a break. Then it grows again from the right. So the left part is always what is left of now, and the right one what comes next: filled is focus, and empty is a break. It has one colour, that of the icons next to it, so it looks at home there.
- **You can have it in red.** Then a break isn't empty but white, or black on a light menu bar.

- **Red is focus, bone is a break, grey is what isn't selected or is gone.** Bone is white by night and black by day. There is no other colour.
- **A preset is a small moon.** A full one is an hour: first the focus in red, then the break in bone. So 50/10 and 40/20 look different, though they take equally long.
- **In the popover every preset is a line,** as the commands below, since under a small moon there is room for five letters only. The moon stands in front of the name, and how long it takes on the right, unless the name says it already.
- **The style is that of [blood-lang.org](https://blood-lang.org):** engraved pictures, rough stamps, a poster face for the time, small letters. The word blood, drops and splashes stay out.

## Look

The colours are in `src/interface/look.blood`, by role. Light and dark follow the system, without a setting.

- **Type:** Anton for the time, 74 in the popover. OpenMono Kinky for words, 13. Both come with the app, under the SIL Open Font License. The menu bar and the notifications use the system's typeface and ordinary capitals, like their neighbours.
- **The pictures** are computed in `engraving.blood`: a brightness for every cell of 1.5 points, turned into flat ink by a pattern of 8 × 8. They must stand exactly on the pixels of the screen, or they blur. The icon is made the same way, with cells of half a point, and has fewer and deeper craters, or it would only be grey.
- **The main button is a stamp,** white on red. There is one in the popover and none in the settings, where nothing has to be confirmed. The other commands are plain words.
- **Controls look like controls.** In the settings window, being usable comes before the style: switches as macOS has them, fields with a line around them, buttons of 28 points. One of two or three stands next to the others in a field, with red under the one you have. A longer choice is a list under its field, in two columns. Whatever you can use stands out from the ground by 3 to 1, and words by 4.5 to 1. Keys have no line of their own, so they don't look like something to press: the field around them does.
- **Whatever you can press answers to the pointer:** the hand, and a change of its own. A stamp gets darker, a word redder, and everything else gets a ground.
- **Commands are lines,** with their keys on the right, as in every menu of the Mac.
- **The time** has a rim in the colour of the ground, which cuts it out of the moon. Every digit has a column of its own, so nothing trembles.
- **The popover** is 280 points wide, and 398 high with three presets, 28 for each of them. While the timer runs it is 306, since there is less to choose from. Only settings stay below the buttons then, and not quit, which would end the interval. The arrow on top adds 9, and always points at the icon.
- **The settings window** is 600 × 400 on every page, and can't be resized or minimised: without a place in the Dock, it would be hard to find again. On the left is a column for the pages, a little lighter. About has the moon of the popover in the upper right, and its words opposite, in the lower left.
- **The app's icon** is the full moon with the leaves of a tomato. `tools/icon.swift` draws it, every size with cells of its own. It is the only tomato: the menu bar keeps its moon, which has to show the time.
- **The statistics** are there when you look for them, and nowhere else. Today is a number, the week has a bar for every day, and the month a small moon, fuller the more you focused. The day with the most fills its chart, but no less than an hour does, so the first five minutes don't look like a lot. An empty day is an outline, one to come a dot. The week begins as in the Mac's own settings. You can clear them at the bottom of the page. Nobody could enter them again, as they can a preset, so it asks first, and the answer stands in another place than the question.

## How it responds

- **Calm.** Nothing asks for attention, except the end of an interval. Nothing moves, apart from the seconds, the icon, and what you move yourself.
- **It lives in the menu bar.** An icon and a popover under it, and nothing in the Dock. The popover has only the timer. What you change now and then is in a window, which is there only while you need it.
- **Everything works from the keyboard,** with a ring around what it acts on, and with VoiceOver. Return and Space start and pause as long as the keyboard is on nothing else.
- Esc closes a menu, and then the popover. So does a click elsewhere, or another one on the icon.

## Left out on purpose

Ticking and winding up, which TomatoBar has. In the statistics, goals, days in a row, and anything that comes to you by itself: a day off is fine. More than one shortcut. How loud the sound is, which the Mac sets. Ringing again if you don't come back, and more minutes before a break.
