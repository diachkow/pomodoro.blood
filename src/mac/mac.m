// The icon in the menu bar, how its panel looks and where it goes, the settings window, and light or dark.
#import <AppKit/AppKit.h>
#import <Carbon/Carbon.h>
#import <QuartzCore/QuartzCore.h>
#import <ServiceManagement/ServiceManagement.h>
#include <fcntl.h>
#include <objc/runtime.h>
#include <unistd.h>
#include "mac.h"

static int g_pipe[2] = {-1, -1};
static NSMutableArray<NSNumber *> *g_events;
static NSStatusItem *g_icon;

void pomodoro_mac_wake(void) { (void)!write(g_pipe[1], "w", 1); }

void pomodoro_mac_tell(uint32_t what) {
    [g_events addObject:@(what)];
    pomodoro_mac_wake();
}

// The oldest event that nobody has taken yet. False if there is none, and then the pipe is empty too.
bool pomodoro_mac_next(uint32_t *what) {
    if (g_events.count > 0) {
        *what = g_events[0].unsignedIntValue;
        [g_events removeObjectAtIndex:0];
        return true;
    }
    char bytes[64];
    while (read(g_pipe[0], bytes, sizeof bytes) > 0) {}
    return false;
}

static NSRunningApplication *g_before; // the last one in front that isn't ours

@interface PomodoroWatcher : NSObject
@end
@implementation PomodoroWatcher
- (void)changed:(NSNotification *)note {
    (void)note;
    pomodoro_mac_wake();
}
- (void)observeValueForKeyPath:(NSString *)path ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    (void)path; (void)object; (void)change; (void)context;
    pomodoro_mac_wake();
}
// Another app is in front.
- (void)switched:(NSNotification *)note {
    NSRunningApplication *app = note.userInfo[NSWorkspaceApplicationKey];
    if (app.processIdentifier != getpid()) g_before = app;
}
- (void)pressed:(id)sender {
    (void)sender;
    pomodoro_mac_tell(POMODORO_ICON);
}
// Opened again while it runs, from Spotlight or Finder.
- (void)reopen:(NSAppleEventDescriptor *)event reply:(NSAppleEventDescriptor *)reply {
    (void)event; (void)reply;
    pomodoro_mac_tell(POMODORO_REOPEN);
}
@end

static PomodoroWatcher *g_watcher;

// pkg/ui asks for a place in the Dock when it opens its first window. Answering here keeps the icon from flashing up there.
static BOOL (*g_set_policy)(id, SEL, NSInteger);
static BOOL stay_out_of_dock(id self, SEL cmd, NSInteger policy) {
    (void)policy;
    return g_set_policy(self, cmd, NSApplicationActivationPolicyAccessory);
}

// Call once, before the first window opens. Gives a descriptor that becomes readable when something happened, or -1.
int32_t pomodoro_mac_start(void) {
    if (g_pipe[0] >= 0) return g_pipe[0];
    if (pipe(g_pipe) != 0) return -1;
    for (int i = 0; i < 2; i++) {
        fcntl(g_pipe[i], F_SETFL, O_NONBLOCK);
        fcntl(g_pipe[i], F_SETFD, FD_CLOEXEC);
    }
    Method set_policy = class_getInstanceMethod(NSApplication.class, @selector(setActivationPolicy:));
    g_set_policy = (BOOL (*)(id, SEL, NSInteger))method_getImplementation(set_policy);
    method_setImplementation(set_policy, (IMP)stay_out_of_dock);
    [NSApplication sharedApplication];
    g_events = [NSMutableArray array];
    g_watcher = [PomodoroWatcher new];
    [NSApp addObserver:g_watcher forKeyPath:@"effectiveAppearance" options:0 context:NULL];
    [NSWorkspace.sharedWorkspace.notificationCenter addObserver:g_watcher selector:@selector(changed:)
        name:NSWorkspaceAccessibilityDisplayOptionsDidChangeNotification object:nil];
    // An interval may have ended while the Mac slept.
    [NSWorkspace.sharedWorkspace.notificationCenter addObserver:g_watcher selector:@selector(changed:)
        name:NSWorkspaceDidWakeNotification object:nil];
    g_before = NSWorkspace.sharedWorkspace.frontmostApplication;
    [NSWorkspace.sharedWorkspace.notificationCenter addObserver:g_watcher selector:@selector(switched:)
        name:NSWorkspaceDidActivateApplicationNotification object:nil];
    // A click anywhere else closes the panel. macOS lets every app see the mouse, though not the keyboard.
    [NSEvent addGlobalMonitorForEventsMatchingMask:NSEventMaskLeftMouseDown | NSEventMaskRightMouseDown handler:^(NSEvent *event) {
        (void)event;
        pomodoro_mac_tell(POMODORO_AWAY);
    }];
    return g_pipe[0];
}

