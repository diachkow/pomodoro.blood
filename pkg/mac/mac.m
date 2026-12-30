// The icon in the menu bar, how its panel looks and where it goes, and light or dark.
#import <AppKit/AppKit.h>
#import <Carbon/Carbon.h>
#import <ServiceManagement/ServiceManagement.h>
#include <fcntl.h>
#include <objc/runtime.h>
#include <unistd.h>
#include "mac.h"

static int g_pipe[2] = {-1, -1};
static NSMutableArray<NSNumber *> *g_events;
static NSStatusItem *g_icon;

static void wake(void) { (void)!write(g_pipe[1], "w", 1); }

void pomodoro_mac_tell(uint32_t what) {
    [g_events addObject:@(what)];
    wake();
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

@interface PomodoroWatcher : NSObject
@end
@implementation PomodoroWatcher
- (void)changed:(NSNotification *)note {
    (void)note;
    wake();
}
- (void)observeValueForKeyPath:(NSString *)path ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    (void)path; (void)object; (void)change; (void)context;
    wake();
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

// A moon of which `lit` is left, from 0 to 1. Drawn on a square of 20.
static void draw_moon(CGFloat lit) {
    NSBezierPath *edge = [NSBezierPath bezierPathWithOvalInRect:NSMakeRect(2.4, 2.4, 15.2, 15.2)];
    edge.lineWidth = 1.3;
    [edge stroke];
    if (lit < 0.015) return;
    // The left half, and then back along the shadow, which is half an ellipse. Four cubic curves make an ellipse.
    CGFloat r = 7, k = 0.5523 * r, wide = (2 * lit - 1) * r;
    NSBezierPath *face = [NSBezierPath bezierPath];
    [face moveToPoint:NSMakePoint(10, 10 + r)];
    [face appendBezierPathWithArcWithCenter:NSMakePoint(10, 10) radius:r startAngle:90 endAngle:270];
    [face curveToPoint:NSMakePoint(10 + wide, 10) controlPoint1:NSMakePoint(10 + 0.5523 * wide, 10 - r) controlPoint2:NSMakePoint(10 + wide, 10 - k)];
    [face curveToPoint:NSMakePoint(10, 10 + r) controlPoint1:NSMakePoint(10 + wide, 10 + k) controlPoint2:NSMakePoint(10 + 0.5523 * wide, 10 + r)];
    [face fill];
}

// The icon, and `text` next to it. `is_red` while you focus, otherwise it has the colour of its neighbours. `spoken` is for VoiceOver.
void pomodoro_mac_show_timer(float lit, bool is_red, const uint8_t *text, size_t length, const uint8_t *spoken, size_t spoken_length) {
    NSImage *image = [NSImage imageWithSize:NSMakeSize(17, 17) flipped:NO drawingHandler:^BOOL(NSRect room) {
        NSAppearanceName best = [NSAppearance.currentDrawingAppearance
            bestMatchFromAppearancesWithNames:@[ NSAppearanceNameAqua, NSAppearanceNameDarkAqua ]];
        BOOL dark = [best isEqual:NSAppearanceNameDarkAqua];
        NSColor *red = dark ? [NSColor colorWithSRGBRed:1 green:0.29 blue:0.376 alpha:1] : [NSColor colorWithSRGBRed:0.722 green:0.07 blue:0.169 alpha:1];
        [is_red ? red : NSColor.blackColor set];
        NSAffineTransform *fit = [NSAffineTransform transform];
        [fit scaleBy:room.size.width / 20];
        [fit concat];
        draw_moon(lit);
        return YES;
    }];
    image.template = !is_red;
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

// ⌃⌥P in every app. False if another app has it.
bool pomodoro_mac_listen(void) {
    EventTypeSpec pressed = {kEventClassKeyboard, kEventHotKeyPressed};
    EventHotKeyRef key;
    return InstallApplicationEventHandler(shortcut_pressed, 1, &pressed, NULL, NULL) == noErr
        && RegisterEventHotKey(kVK_ANSI_P, controlKey | optionKey, (EventHotKeyID){'pomo', 1}, GetApplicationEventTarget(), 0, &key) == noErr;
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
    *top = (float)round(NSMinY(icon) - 6);
}

// Gives the window called `title` round corners. pkg/ui makes its panels rectangles.
void pomodoro_mac_dress(const uint8_t *title, size_t length) {
    NSString *wanted = [[NSString alloc] initWithBytes:title length:length encoding:NSUTF8StringEncoding];
    for (NSWindow *window in NSApp.windows) {
        if (![window.title isEqual:wanted]) continue;
        CALayer *layer = window.contentView.layer;
        layer.cornerRadius = 9;
        layer.cornerCurve = kCACornerCurveContinuous;
        layer.masksToBounds = YES;
        window.animationBehavior = NSWindowAnimationBehaviorUtilityWindow;
        [window invalidateShadow];
    }
}

bool pomodoro_mac_opens_at_login(void) { return SMAppService.mainAppService.status == SMAppServiceStatusEnabled; }

// False if macOS refused.
bool pomodoro_mac_open_at_login(bool on) {
    SMAppService *app = SMAppService.mainAppService;
    return on ? [app registerAndReturnError:nil] : [app unregisterAndReturnError:nil];
}
