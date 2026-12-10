// Tests never show on the owner's screen.
//
// Loaded with the app's test bundle (+load, before the first test), this catches every way a window
// reaches the screen: ordered in, ordered front regardless, moved, or made opaque. A window that would
// show on a real monitor is made fully transparent BEFORE it gets there (alpha 0: it still draws into
// its backing store, so snapshots and layout work; it shows nothing and takes no click), and the guard
// tells LGWindowGuard (OffScreen.swift), which fails the test that did it unless it runs in OffScreen.
// Activating the app (which would take the keyboard from whatever the owner is typing in) does nothing,
// and is told the same way.
// A window far outside every monitor (OffScreen.frame) is left alone: it draws, and nobody sees it.

#import <AppKit/AppKit.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import "OffScreenGuard.h"

static BOOL installed = NO;
BOOL LGOffScreenGuardInstalled(void) { return installed; }

static void (*origOrderWindow)(id, SEL, NSWindowOrderingMode, NSInteger);
static void (*origOrderFrontRegardless)(id, SEL);
static void (*origSetFrameDisplay)(id, SEL, NSRect, BOOL);
static void (*origSetAlphaValue)(id, SEL, CGFloat);

static BOOL onARealScreen(NSRect frame) {
    for (NSScreen *screen in NSScreen.screens)
        if (NSIntersectsRect(frame, screen.frame)) return YES;
    return NO;
}

static void report(NSWindow *window, NSString *how, NSRect frame) {
    NSString *what = [NSString stringWithFormat:@"%@ %@ at %@", how, NSStringFromClass(window.class),
                      NSStringFromRect(frame)];
    Class guard = NSClassFromString(@"LGWindowGuard");
    SEL shown = NSSelectorFromString(@"windowShown:");
    if ([guard respondsToSelector:shown]) {
        ((void (*)(id, SEL, NSString *))objc_msgSend)(guard, shown, what);
    } else {
        fprintf(stderr, "offscreen guard: a window would have shown: %s\n", what.UTF8String);
    }
}

static void reportActivation(void) {
    Class guard = NSClassFromString(@"LGWindowGuard");
    SEL shown = NSSelectorFromString(@"windowShown:");
    NSString *what = @"activated the app, which takes the keyboard from the owner (left undone)";
    if ([guard respondsToSelector:shown]) {
        ((void (*)(id, SEL, NSString *))objc_msgSend)(guard, shown, what);
    } else {
        fprintf(stderr, "offscreen guard: %s\n", what.UTF8String);
    }
}

/// Before `window` shows at `frame`: if that is on a real monitor, make it see-through and say so.
static void hideIfOnScreen(NSWindow *window, NSString *how, NSRect frame) {
    if (window.alphaValue == 0 || !onARealScreen(frame)) return;
    origSetAlphaValue(window, @selector(setAlphaValue:), 0);
    report(window, how, frame);
}

static void lgOrderWindow(NSWindow *self, SEL _cmd, NSWindowOrderingMode place, NSInteger other) {
    if (place != NSWindowOut) hideIfOnScreen(self, @"ordered in", self.frame);
    origOrderWindow(self, _cmd, place, other);
}

static void lgOrderFrontRegardless(NSWindow *self, SEL _cmd) {
    hideIfOnScreen(self, @"ordered front", self.frame);
    origOrderFrontRegardless(self, _cmd);
}

static void lgSetFrameDisplay(NSWindow *self, SEL _cmd, NSRect frame, BOOL display) {
    if (self.isVisible) hideIfOnScreen(self, @"moved", frame);
    origSetFrameDisplay(self, _cmd, frame, display);
}

static void lgSetAlphaValue(NSWindow *self, SEL _cmd, CGFloat alpha) {
    if (alpha > 0 && self.isVisible && onARealScreen(self.frame)) {
        report(self, @"made visible", self.frame);
        alpha = 0;
    }
    origSetAlphaValue(self, _cmd, alpha);
}

static void lgActivateIgnoringOtherApps(NSApplication *self, SEL _cmd, BOOL flag) {
    reportActivation();
}

static void lgActivate(NSApplication *self, SEL _cmd) {
    reportActivation();
}

static void swapIn(Class cls, SEL sel, IMP replacement, IMP *original) {
    Method method = class_getInstanceMethod(cls, sel);
    if (method == NULL) return;
    IMP previous = method_setImplementation(method, replacement);
    if (original) *original = previous;
}

@interface NSWindow (LGOffScreenGuard)
@end

@implementation NSWindow (LGOffScreenGuard)
+ (void)load {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        Class window = NSWindow.class, app = NSApplication.class;
        swapIn(window, @selector(orderWindow:relativeTo:), (IMP)lgOrderWindow, (IMP *)&origOrderWindow);
        swapIn(window, @selector(orderFrontRegardless), (IMP)lgOrderFrontRegardless, (IMP *)&origOrderFrontRegardless);
        swapIn(window, @selector(setFrame:display:), (IMP)lgSetFrameDisplay, (IMP *)&origSetFrameDisplay);
        swapIn(window, @selector(setAlphaValue:), (IMP)lgSetAlphaValue, (IMP *)&origSetAlphaValue);
        swapIn(app, @selector(activateIgnoringOtherApps:), (IMP)lgActivateIgnoringOtherApps, NULL);
        swapIn(app, @selector(activate), (IMP)lgActivate, NULL);
        installed = YES;
        // The app's own clock-driven features (the holidays) look at the real date; under test they wait to be asked.
        setenv("LEDGELINGS_UNDER_TEST", "1", 1);
    });
}
@end
