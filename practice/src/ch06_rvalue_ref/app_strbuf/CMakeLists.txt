# =============================================================================
# app_strbuf —— 多文件示例（第6章 右值引用 / 移动语义）
#
# 单文件示例由 src/CMakeLists.txt 自动扫描，什么 CMake 都不用写；
# 只有"一个示例需要多个 .cpp / 需要自己的库"时才建 app_* 目录并写这个文件。
#
# 本文件演示的现代 CMake 用法：
#   - add_library(<name> OBJECT ...)：只编译不打包，对象文件按需复用
#   - target_sources(... FILE_SET headers ...)：头文件跟着目标走
#   - target_link_libraries(app PRIVATE obj_lib)：3.12+ 直接链 OBJECT 库，
#     对象文件与用法要求一起传递（比 $<TARGET_OBJECTS:...> 更省事）
#   - PRIVATE / PUBLIC include 目录：strbuf.hpp 是"内部头"，只有本目录可见
#   - target_compile_features(PRIVATE cxx_std_17)：单目标覆盖标准，且只影响自己
#   - set_target_properties(UNITY_BUILD ON)：把多个 .cpp 合并成一个编译单元，
#     减少重复解析头文件的成本；示例里故意打开，便于观察编译命令行变化
#   - 局部 add_test + PASS_REGULAR_EXPRESSION：示例自身即测试
# =============================================================================

# --- 内部实现库：strbuf.cpp 只编译一次 ---------------------------------------
add_library(strbuf_obj OBJECT
  strbuf.cpp)

set_target_properties(strbuf_obj PROPERTIES
  FOLDER "examples/ch06"
  POSITION_INDEPENDENT_CODE ON)

# strbuf.hpp 不属于安装/公开接口，用普通 include 目录（PRIVATE 语义）
target_include_directories(strbuf_obj PRIVATE
  "${CMAKE_CURRENT_SOURCE_DIR}")

target_compile_features(strbuf_obj PRIVATE cxx_std_17)
target_link_libraries(strbuf_obj PRIVATE practice::options)

# --- 可执行文件：链接 OBJECT 库，对象文件自动并入 --------------------------
add_executable(app_strbuf
  main.cpp)

target_link_libraries(app_strbuf PRIVATE
  strbuf_obj              # OBJECT 库：源码 + 用法要求一起传递
  practice::support       # 公共静态库
  practice::runtime)      # OBJECT 库（UTF-8 控制台）

set_target_properties(app_strbuf PROPERTIES
  FOLDER "examples/ch06"
  RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
  VS_DEBUGGER_WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}")

# Unity 构建：把目标里的多个 .cpp 合并进少数几个编译单元（-j1 效果的反面）
# 注意：只能在"头和实现互相不冲突"时用，本例安全。用 option 全局开关演示。
if(PRACTICE_UNITY_BUILD)
  set_target_properties(strbuf_obj PROPERTIES UNITY_BUILD ON UNITY_BUILD_MODE BATCH)
endif()

# 示例自身也可以是个测试：main 打印 "app_strbuf ok" 即算通过
add_test(NAME "run/app_strbuf" COMMAND app_strbuf)
set_tests_properties("run/app_strbuf" PROPERTIES
  TIMEOUT 60
  LABELS "examples;multi-file"
  PASS_REGULAR_EXPRESSION "app_strbuf ok")
