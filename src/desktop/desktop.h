#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

// What happened outside the popover. The numbers are those in `events` in desktop.blood. `PRESSED` and `MODIFIERS` come with more, in the bits above
// them: the modifiers, as in `modifiers_in`, from bit 24 on, and the place of the key from bit 8 on.
enum {
    POMODORO_ICON = 1, POMODORO_AWAY = 2, POMODORO_REOPEN = 3, POMODORO_SHORTCUT = 4, POMODORO_SKIP = 5, POMODORO_START = 6,
    POMODORO_OPEN = 7, POMODORO_PRESSED = 8, POMODORO_MODIFIERS = 9, POMODORO_CHOSE = 10, POMODORO_PUT_AWAY = 11
};

// Both only on the main thread. To wake it is enough when something else changed.
void pomodoro_desktop_tell(uint32_t what);
void pomodoro_desktop_wake(void);
