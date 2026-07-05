#pragma once
#include <string>

struct WindowState {
    bool isFound = false;
    bool isFocused = false;
    int x = 0, y = 0, width = 0, height = 0;
};

class TargetTracker {
public:
    static bool IsTargetFocused(const std::string& targetAppName);
    static WindowState GetState(const std::string& targetAppName);
    static void RestoreFocus(const std::string& targetAppName);
};