// Call once the app runs: AppKit and pkg/ui put their own handlers in place while it starts.
void pomodoro_mac_show_icon(void) {
    [NSAppleEventManager.sharedAppleEventManager setEventHandler:g_watcher andSelector:@selector(reopen:reply:)
        forEventClass:kCoreEventClass andEventID:kAEReopenApplication];
    g_icon = [NSStatusBar.systemStatusBar statusItemWithLength:NSVariableStatusItemLength];
    g_icon.button.font = [NSFont monospacedDigitSystemFontOfSize:13 weight:NSFontWeightMedium];
    g_icon.button.imagePosition = NSImageLeading;
    g_icon.button.target = g_watcher;
    g_icon.button.action = @selector(pressed:);
}

// The left part of a moon of radius `r`, up to `wide` right of its middle, or left of it below 0. On a square of 20.
static NSBezierPath *moon_part(CGFloat r, CGFloat wide) {
    // Half a circle, and then back along the shadow, which is half an ellipse. Cubic curves make both.
    CGFloat k = 0.5523 * r;
    NSBezierPath *part = [NSBezierPath bezierPath];
    [part moveToPoint:NSMakePoint(10, 10 + r)];
    [part appendBezierPathWithArcWithCenter:NSMakePoint(10, 10) radius:r startAngle:90 endAngle:270];
    [part curveToPoint:NSMakePoint(10 + wide, 10) controlPoint1:NSMakePoint(10 + 0.5523 * wide, 10 - r) controlPoint2:NSMakePoint(10 + wide, 10 - k)];
    [part curveToPoint:NSMakePoint(10, 10 + r) controlPoint1:NSMakePoint(10 + wide, 10 + k) controlPoint2:NSMakePoint(10 + 0.5523 * wide, 10 + r)];
    return part;
}

// A surface with craters: its colour, the shadow in a crater, and the rim that catches the light.
typedef struct { uint32_t ground, shadow, light; } Surface;

static NSColor *color(uint32_t hex) {
    return [NSColor colorWithSRGBRed:(hex >> 16 & 255) / 255.0 green:(hex >> 8 & 255) / 255.0 blue:(hex & 255) / 255.0 alpha:1];
}

static NSBezierPath *circle(CGFloat x, CGFloat y, CGFloat r) { return [NSBezierPath bezierPathWithOvalInRect:NSMakeRect(x - r, y - r, 2 * r, 2 * r)]; }

// Fills `shape`. The craters stay where they are, whatever part of the moon it is. Fewer and larger ones than in the panel, or
// they would be dirt at this size.
static void draw_surface(NSBezierPath *shape, Surface look) {
    static const CGFloat craters[][3] = {{6.6, 13.2, 2.3}, {13.2, 7.1, 2.7}, {13.6, 13.6, 1.4}, {6.9, 6.6, 1.5}, {10.3, 10.4, 1.0}};
    [NSGraphicsContext saveGraphicsState];
    [shape addClip];
    [color(look.ground) set];
    [shape fill];
    for (size_t i = 0; i < sizeof craters / sizeof craters[0]; i++) {
        CGFloat x = craters[i][0], y = craters[i][1], r = craters[i][2];
        // Light comes from the upper left, so the far rim shows below on the right.
        [color(look.light) set];
        [circle(x + 0.45, y - 0.45, r) fill];
        [color(look.shadow) set];
        [circle(x, y, r) fill];
    }
    [NSGraphicsContext restoreGraphicsState];
}

