// TimeUnlock17 — unlock your device with the current time (iOS 15–17, rootless / Dopamine).
// Entering the current time on the Lock Screen (e.g. 14:32 -> 1432) unlocks with your real passcode.

#import <UIKit/UIKit.h>

#define PREFS_ID "com.timeunlock17.prefs"

@interface SBUIPasscodeLockViewBase : UIView
- (NSString *)passcode;
@end

static BOOL tuEnabled = NO;
static BOOL tuUse24h = YES;
static NSString *tuRealPasscode = nil;  // Gerçek cihaz şifreniz
static NSString *tuSuffix = @"";        // 6 haneli şifre için saatin sonuna eklenecek sabit rakamlar
static NSInteger tuOffset = 0;          // Dakika kaydırma (gizlilik için, örn. +7)

static void tuLoadPrefs(void) {
    NSUserDefaults *d = [[NSUserDefaults alloc] initWithSuiteName:@PREFS_ID];
    tuEnabled      = [d objectForKey:@"enabled"] ? [d boolForKey:@"enabled"] : NO;
    tuUse24h       = [d objectForKey:@"use24h"]  ? [d boolForKey:@"use24h"]  : YES;
    tuRealPasscode = [[d stringForKey:@"realPasscode"] copy];
    tuSuffix       = [[d stringForKey:@"suffix"] copy] ?: @"";
    tuOffset       = [d integerForKey:@"offsetMinutes"];
}

static NSString *tuCodeForDate(NSDate *date) {
    NSDate *shifted = [date dateByAddingTimeInterval:tuOffset * 60];
    NSDateComponents *c = [[NSCalendar currentCalendar]
        components:(NSCalendarUnitHour | NSCalendarUnitMinute) fromDate:shifted];
    NSInteger h = c.hour;
    if (!tuUse24h) { h = h % 12; if (h == 0) h = 12; }
    return [NSString stringWithFormat:@"%02ld%02ld%@", (long)h, (long)c.minute, tuSuffix];
}

static BOOL tuMatches(NSString *entered) {
    NSDate *now = [NSDate date];
    // Yazarken dakika değişirse diye bir önceki dakikayı da kabul et
    return [entered isEqualToString:tuCodeForDate(now)] ||
           [entered isEqualToString:tuCodeForDate([now dateByAddingTimeInterval:-60])];
}

%hook SBUIPasscodeLockViewBase

- (NSString *)passcode {
    NSString *orig = %orig;
    if (!tuEnabled || tuRealPasscode.length == 0 || orig.length == 0) return orig;
    if (tuMatches(orig)) return tuRealPasscode;
    return orig;
}

%end

%ctor {
    tuLoadPrefs();
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL,
        (CFNotificationCallback)tuLoadPrefs, CFSTR(PREFS_ID ".changed"), NULL,
        CFNotificationSuspensionBehaviorCoalesce);
}
