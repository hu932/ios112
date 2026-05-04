#import <UIKit/UIKit.h>
#import <dlfcn.h>
#import <objc/runtime.h>
#import "GeJieFloatWindow.h"

// Hook target to hide the old UI from shopeehook
%hook UIWindow

- (void)makeKeyAndVisible {
    // Heuristic: If this is not our window, but a UIWindow with UIWindowLevelAlert (which shopeehook uses), we hide it.
    if (![self isKindOfClass:NSClassFromString(@"GeJieFloatWindow")]) {
        if (self.windowLevel >= UIWindowLevelAlert && [self.subviews count] > 0) {
            // Check subviews for signatures of the old app
            for (UIView *view in self.subviews) {
                if ([view isKindOfClass:[UILabel class]]) {
                    UILabel *label = (UILabel *)view;
                    if ([label.text containsString:@"格界"] || [label.text containsString:@"虾皮"]) {
                        self.hidden = YES;
                        self.alpha = 0;
                        return; // Hide the original window completely
                    }
                }
            }
        }
    }
    %orig;
}

%end

// Hide alert controller from old tweak
%hook UIAlertController

- (void)viewWillAppear:(BOOL)animated {
    if (self.title && ([self.title containsString:@"格界"] || [self.title containsString:@"虾皮"])) {
        // Discard the old alert
        return;
    }
    %orig;
}

%end

%hook UIApplication

- (void)applicationDidBecomeActive:(UIApplication *)application {
    %orig;
    
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        // Show our modern float window
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [[GeJieFloatWindow sharedWindow] show];
        });
        
        // Dynamically load the original shopeehook libraries if they exist.
        // Prefer rootless path first, then fall back to rootful path.
        NSArray<NSString *> *candidatePaths = @[
            @"/var/jb/Library/MobileSubstrate/DynamicLibraries/shopeehook.dylib",
            @"/Library/MobileSubstrate/DynamicLibraries/shopeehook.dylib"
        ];
        for (NSString *path in candidatePaths) {
            void *handle = dlopen([path UTF8String], RTLD_LAZY);
            if (handle) {
                NSLog(@"[GeJie] Successfully loaded shopeehook from %s", [path UTF8String]);
                break;
            }
        }
        NSArray<NSString *> *sbCandidatePaths = @[
            @"/var/jb/Library/MobileSubstrate/DynamicLibraries/shopeehookSB.dylib",
            @"/Library/MobileSubstrate/DynamicLibraries/shopeehookSB.dylib"
        ];
        for (NSString *path in sbCandidatePaths) {
            void *handle = dlopen([path UTF8String], RTLD_LAZY);
            if (handle) {
                NSLog(@"[GeJie] Successfully loaded shopeehookSB from %s", [path UTF8String]);
                break;
            }
        }
    });
}

%end

%ctor {
    // Initialize our tweak
    NSLog(@"[GeJie] Tweak loaded, preparing to overlay UI...");
}