// What is left of the interval looks like `now`, and what has already come in from the right of the one after it like `next`.
static void draw_moon(CGFloat left, Surface now, Surface next) {
    const CGFloat r = 8.9, gap = 1.7;
    // Neither part is ever thinner than what can be seen, except at the very ends.
    CGFloat wide = left > 0.985 ? r : left < 0.015 ? -r - gap : fmax(-r + 1, fmin(r - gap - 1, (2 * left - 1) * r));
    if (wide >= r) { draw_surface(circle(10, 10, r), now); return; }
    if (wide > -r) draw_surface(moon_part(r, wide), now);
    // Everything else, except for a dark line between the two, as on the small moons in the panel.
    NSBezierPath *rest = circle(10, 10, r);
    if (wide > -r) [rest appendBezierPath:moon_part(r, wide + gap)];
    rest.windingRule = NSWindingRuleEvenOdd;
    draw_surface(rest, next);
}

// The icon, and `text` next to it. `phase` is 0 while nothing runs, 1 while you focus and 2 while you rest. `spoken` is for VoiceOver.
void pomodoro_mac_show_timer(float left, uint32_t phase, const uint8_t *text, size_t length, const uint8_t *spoken, size_t spoken_length) {
    NSImage *image = [NSImage imageWithSize:NSMakeSize(18, 18) flipped:NO drawingHandler:^BOOL(NSRect room) {
        NSAppearanceName best = [NSAppearance.currentDrawingAppearance
            bestMatchFromAppearancesWithNames:@[ NSAppearanceNameAqua, NSAppearanceNameDarkAqua ]];
        BOOL dark = [best isEqual:NSAppearanceNameDarkAqua];
        Surface red = dark ? (Surface){0xee3049, 0x8a1226, 0xffb9ae} : (Surface){0xcf1a35, 0x76091c, 0xf79a90};
        // White on a dark menu bar, black on a light one.
        Surface bone = dark ? (Surface){0xeeece7, 0x97928a, 0xffffff} : (Surface){0x24211d, 0x6d675f, 0x000000};
        NSAffineTransform *fit = [NSAffineTransform transform];
        [fit scaleBy:room.size.width / 20];
        [fit concat];
        draw_moon(phase == 0 ? 1 : left, phase == 2 ? bone : red, phase == 2 ? red : bone);
        return YES;
    }];
    g_icon.button.image = image;
    NSString *time = [[NSString alloc] initWithBytes:text length:length encoding:NSUTF8StringEncoding];
    g_icon.button.title = time.length > 0 ? [@" " stringByAppendingString:time] : @"";
    g_icon.button.accessibilityLabel = [[NSString alloc] initWithBytes:spoken length:spoken_length encoding:NSUTF8StringEncoding];
}

// macOS slows down an app without a window, which would make the time in the menu bar stutter and the end come late. The Mac
// may still go to sleep.
void pomodoro_mac_stay_awake(bool on) {
    static id activity;
    if (on == (activity != nil)) return;
    if (on) {
        activity = [NSProcessInfo.processInfo beginActivityWithOptions:NSActivityUserInitiatedAllowingIdleSystemSleep reason:@"The timer runs"];
    } else {
        [NSProcessInfo.processInfo endActivity:activity];
        activity = nil;
    }
}

static OSStatus shortcut_pressed(EventHandlerCallRef next, EventRef event, void *context) {
    (void)next; (void)event; (void)context;
    pomodoro_mac_tell(POMODORO_SHORTCUT);
    return noErr;
}

// What is held: bit 0 is ⌃, 1 ⌥, 2 ⇧ and 3 ⌘.
static uint32_t held_in(NSEventModifierFlags flags) {
    return (flags & NSEventModifierFlagControl ? 1u : 0u) | (flags & NSEventModifierFlagOption ? 2u : 0u)
        | (flags & NSEventModifierFlagShift ? 4u : 0u) | (flags & NSEventModifierFlagCommand ? 8u : 0u);
}

static EventHotKeyRef g_hot_key;

