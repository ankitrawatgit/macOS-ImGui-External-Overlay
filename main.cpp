#include "Overlay.h"
#include "imgui.h"

int main() {
    // Leave blank "" for Global Mode, or enter an app name like "Google Chrome"
    Overlay overlay(""); 

    if (!overlay.Init()) {
        return -1;
    }

    overlay.Run([&](int width, int height) {
        
        //DRAW BACKGROUND ELEMENTS (Lines, Circles, ESP, etc.)
        ImDrawList* drawList = ImGui::GetBackgroundDrawList();
        
        ImVec2 center = ImVec2(width / 2.0f, height / 2.0f);
        drawList->AddCircle(center, 50.0f, IM_COL32(0, 255, 0, 255), 0, 2.0f);

        //DRAW INTERACTIVE MENUS
        if (overlay.IsMenuOpen()) {
            ImGui::Begin("Overlay Settings");
            
            if (overlay.GetTargetApp().empty()) {
                ImGui::Text("Mode: GLOBAL (Full Screen)");
            } else {
                ImGui::Text("Mode: ATTACHED to %s", overlay.GetTargetApp().c_str());
            }
            
            ImGui::Text("Resolution: %d x %d", width, height);
            
            if (ImGui::Button("Test Button")) {
                
            }
            
            ImGui::End();
        }

    });

    return 0;
}