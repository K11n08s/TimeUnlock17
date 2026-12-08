// TimeUnlock17 — unlock your device with the current time (iOS 15–17, rootless / Dopamine).
// Entering the current time on the Lock Screen (e.g. 14:32 -> 1432) unlocks with your real passcode.

#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <substrate.h>

#define PREFS_ID   "com.timeunlock17.prefs"
#define PREFS_PATH @"/var/mobile/Library/Preferences/" PREFS_ID ".plist"
#define LOG_PATH   @"/var/mobile/Documents/TimeUnlock17.log"

static BOOL tuEnabled = NO;
static BOOL tuUse24h = YES;
static NSString *tuRealPasscode = nil;
static NSString *tuSuffix = @"";
static NSInteger tuOffset = 0;

#pragma mark - Debug log (never logs passcode digits)

// Set to 1 to write a debug log to LOG_PATH.
#define TU_DEBUG 0

static void tuLog(NSString *fmt, ...) {
#if TU_DEBUG
    va_list args;
    va_start(args, fmt);
    NSString *msg = [[NSString alloc] initWithFormat:fmt arguments:args];
    va_end(args);
    NSString *line = [NSString stringWithFormat:@"%@  %@\n", [NSDate date], msg];
    NSFileManager *fm = [NSFileManager defaultManager];
    if (![fm fileExistsAtPath:LOG_PATH]) {
        [fm createDirectoryAtPath:[LOG_PATH stringByDeletingLastPathComponent]
      withIntermediateDirectories:YES attributes:nil error:nil];
        [fm createFileAtPath:LOG_PATH contents:nil attributes:nil];
    }
    NSFileHandle *fh = [NSFileHandle fileHandleForWritingAtPath:LOG_PATH];
    [fh seekToEndOfFile];
    [fh writeData:[line dataUsingEncoding:NSUTF8StringEncoding]];
    [fh closeFile];
#endif
}

#pragma mark - Preferences

static id tuPref(NSDictionary *file, NSString *key) {
    CFPropertyListRef v = CFPreferencesCopyAppValue((__bridge CFStringRef)key, CFSTR(PREFS_ID));
    if (v) return CFBridgingRelease(v);
    return file[key];
}

static void tuLoadPrefs(void) {
    CFPreferencesAppSynchronize(CFSTR(PREFS_ID));
    NSDictionary *file = [NSDictionary dictionaryWithContentsOfFile:PREFS_PATH];

    id v;
    v = tuPref(file, @"enabled");       tuEnabled = v ? [v boolValue] : NO;
    v = tuPref(file, @"use24h");        tuUse24h  = v ? [v boolValue] : YES;
    v = tuPref(file, @"realPasscode");  tuRealPasscode = [v isKindOfClass:[NSString class]] ? [v copy] : nil;
    v = tuPref(file, @"suffix");        tuSuffix  = [v isKindOfClass:[NSString class]] ? [v copy] : @"";
    v = tuPref(file, @"offsetMinutes"); tuOffset  = v ? [v integerValue] : 0;

    tuLog(@"prefs loaded: enabled=%d 24h=%d passcodeLength=%lu suffixLength=%lu offset=%ld",
          tuEnabled, tuUse24h, (unsigned long)tuRealPasscode.length,
          (unsigned long)tuSuffix.length, (long)tuOffset);
}

#pragma mark - Time code

static NSString *tuCodeForDate(NSDate *date) {
    NSDate *shifted = [date dateByAddingTimeInterval:tuOffset * 60];
    NSDateComponents *c = [[NSCalendar currentCalendar]
        components:(NSCalendarUnitHour | NSCalendarUnitMinute) fromDate:shifted];
    NSInteger h = c.hour;
    if (!tuUse24h) { h = h % 12; if (h == 0) h = 12; }
    return [NSString stringWithFormat:@"%02ld%02ld%@", (long)h, (long)c.minute, tuSuffix];
}