// From now on no shortcut works in every app.
void pomodoro_mac_stop_listening(void) {
    if (g_hot_key) UnregisterEventHotKey(g_hot_key);
    g_hot_key = NULL;
}

// The key at the place `code`, with what is `held`, in every app and in place of the one before. False if another app has it.
bool pomodoro_mac_listen(uint32_t code, uint32_t held) {
    static bool is_ready;
    EventTypeSpec pressed = {kEventClassKeyboard, kEventHotKeyPressed};
    if (!is_ready) is_ready = InstallApplicationEventHandler(shortcut_pressed, 1, &pressed, NULL, NULL) == noErr;
    pomodoro_mac_stop_listening();
    UInt32 with = (held & 1 ? controlKey : 0u) | (held & 2 ? optionKey : 0u) | (held & 4 ? shiftKey : 0u) | (held & 8 ? cmdKey : 0u);
    return is_ready && RegisterEventHotKey(code, with, (EventHotKeyID){'pomo', 1}, GetApplicationEventTarget(), 0, &g_hot_key) == noErr;
}

// pkg/ui takes the keys out of the queue itself and gives some to the menu, so this is the only place before it.
static bool g_records;
static NSEvent *(*g_next_event)(id, SEL, NSEventMask, NSDate *, NSRunLoopMode, BOOL);
static NSEvent *next_event(id self, SEL cmd, NSEventMask mask, NSDate *until, NSRunLoopMode mode, BOOL dequeue) {
    NSEvent *event = g_next_event(self, cmd, mask, until, mode, dequeue);
    if (!g_records || !dequeue) return event;
    if (event.type == NSEventTypeKeyDown) {
        if (!event.isARepeat) pomodoro_mac_tell(POMODORO_PRESSED | (uint32_t)event.keyCode << 8 | held_in(event.modifierFlags) << 24);
        return nil;
    }
    if (event.type == NSEventTypeFlagsChanged) pomodoro_mac_tell(POMODORO_HELD | held_in(event.modifierFlags) << 24);
    return event;
}

// While it is on, the keys you press in our windows do nothing. They come as events instead.
void pomodoro_mac_record(bool on) {
    if (!g_next_event) {
        Method next = class_getInstanceMethod(NSApplication.class, @selector(nextEventMatchingMask:untilDate:inMode:dequeue:));
        g_next_event = (NSEvent *(*)(id, SEL, NSEventMask, NSDate *, NSRunLoopMode, BOOL))method_getImplementation(next);
        method_setImplementation(next, (IMP)next_event);
    }
    g_records = on;
}

// What is printed on the key at the place `code`, such as `P`, `F5` or `↩`. Gives its length, or 0 if nobody knows.
size_t pomodoro_mac_key_name(uint32_t code, uint8_t *out, size_t room) {
    static NSDictionary<NSNumber *, NSString *> *named;
    if (!named) named = @{
        @36 : @"↩", @48 : @"⇥", @49 : @"space", @51 : @"⌫", @53 : @"esc", @76 : @"⌤", @115 : @"↖", @116 : @"⇞", @117 : @"⌦",
        @119 : @"↘", @121 : @"⇟", @123 : @"←", @124 : @"→", @125 : @"↓", @126 : @"↑",
        @122 : @"F1", @120 : @"F2", @99 : @"F3", @118 : @"F4", @96 : @"F5", @97 : @"F6", @98 : @"F7", @100 : @"F8", @101 : @"F9",
        @109 : @"F10", @103 : @"F11", @111 : @"F12", @105 : @"F13", @107 : @"F14", @113 : @"F15", @106 : @"F16", @64 : @"F17",
        @79 : @"F18", @80 : @"F19", @90 : @"F20"
    };
    NSString *name = named[@(code)];
    // The layout for Latin letters, as in every menu of the Mac, even while you type in another script.
    TISInputSourceRef source = name ? NULL : TISCopyCurrentASCIICapableKeyboardLayoutInputSource();
    NSData *layout = source ? (__bridge NSData *)TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) : nil;
    if (layout) {
        UInt32 dead = 0;
        UniChar typed[4];
        UniCharCount count = 0;
        if (UCKeyTranslate(layout.bytes, (UInt16)code, kUCKeyActionDisplay, 0, LMGetKbdType(), kUCKeyTranslateNoDeadKeysMask, &dead, 4, &count, typed) == noErr)
            name = [NSString stringWithCharacters:typed length:count].uppercaseString;
    }
    if (source) CFRelease(source);
    const char *text = name.UTF8String;
    size_t length = text ? strlen(text) : 0;
    if (length > room) return 0;
    if (length > 0) memcpy(out, text, length);
    return length;
}

