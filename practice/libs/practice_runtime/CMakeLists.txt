# =============================================================================
# practice_runtime —— OBJECT 库
#
# 教学要点：
#   OBJECT 库只把 .obj 编译出来，不打包成 .lib/.a。使用方有两种写法：
#     A) add_executable(app ... $<TARGET_OBJECTS:practice_runtime>)   ← 老写法
#     B) target_link_libraries(app PRIVATE practice_runtime)          ← 现代写法
#   推荐 B：它会把对象文件"和"用法要求（include 目录、编译选项）一起传下去，
#   A 只传对象文件，include 路径还得自己补。
#
#   典型用途：一段"只编译一次、多个目标共用"的初始化代码（控制台 UTF-8 设置、
#   崩溃处理、日志初始化……）。
# =============================================================================

add_library(practice_runtime OBJECT
  src/console.cpp)

add_library(practice::runtime ALIAS practice_runtime)
set_target_properties(practice_runtime PROPERTIES
  EXPORT_NAME runtime
  FOLDER "libs")

target_compile_features(practice_runtime PUBLIC cxx_std_20)

target_sources(practice_runtime
  PUBLIC
    FILE_SET headers
    TYPE HEADERS
    BASE_DIRS include
    FILES
      include/practice/console.hpp)

target_include_directories(practice_runtime PUBLIC
  $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
  $<INSTALL_INTERFACE:include>)

target_link_libraries(practice_runtime PUBLIC practice::options)
