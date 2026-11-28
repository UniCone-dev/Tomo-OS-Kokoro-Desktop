# Copyright (c) 2026 UniCone-dev <https://github.com/UniCone-dev>
# SPDX-License-Identifier: MIT
cmake_minimum_required(VERSION 3.16)
project(TomoSoft VERSION 1.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)
if(NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE Release)
endif()

find_package(Qt6 6.2 REQUIRED COMPONENTS Widgets)

# Output both artefacts straight into the build directory (install.sh picks them up from there).
set(CMAKE_LIBRARY_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR})
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR})

add_library(tomosoft MODULE src/Plugin.cpp src/TomoSoftStyle.cpp src/TomoConfig.cpp src/TomoSoftStyle.h src/TomoConfig.h src/BoxBlur.h)
set_target_properties(tomosoft PROPERTIES PREFIX "" OUTPUT_NAME "tomosoft")
target_link_libraries(tomosoft PRIVATE Qt6::Widgets)

add_executable(tomosoft-settings src/SettingsMain.cpp src/TomoConfig.cpp src/TomoConfig.h)
target_link_libraries(tomosoft-settings PRIVATE Qt6::Widgets)

# Optional standard install (install.sh does its own tracked copy instead)
set(TOMOSOFT_PLUGIN_DIR "lib/qt6/plugins" CACHE STRING "Qt plugin directory below the install prefix")
install(TARGETS tomosoft LIBRARY DESTINATION ${TOMOSOFT_PLUGIN_DIR}/styles)
install(TARGETS tomosoft-settings RUNTIME DESTINATION bin)
install(FILES tomosoft-settings.desktop DESTINATION share/applications)