// Brings the window called `title` to the front, with the keyboard. Its size is fixed, and without a place in the Dock there is
// nowhere to put it away.
void pomodoro_mac_to_front(const uint8_t *title, size_t length) {
    NSString *wanted = [[NSString alloc] initWithBytes:title length:length encoding:NSUTF8StringEncoding];
    for (NSWindow *window in NSApp.windows) {
        if (![window.title isEqual:wanted]) continue;
        window.styleMask &= ~(NSWindowStyleMaskResizable | NSWindowStyleMaskMiniaturizable);
        window.collectionBehavior = NSWindowCollectionBehaviorFullScreenNone | NSWindowCollectionBehaviorMoveToActiveSpace;
        [NSApp activateIgnoringOtherApps:YES];
        [window makeKeyAndOrderFront:nil];
    }
}

// Gives the keyboard back to the app you came from. macOS does that by itself only for apps in the Dock.
void pomodoro_mac_go_back(void) {
    if (!NSApp.isActive || !g_before || g_before.isTerminated) return;
    [NSApp yieldActivationToApplication:g_before];
    [g_before activateWithOptions:0];
}

// Opens it in the app it belongs to: the browser, the mail or the settings of the Mac.
void pomodoro_mac_visit(const uint8_t *link, size_t length) {
    NSURL *url = [NSURL URLWithString:[[NSString alloc] initWithBytes:link length:length encoding:NSUTF8StringEncoding]];
    if (url) [NSWorkspace.sharedWorkspace openURL:url];
}

