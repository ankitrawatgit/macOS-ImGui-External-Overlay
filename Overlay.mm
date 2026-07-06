#include "Overlay.h"
#include "TargetTracker.h"
#include "imgui.h"
#include "imgui_impl_glfw.h"
#include "imgui_impl_metal.h" 

#define GLFW_INCLUDE_NONE
#define GLFW_EXPOSE_NATIVE_COCOA
#include <GLFW/glfw3.h>
#include <GLFW/glfw3native.h> 

#import <Cocoa/Cocoa.h>
#import <Metal/Metal.h>
#import <QuartzCore/QuartzCore.h>
#import <ApplicationServices/ApplicationServices.h>

static Overlay* g_Overlay = nullptr;

id<MTLDevice> g_Device = nil;
id<MTLCommandQueue> g_CommandQueue = nil;
CAMetalLayer* g_MetalLayer = nil;

CGEventRef HotkeyCallback(CGEventTapProxy proxy, CGEventType type, CGEventRef event, void* refcon) {
    if (type == kCGEventKeyDown) {
        CGKeyCode keyCode = (CGKeyCode)CGEventGetIntegerValueField(event, kCGKeyboardEventKeycode);
        if (keyCode == 50) { // '~' Key
            if (g_Overlay) {
                if (g_Overlay->IsMenuOpen() || TargetTracker::IsTargetFocused(g_Overlay->GetTargetApp())) {
                    g_Overlay->ToggleMenu();
                    return NULL;
                }
            }
        }
    }
    return event;
}

Overlay::Overlay(const std::string& targetApp) : targetAppName(targetApp) {
    g_Overlay = this;
}

Overlay::~Overlay() {
    ImGui_ImplMetal_Shutdown();
    ImGui_ImplGlfw_Shutdown();
    ImGui::DestroyContext();
    if (window) glfwDestroyWindow(window);
    glfwTerminate();
}

bool Overlay::Init() {
    if (!glfwInit()) return false;

    // Tell GLFW to NOT create an OpenGL context
    glfwWindowHint(GLFW_CLIENT_API, GLFW_NO_API); 
    
    glfwWindowHint(GLFW_TRANSPARENT_FRAMEBUFFER, GLFW_TRUE);
    glfwWindowHint(GLFW_DECORATED, GLFW_FALSE);
    glfwWindowHint(GLFW_FLOATING, GLFW_TRUE);

    window = glfwCreateWindow(100, 100, "Metal Overlay", NULL, NULL);
    if (!window) return false;

    glfwSetWindowAttrib(window, GLFW_MOUSE_PASSTHROUGH, GLFW_TRUE);

    // Initialize Metal
    g_Device = MTLCreateSystemDefaultDevice();
    g_CommandQueue = [g_Device newCommandQueue];

    // Setup CAMetalLayer for the GLFW Window
    NSWindow* nswindow = glfwGetCocoaWindow(window);
    g_MetalLayer = [CAMetalLayer layer];
    g_MetalLayer.device = g_Device;
    g_MetalLayer.pixelFormat = MTLPixelFormatBGRA8Unorm;
    g_MetalLayer.opaque = NO; // Makes the Metal layer transparent
    nswindow.contentView.layer = g_MetalLayer;
    nswindow.contentView.wantsLayer = YES;

    // Setup Hotkey
    CGEventMask eventMask = CGEventMaskBit(kCGEventKeyDown);
    CFMachPortRef eventTap = CGEventTapCreate(kCGSessionEventTap, kCGHeadInsertEventTap, kCGEventTapOptionDefault, eventMask, HotkeyCallback, NULL);
    if (eventTap) {
        CFRunLoopSourceRef runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, eventTap, 0);
        CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, kCFRunLoopCommonModes);
        CGEventTapEnable(eventTap, true);
    } else {
        printf("[ERROR] Failed to create event tap. Check Accessibility settings.\n");
    }

    IMGUI_CHECKVERSION();
    ImGui::CreateContext();
    ImGui::StyleColorsDark();
    ImGui_ImplGlfw_InitForOther(window, true); 
    ImGui_ImplMetal_Init(g_Device);

    return true;
}

void Overlay::ToggleMenu() {
    menuOpen = !menuOpen;
    
    if (menuOpen) {
        glfwSetWindowAttrib(window, GLFW_MOUSE_PASSTHROUGH, GLFW_FALSE);
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
        [NSApp activateIgnoringOtherApps:YES];
#pragma clang diagnostic pop
    } else {
        glfwSetWindowAttrib(window, GLFW_MOUSE_PASSTHROUGH, GLFW_TRUE);
        TargetTracker::RestoreFocus(targetAppName);
    }
}

void Overlay::Run(std::function<void(int width, int height)> renderCallback) {
    while (!glfwWindowShouldClose(window)) {
        glfwPollEvents();

        WindowState state = TargetTracker::GetState(targetAppName);
        
        if (state.isFound) {
            glfwSetWindowPos(window, state.x, state.y);
            glfwSetWindowSize(window, state.width, state.height);
            
            NSWindow* nswindow = glfwGetCocoaWindow(window);
            g_MetalLayer.contentsScale = nswindow.backingScaleFactor;

            int fb_width, fb_height;
            glfwGetFramebufferSize(window, &fb_width, &fb_height);
            g_MetalLayer.drawableSize = CGSizeMake(fb_width, fb_height);
        }

        @autoreleasepool {
            id<CAMetalDrawable> drawable = [g_MetalLayer nextDrawable];
            if (!drawable) continue;

            MTLRenderPassDescriptor* passDescriptor = [MTLRenderPassDescriptor renderPassDescriptor];
            passDescriptor.colorAttachments[0].texture = drawable.texture;
            passDescriptor.colorAttachments[0].clearColor = MTLClearColorMake(0, 0, 0, 0); 
            passDescriptor.colorAttachments[0].loadAction = MTLLoadActionClear;
            passDescriptor.colorAttachments[0].storeAction = MTLStoreActionStore;

            ImGui_ImplMetal_NewFrame(passDescriptor);
            ImGui_ImplGlfw_NewFrame();
            ImGui::NewFrame();

            if (state.isFocused || menuOpen) {
                renderCallback(state.width, state.height);
            }

            ImGui::Render();

            id<MTLCommandBuffer> commandBuffer = [g_CommandQueue commandBuffer];
            id<MTLRenderCommandEncoder> renderEncoder = [commandBuffer renderCommandEncoderWithDescriptor:passDescriptor];
            
            ImGui_ImplMetal_RenderDrawData(ImGui::GetDrawData(), commandBuffer, renderEncoder);
            
            [renderEncoder endEncoding];
            [commandBuffer presentDrawable:drawable];
            [commandBuffer commit];
        }
    }
}