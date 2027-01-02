// What you see and hear when an interval ends. Only for an app in a bundle: macOS ends any other one that asks.
#import <AppKit/AppKit.h>
#import <UserNotifications/UserNotifications.h>
#include "desktop.h"

static NSString *text_of(const uint8_t *text, size_t length) {
    return [[NSString alloc] initWithBytes:text length:length encoding:NSUTF8StringEncoding] ?: @"";
}

@interface PomodoroNotifications : NSObject <UNUserNotificationCenterDelegate>
@end
@implementation PomodoroNotifications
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
        : [what isEqual:UNNotificationDefaultActionIdentifier] ? POMODORO_REOPEN : 0;
    if (told) dispatch_async(dispatch_get_main_queue(), ^{ pomodoro_desktop_tell(told); });
    done();
}
@end

static PomodoroNotifications *g_notifications;
static bool g_off;

// Asks macOS whether they are allowed, which takes a moment.
static void look(void) {
    [UNUserNotificationCenter.currentNotificationCenter getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings *settings) {
        bool off = settings.authorizationStatus == UNAuthorizationStatusDenied;
        dispatch_async(dispatch_get_main_queue(), ^{
            if (off == g_off) return;
            g_off = off;
            pomodoro_desktop_wake();
        });
    }];
}

// As of the last time our app came to the front, which the settings window does.
bool pomodoro_desktop_notifications_are_off(void) { return g_off; }

static UNNotificationCategory *category(NSString *name, NSString *title) {
    UNNotificationAction *action = [UNNotificationAction actionWithIdentifier:name title:title options:0];
    return [UNNotificationCategory categoryWithIdentifier:name actions:@[ action ] intentIdentifiers:@[] options:0];
}

// Call once, before the app starts to run, or macOS drops the click that started it.
bool pomodoro_desktop_notifications_start(void) {
    g_notifications = [PomodoroNotifications new];
    UNUserNotificationCenter *center = UNUserNotificationCenter.currentNotificationCenter;
    center.delegate = g_notifications;
    [center setNotificationCategories:[NSSet setWithObjects:category(@"skip", @"Skip"), category(@"start", @"Start"), nil]];
    [NSNotificationCenter.defaultCenter addObserverForName:NSApplicationDidBecomeActiveNotification object:nil queue:nil
        usingBlock:^(NSNotification *note) { (void)note; look(); }];
    return true;
}

// Shows macOS's own question, unless you have answered it before.
void pomodoro_desktop_notifications_ask(void) {
    [UNUserNotificationCenter.currentNotificationCenter requestAuthorizationWithOptions:UNAuthorizationOptionAlert
        completionHandler:^(BOOL granted, NSError *error) { (void)granted; (void)error; }];
}

// In place of the one before. `button` gives it a button: 1 to skip, 2 to start, 0 none.
void pomodoro_desktop_notifications_show(const uint8_t *title, size_t title_length, const uint8_t *text, size_t length, uint32_t button) {
    UNMutableNotificationContent *content = [UNMutableNotificationContent new];
    content.title = text_of(title, title_length);
    content.body = text_of(text, length);
    content.categoryIdentifier = button == 1 ? @"skip" : button == 2 ? @"start" : @"";
    [UNUserNotificationCenter.currentNotificationCenter
        addNotificationRequest:[UNNotificationRequest requestWithIdentifier:@"interval" content:content trigger:nil] withCompletionHandler:nil];
}

static NSSound *g_sound;

void pomodoro_desktop_notifications_clear(void) {
    [g_sound stop];
    [UNUserNotificationCenter.currentNotificationCenter removeDeliveredNotificationsWithIdentifiers:@[ @"interval" ]];
}

// Plays this file, in place of the one before. False if it isn't a sound. Not the sound of the notification, which stays silent if
// you don't allow notifications or while you focus.
bool pomodoro_desktop_play(const uint8_t *file, size_t length) {
    [g_sound stop];
    NSSound *sound = g_sound = [[NSSound alloc] initWithContentsOfFile:text_of(file, length) byReference:YES];
    // Your own may be a whole song.
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 10 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{ [sound stop]; });
    return [sound play];
}
