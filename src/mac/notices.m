// What you see and hear when an interval ends. Only for an app in a bundle: macOS ends any other one that asks.
#import <AppKit/AppKit.h>
#import <UserNotifications/UserNotifications.h>
#include "mac.h"

static NSString *text_of(const uint8_t *text, size_t length) {
    return [[NSString alloc] initWithBytes:text length:length encoding:NSUTF8StringEncoding] ?: @"";
}

@interface PomodoroNotices : NSObject <UNUserNotificationCenterDelegate>
@end
@implementation PomodoroNotices
- (void)userNotificationCenter:(UNUserNotificationCenter *)center willPresentNotification:(UNNotification *)notification
         withCompletionHandler:(void (^)(UNNotificationPresentationOptions))done {
    (void)center; (void)notification;
    done(UNNotificationPresentationOptionBanner | UNNotificationPresentationOptionList);
}
- (void)userNotificationCenter:(UNUserNotificationCenter *)center didReceiveNotificationResponse:(UNNotificationResponse *)response
         withCompletionHandler:(void (^)(void))done {
    (void)center;
    NSString *what = response.actionIdentifier;
    uint32_t told = [what isEqual:@"skip"] ? POMODORO_SKIP : [what isEqual:@"start"] ? POMODORO_START
        : [what isEqual:UNNotificationDefaultActionIdentifier] ? POMODORO_OPEN : 0;
    if (told) dispatch_async(dispatch_get_main_queue(), ^{ pomodoro_mac_tell(told); });
    done();
}
@end

static PomodoroNotices *g_notices;
static bool g_off;

// Asks macOS whether they are allowed, which takes a moment.
static void look(void) {
    [UNUserNotificationCenter.currentNotificationCenter getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings *settings) {
        bool off = settings.authorizationStatus == UNAuthorizationStatusDenied;
        dispatch_async(dispatch_get_main_queue(), ^{
            if (off == g_off) return;
            g_off = off;
            pomodoro_mac_wake();
        });
    }];
}

// As of the last time our app came to the front, which the settings window does.
bool pomodoro_mac_notices_are_off(void) { return g_off; }

static UNNotificationCategory *category(NSString *name, NSString *title) {
    UNNotificationAction *action = [UNNotificationAction actionWithIdentifier:name title:title options:0];
    return [UNNotificationCategory categoryWithIdentifier:name actions:@[ action ] intentIdentifiers:@[] options:0];
}

// Call once, before the app starts to run, or macOS drops the click that started it.
bool pomodoro_mac_notices_start(void) {
    g_notices = [PomodoroNotices new];
    UNUserNotificationCenter *center = UNUserNotificationCenter.currentNotificationCenter;
    center.delegate = g_notices;
    [center setNotificationCategories:[NSSet setWithObjects:category(@"skip", @"Skip"), category(@"start", @"Start"), nil]];
    [NSNotificationCenter.defaultCenter addObserverForName:NSApplicationDidBecomeActiveNotification object:nil queue:nil
        usingBlock:^(NSNotification *note) { (void)note; look(); }];
    return true;
}

// Shows macOS's own question, unless you have answered it before.
void pomodoro_mac_notices_ask(void) {
    [UNUserNotificationCenter.currentNotificationCenter requestAuthorizationWithOptions:UNAuthorizationOptionAlert
        completionHandler:^(BOOL granted, NSError *error) { (void)granted; (void)error; }];
}

// In place of the one before. `offer` gives it a button: 1 to skip, 2 to start, 0 none.
void pomodoro_mac_notices_show(const uint8_t *title, size_t title_length, const uint8_t *text, size_t length, uint32_t offer) {
    UNMutableNotificationContent *content = [UNMutableNotificationContent new];
    content.title = text_of(title, title_length);
    content.body = text_of(text, length);
    content.categoryIdentifier = offer == 1 ? @"skip" : offer == 2 ? @"start" : @"";
    [UNUserNotificationCenter.currentNotificationCenter
        addNotificationRequest:[UNNotificationRequest requestWithIdentifier:@"interval" content:content trigger:nil] withCompletionHandler:nil];
}

void pomodoro_mac_notices_clear(void) {
    [UNUserNotificationCenter.currentNotificationCenter removeDeliveredNotificationsWithIdentifiers:@[ @"interval" ]];
}

// Not the sound of the notification, which stays silent if you don't allow notifications or while you focus.
void pomodoro_mac_ring(void) {
    static NSSound *sound;
    if (!sound) sound = [NSSound soundNamed:@"Glass"];
    [sound stop];
    [sound play];
}
