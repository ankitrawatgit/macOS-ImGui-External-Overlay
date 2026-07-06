cmake_minimum_required(VERSION 3.14)
project(GlfwOverlay VERSION 1.0 LANGUAGES CXX OBJCXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_OBJCXX_FLAGS "${CMAKE_OBJCXX_FLAGS} -fobjc-arc")

# Fetch GLFW 3.4
include(FetchContent)
FetchContent_Declare(
    glfw
    GIT_REPOSITORY https://github.com/glfw/glfw.git
    GIT_TAG 3.4
)
set(GLFW_BUILD_DOCS OFF CACHE BOOL "" FORCE)
set(GLFW_BUILD_TESTS OFF CACHE BOOL "" FORCE)
set(GLFW_BUILD_EXAMPLES OFF CACHE BOOL "" FORCE)
FetchContent_MakeAvailable(glfw)

# Fetch ImGui
FetchContent_Declare(
    imgui
    GIT_REPOSITORY https://github.com/ocornut/imgui.git
    GIT_TAG master 
)
FetchContent_MakeAvailable(imgui)

set(IMGUI_DIR ${imgui_SOURCE_DIR})
add_library(imgui_lib STATIC
    ${IMGUI_DIR}/imgui.cpp
    ${IMGUI_DIR}/imgui_draw.cpp
    ${IMGUI_DIR}/imgui_demo.cpp
    ${IMGUI_DIR}/imgui_tables.cpp
    ${IMGUI_DIR}/imgui_widgets.cpp
    ${IMGUI_DIR}/backends/imgui_impl_glfw.cpp
    ${IMGUI_DIR}/backends/imgui_impl_metal.mm 
)

target_include_directories(imgui_lib PUBLIC
    ${IMGUI_DIR}
    ${IMGUI_DIR}/backends
)

# NOTE: Linking Metal and QuartzCore
find_library(COCOA_LIB Cocoa)
find_library(METAL_LIB Metal)
find_library(QUARTZ_LIB QuartzCore)
find_library(APP_SERVICES_LIB ApplicationServices)

target_link_libraries(imgui_lib PUBLIC
    ${COCOA_LIB} ${METAL_LIB} ${QUARTZ_LIB} ${APP_SERVICES_LIB} glfw
)

# Compile Application
add_executable(GlfwOverlayApp 
    main.cpp 
    Overlay.mm 
    TargetTracker.mm
)
target_link_libraries(GlfwOverlayApp PRIVATE imgui_lib)