static NSString *tuTransform(NSString *entered, const char *cls) {
    if (![entered isKindOfClass:[NSString class]] || entered.length == 0) return entered;

    NSDate *now = [NSDate date];
    NSString *code = tuCodeForDate(now);
    BOOL match = [entered isEqualToString:code] ||
                 [entered isEqualToString:tuCodeForDate([now dateByAddingTimeInterval:-60])];

    tuLog(@"passcode read via %s: enteredLength=%lu codeLength=%lu enabled=%d hasPasscode=%d match=%d",
          cls, (unsigned long)entered.length, (unsigned long)code.length,
          tuEnabled, tuRealPasscode.length > 0, match);

    if (tuEnabled && tuRealPasscode.length > 0 && match) return tuRealPasscode;
    return entered;
}

#pragma mark - Hooks
// iOS 17 has several passcode view subclasses, and each can override -passcode.
// Every SBUIPasscodeLockView* class that implements -passcode itself is hooked,
// each with its own slot so the original implementation is called correctly.

#define TU_SLOT(n) \
    static NSString *(*tu_orig##n)(id, SEL); \
    static const char *tu_name##n; \
    static NSString *tu_repl##n(id self, SEL _cmd) { \
        return tuTransform(tu_orig##n(self, _cmd), tu_name##n); \
    }

TU_SLOT(0) TU_SLOT(1) TU_SLOT(2) TU_SLOT(3) TU_SLOT(4) TU_SLOT(5) TU_SLOT(6) TU_SLOT(7)

static IMP tuRepls[] = {
    (IMP)tu_repl0, (IMP)tu_repl1, (IMP)tu_repl2, (IMP)tu_repl3,
    (IMP)tu_repl4, (IMP)tu_repl5, (IMP)tu_repl6, (IMP)tu_repl7,
};
static IMP *tuOrigs[] = {
    (IMP *)&tu_orig0, (IMP *)&tu_orig1, (IMP *)&tu_orig2, (IMP *)&tu_orig3,
    (IMP *)&tu_orig4, (IMP *)&tu_orig5, (IMP *)&tu_orig6, (IMP *)&tu_orig7,
};
static const char **tuNames[] = {
    &tu_name0, &tu_name1, &tu_name2, &tu_name3,
    &tu_name4, &tu_name5, &tu_name6, &tu_name7,
};
#define TU_SLOTS 8

static BOOL tuDefinesMethod(Class cls, SEL sel) {
    unsigned int count = 0;
    Method *methods = class_copyMethodList(cls, &count);
    BOOL found = NO;
    for (unsigned int i = 0; i < count; i++) {
        if (method_getName(methods[i]) == sel) { found = YES; break; }
    }
    free(methods);
    return found;
}

static void tuInstallHooks(void) {
    SEL sel = @selector(passcode);
    int used = 0;

    int total = objc_getClassList(NULL, 0);
    Class *classes = (Class *)malloc(sizeof(Class) * total);
    total = objc_getClassList(classes, total);

    for (int i = 0; i < total && used < TU_SLOTS; i++) {
        const char *name = class_getName(classes[i]);
        if (strncmp(name, "SBUIPasscodeLockView", 20) != 0) continue;
        if (!tuDefinesMethod(classes[i], sel)) continue;

        *tuNames[used] = name;
        MSHookMessageEx(classes[i], sel, tuRepls[used], tuOrigs[used]);
        tuLog(@"hooked -[%s passcode]", name);
        used++;
    }
    free(classes);

    if (used == 0) tuLog(@"WARNING: no SBUIPasscodeLockView* class implements -passcode");
}

%ctor {
    tuLog(@"---- TimeUnlock17 loaded into %@ (iOS %@) ----",
          [[NSProcessInfo processInfo] processName], [[UIDevice currentDevice] systemVersion]);
    tuLoadPrefs();
    tuInstallHooks();
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL,
        (CFNotificationCallback)tuLoadPrefs, CFSTR(PREFS_ID ".changed"), NULL,
        CFNotificationSuspensionBehaviorCoalesce);
}
