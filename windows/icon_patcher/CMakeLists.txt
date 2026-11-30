cmake_minimum_required(VERSION 3.14)
project(bokrah_icon_patcher LANGUAGES CXX)

add_executable(bokrah_icon_patcher WIN32
  "main.cpp"
)

apply_standard_settings(bokrah_icon_patcher)

target_compile_definitions(bokrah_icon_patcher PRIVATE "NOMINMAX")
target_link_libraries(bokrah_icon_patcher PRIVATE "shell32.lib")
