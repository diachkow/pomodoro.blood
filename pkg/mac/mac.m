// The icon in the menu bar, how its panel looks and where it goes, and light or dark.
#import <AppKit/AppKit.h>
#import <ServiceManagement/ServiceManagement.h>
#include <fcntl.h>
#include <objc/runtime.h>
#include <unistd.h>

// What happened outside the panel. The numbers are those in `events` in mac.blood.
enum { ICON = 1, AWAY = 2, REOPEN = 3 };

static int g_pipe[2] = {-1, -1};
static NSMutableArray<NSNumber *> *g_events;
static NSStatusItem *g_icon;

static void wake(void) { (void)!write(g_pipe[1], "w", 1); }

static void tell(uint32_t what) {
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
    tell(ICON);
}
// Opened again while it runs, from Spotlight or Finder.
- (void)reopen:(NSAppleEventDescriptor *)event reply:(NSAppleEventDescriptor *)reply {
    (void)event; (void)reply;
    tell(REOPEN);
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
    // A click anywhere else closes the panel. macOS lets every app see the mouse, though not the keyboard.
    [NSEvent addGlobalMonitorForEventsMatchingMask:NSEventMaskLeftMouseDown | NSEventMaskRightMouseDown handler:^(NSEvent *event) {
        (void)event;
        tell(AWAY);
    }];
    return g_pipe[0];
}

// Call once the app runs: AppKit and pkg/ui put their own handlers in place while it starts.
void pomodoro_mac_show_icon(void) {
    [NSAppleEventManager.sharedAppleEventManager setEventHandler:g_watcher andSelector:@selector(reopen:reply:)
        forEventClass:kCoreEventClass andEventID:kAEReopenApplication];
    g_icon = [NSStatusBar.systemStatusBar statusItemWithLength:NSSquareStatusItemLength];
    NSImage *image = [NSImage imageWithSystemSymbolName:@"timer" accessibilityDescription:nil];
    image.template = YES;
    g_icon.button.image = image;
    g_icon.button.accessibilityLabel = @"Pomodoro";
    g_icon.button.target = g_watcher;
    g_icon.button.action = @selector(pressed:);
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
        layer.cornerRadius = 12;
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
