#include "TargetTracker.h"
#import <Cocoa/Cocoa.h>
#import <CoreGraphics/CoreGraphics.h>

bool TargetTracker::IsTargetFocused(const std::string& targetAppName) {
    if (targetAppName.empty()) return true; 

    NSString* nsTargetName = [NSString stringWithUTF8String:targetAppName.c_str()];
    NSRunningApplication* frontApp = [[NSWorkspace sharedWorkspace] frontmostApplication];
    return (frontApp && [frontApp.localizedName isEqualToString:nsTargetName]);
}

WindowState TargetTracker::GetState(const std::string& targetAppName) {
    WindowState state;
    
    // Global Mode Handling
    if (targetAppName.empty()) {
        CGRect displayBounds = CGDisplayBounds(CGMainDisplayID());
        state.isFound = true;
        state.isFocused = true; 
        state.x = (int)displayBounds.origin.x;
        state.y = (int)displayBounds.origin.y;
        state.width = (int)displayBounds.size.width;
        state.height = (int)displayBounds.size.height;
        return state;
    }

    NSString* nsTargetName = [NSString stringWithUTF8String:targetAppName.c_str()];
    NSRunningApplication* frontApp = [[NSWorkspace sharedWorkspace] frontmostApplication];
    if (frontApp && [frontApp.localizedName isEqualToString:nsTargetName]) {
        state.isFocused = true;
    }

    CFArrayRef windowList = CGWindowListCopyWindowInfo(kCGWindowListOptionOnScreenOnly | kCGWindowListExcludeDesktopElements, kCGNullWindowID);
    if (windowList) {
        for (CFIndex i = 0; i < CFArrayGetCount(windowList); i++) {
            CFDictionaryRef windowInfo = (CFDictionaryRef)CFArrayGetValueAtIndex(windowList, i);
            CFStringRef ownerName = (CFStringRef)CFDictionaryGetValue(windowInfo, kCGWindowOwnerName);
            
            if (ownerName && [(__bridge NSString*)ownerName isEqualToString:nsTargetName]) {
                CFDictionaryRef boundsDict = (CFDictionaryRef)CFDictionaryGetValue(windowInfo, kCGWindowBounds);
                if (boundsDict) {
                    CGRect bounds;
                    CGRectMakeWithDictionaryRepresentation(boundsDict, &bounds);
                    
                    if (bounds.size.height > 50) {
                        state.isFound = true;
                        state.x = (int)bounds.origin.x;
                        state.y = (int)bounds.origin.y;
                        state.width = (int)bounds.size.width;
                        state.height = (int)bounds.size.height;
                        break; 
                    }
                }
            }
        }
        CFRelease(windowList);
    }
    return state;
}

void TargetTracker::RestoreFocus(const std::string& targetAppName) {
   
    if (targetAppName.empty()) {
        // [NSApp deactivate] drops our keyboard focus but leaves the window drawn on screen!
        [NSApp deactivate]; 
        return;
    }

    NSString* nsTargetName = [NSString stringWithUTF8String:targetAppName.c_str()];
    NSArray<NSRunningApplication*>* apps = [[NSWorkspace sharedWorkspace] runningApplications];
    for (NSRunningApplication* app in apps) {
        if ([app.localizedName isEqualToString:nsTargetName]) {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
            [app activateWithOptions:NSApplicationActivateIgnoringOtherApps];
#pragma clang diagnostic pop
            break;
        }
    }
}