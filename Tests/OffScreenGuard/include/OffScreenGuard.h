#import <Foundation/Foundation.h>

/// Loaded into the app's test bundle: no window a test opens ever shows on a real monitor.
/// See OffScreenGuard.m and Tests/LedgelingsTests/OffScreen.swift.
FOUNDATION_EXPORT BOOL LGOffScreenGuardInstalled(void);
