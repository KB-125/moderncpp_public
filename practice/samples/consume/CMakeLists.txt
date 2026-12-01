cmake_minimum_required(VERSION 3.25...4.3)
project(ConsumePractice LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# 安装树里的 ModernCppPracticeConfig.cmake 会被自动找到（靠 CMAKE_PREFIX_PATH）
find_package(ModernCppPractice 0.2 REQUIRED)  # 靠 -DCMAKE_PREFIX_PATH=<安装目录> 找到

add_executable(consume main.cpp)
target_link_libraries(consume PRIVATE practice::support)