// The version, as in `0.2.0`. Gives its length, or 0 for a build that isn't in a bundle.
size_t pomodoro_mac_version(uint8_t *out, size_t room) {
    const char *version = [[NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"] UTF8String];
    size_t length = version ? strlen(version) : 0;
    if (length > room) return 0;
    if (length > 0) memcpy(out, version, length);
    return length;
}

// The folder of what comes with the app. Gives its length, or 0 if it doesn't fit.
size_t pomodoro_mac_resources(uint8_t *out, size_t room) {
    const char *path = NSBundle.mainBundle.resourcePath.fileSystemRepresentation;
    size_t length = path ? strlen(path) : 0;
    if (length > room) return 0;
    memcpy(out, path, length);
    return length;
}

// Bit 0 is dark, 1 Reduce Motion.
uint32_t pomodoro_mac_looks(void) {
    NSAppearanceName best = [NSApp.effectiveAppearance
        bestMatchFromAppearancesWithNames:@[ NSAppearanceNameAqua, NSAppearanceNameDarkAqua ]];
    return ([best isEqual:NSAppearanceNameDarkAqua] ? 1u : 0u)
        | (NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceMotion ? 2u : 0u);
}

// Where a panel `width` wide goes under the icon: its left edge, and its top edge counted from the bottom of the screen.
void pomodoro_mac_place_under_icon(float width, float *x, float *top) {
    NSWindow *bar = g_icon.button.window;
    NSScreen *screen = bar.screen ?: NSScreen.screens.firstObject;
    NSRect room = screen.visibleFrame;
    NSRect icon = bar ? bar.frame : NSMakeRect(NSMaxX(room) - 200, NSMaxY(room), 24, 24);
    CGFloat left = NSMidX(icon) - width / 2;
    *x = (float)round(fmax(NSMinX(room) + 8, fmin(left, NSMaxX(room) - width - 8)));
    // The tip of the arrow is right under the menu bar.
    *top = (float)round(NSMinY(icon) - 1);
}

// The outline of a panel of this size: round corners, and at the top an arrow `high` with its tip at `tip`, from the left.
static CGPathRef panel_shape(CGSize size, CGFloat high, CGFloat tip) CF_RETURNS_RETAINED {
    const CGFloat r = 10, half = 1.15 * high, top = size.height - high;
    CGMutablePathRef path = CGPathCreateMutable();
    CGPathMoveToPoint(path, NULL, r, 0);
    CGPathAddArcToPoint(path, NULL, size.width, 0, size.width, r, r);
    CGPathAddArcToPoint(path, NULL, size.width, top, size.width - r, top, r);
    CGPathAddLineToPoint(path, NULL, tip + half, top);
    CGPathAddArcToPoint(path, NULL, tip, size.height, tip - half, top, 1.5);
    CGPathAddLineToPoint(path, NULL, tip - half, top);
    CGPathAddArcToPoint(path, NULL, 0, top, 0, top - r, r);
    CGPathAddArcToPoint(path, NULL, 0, 0, r, 0, r);
    CGPathCloseSubpath(path);
    return path;
}

static __weak NSWindow *g_panel;
static CAShapeLayer *g_edge;
static CGFloat g_arrow;
static uint32_t g_edge_color;

// Cuts the panel to its shape, if that changed.
static void shape_panel(void) {
    static CGSize size;
    static CGFloat tip;
    static uint32_t drawn;
    if (!g_panel) return;
    CGSize now = g_panel.contentView.bounds.size;
    // The icon moves when the time appears next to it, and at the edge of the screen the panel isn't centred under it.
    NSWindow *bar = g_icon.button.window;
    CGFloat at = bar ? NSMidX(bar.frame) - NSMinX(g_panel.frame) : now.width / 2;
    at = round(fmax(26, fmin(at, now.width - 26)));
    if (CGSizeEqualToSize(now, size) && at == tip && g_edge_color == drawn) return;
    size = now; tip = at; drawn = g_edge_color;
    CGPathRef path = panel_shape(size, g_arrow, tip);
    [CATransaction begin];
    CATransaction.disableActions = YES;
    ((CAShapeLayer *)g_panel.contentView.layer.mask).path = path;
    g_edge.path = path;
    g_edge.strokeColor = color(g_edge_color).CGColor;
    [CATransaction commit];
    CGPathRelease(path);
    [g_panel invalidateShadow];
}

// Turns the window called `title` into a panel with an arrow `high` that points at the icon, with a line of the colour `edge`
// around it. pkg/ui makes its panels rectangles. Call it as often as you like.
void pomodoro_mac_dress(const uint8_t *title, size_t length, float high, uint32_t edge) {
    g_arrow = high;
    g_edge_color = edge;
    if (!g_panel) {
        NSString *wanted = [[NSString alloc] initWithBytes:title length:length encoding:NSUTF8StringEncoding];
        for (NSWindow *window in NSApp.windows) if ([window.title isEqual:wanted]) g_panel = window;
        if (!g_panel) return;
        g_panel.animationBehavior = NSWindowAnimationBehaviorUtilityWindow;
        g_panel.contentView.layer.mask = [CAShapeLayer layer];
        g_edge = [CAShapeLayer layer];
        g_edge.fillColor = NULL;
        g_edge.lineWidth = 2; // the outer half is cut off
        g_edge.zPosition = 1000;
        [g_panel.contentView.layer addSublayer:g_edge];
        // At once, or it would keep the shape of its old size until something else happens.
        [NSNotificationCenter.defaultCenter addObserverForName:NSWindowDidResizeNotification object:g_panel queue:nil
            usingBlock:^(NSNotification *note) { (void)note; shape_panel(); }];
    }
    shape_panel();
}

bool pomodoro_mac_opens_at_login(void) { return SMAppService.mainAppService.status == SMAppServiceStatusEnabled; }

// False if macOS refused.
bool pomodoro_mac_open_at_login(bool on) {
    SMAppService *app = SMAppService.mainAppService;
    return on ? [app registerAndReturnError:nil] : [app unregisterAndReturnError:nil];
}
