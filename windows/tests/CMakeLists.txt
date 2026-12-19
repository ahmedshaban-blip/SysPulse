cmake_minimum_required(VERSION 3.15)
project(overlay_compositor_test LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

add_executable(overlay_compositor_test overlay_compositor_test.cpp)
target_include_directories(overlay_compositor_test PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/../runner")
