#pragma once
#include <string>
#include <functional>

struct GLFWwindow;

class Overlay {
public:
    Overlay(const std::string& targetAppName = ""); 
    ~Overlay();

    bool Init();
    void Run(std::function<void(int width, int height)> renderCallback);
    
    void ToggleMenu();
    bool IsMenuOpen() const { return menuOpen; }
    const std::string& GetTargetApp() const { return targetAppName; }

private:
    std::string targetAppName;
    bool menuOpen = false;
    GLFWwindow* window = nullptr;
};