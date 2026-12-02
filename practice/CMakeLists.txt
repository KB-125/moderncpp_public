# =============================================================================
# 《现代C++语言核心特性解析》(谢丙堃) 配套练习工程
#
# 设计目标：在 src/ 下丢一个 .cpp 就得到一个独立可执行文件 + 一个 CTest 用例，
#           不写任何 CMake 代码；需要多文件时再用 app_* 子目录显式声明。
#
# 本文件是"现代 CMake 语法示例"，阅读顺序建议：
#   1. 本文件顶部的版本范围 / project() / option() / add_subdirectory()
#   2. cmake/ProjectOptions.cmake   接口目标 + 生成器表达式
#   3. cmake/AddExample.cmake       函数式目标生成 + 注释驱动元数据 + add_test
#   4. cmake/CheckCompilerFeatures.cmake   try_compile 能力探测
#   5. cmake/Packaging.cmake        install / export / find_package
#   6. cmake/PracticeSummary.cmake  cmake_language(DEFER) 收尾汇总
# =============================================================================

# 版本范围：
#   下界 3.25 = 本工程用到的最新命令（cmake_language(DEFER)、FILE_SET 之前的
#               兜底），低于它会直接报错；
#   上界 4.3  = 已在该策略集下验证过。CMake 4.x 用 CMakePolicyVersion 决定行为，
#               写上界比"只写下界"更能表达"我在哪个版本上调过"。
cmake_minimum_required(VERSION 3.25...4.3)

project(ModernCppPractice
        VERSION 0.2.0
        DESCRIPTION "Practice sandbox for Modern C++ (Xie Bingkun)"
        HOMEPAGE_URL "https://github.com/"
        LANGUAGES CXX)

# ---------------------------------------------------------------------------
# 工程级选项（option() 会生成同名 BOOL cache 变量，cmake -D 或 preset 都能改）
# ---------------------------------------------------------------------------
option(PRACTICE_BUILD_EXAMPLES     "构建 src/ 下的参考示例目标"              ON)
option(PRACTICE_BUILD_MINE         "构建 mine/ 下自己写的练习目标"           ON)
option(PRACTICE_ENABLE_PCH         "为 practice_support 生成预编译头"        ON)
option(PRACTICE_UNITY_BUILD        "多文件示例启用 Unity 构建（合并编译单元）" OFF)
option(PRACTICE_STRICT_WARNINGS    "警告即错误（/WX）"                      OFF)
option(PRACTICE_ENABLE_CLANG_TIDY  "编译时顺带运行 clang-tidy"              OFF)
option(PRACTICE_ENABLE_INSTALL     "生成 install/export/find_package 规则"   OFF)

# ---------------------------------------------------------------------------
# 全局默认值
#   标准：C++23（单个示例可用 `// std: c++17` 降级，见 AddExample.cmake）
#   说明：这里用 CMAKE_CXX_STANDARD 而不是 target_compile_features，
#         因为 compile feature 与目标属性取"较高者"，用属性才能被单文件覆盖。
# ---------------------------------------------------------------------------
set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# 所有可执行文件统一输出到 build/<preset>/bin
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")

# 给 clangd / cpptools 用的编译数据库（Ninja / Makefile 生成器才支持）
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

# ---------------------------------------------------------------------------
# 自己写的模块目录加入 CMAKE_MODULE_PATH（之后 include(Xxx) 就能找到）
# 现代写法更推荐直接 include(cmake/Xxx.cmake) 的相对路径，这里两种都演示。
# ---------------------------------------------------------------------------
list(APPEND CMAKE_MODULE_PATH "${CMAKE_CURRENT_SOURCE_DIR}/cmake")

# CTest：定义 enable_testing()，并顺带提供 BUILD_TESTING 这个标准开关
include(CTest)
# CMake 自带的调试帮手：cmake_print_variables / cmake_print_properties
include(CMakePrintHelpers)

include(ProjectOptions)          # practice::options 接口目标
include(AddExample)              # practice_add_example()
include(CheckCompilerFeatures)   # try_compile 能力探测 -> PRACTICE_HAS_PRINT
include(PracticeSummary)         # 汇总函数（由下面的 DEFER 调用）

# ---------------------------------------------------------------------------
# 目标树：libs（可复用库）-> src（示例）-> tests（自检）
# ---------------------------------------------------------------------------
add_subdirectory(libs)

# install/export 规则必须在库目标定义之后才能引用它们，
# 所以 Packaging 放在 add_subdirectory(libs) 之后 include（顺序即依赖）。
include(Packaging)               # 默认 return()，只有 PRACTICE_ENABLE_INSTALL=ON 才生效

if(PRACTICE_BUILD_EXAMPLES)
  add_subdirectory(src)
endif()

# mine/ 是你的练习区：同样的扫描规则，目标名加 mine_ 前缀，
# 与 src/ 参考示例互不干扰（详见 mine/README.md）
if(PRACTICE_BUILD_MINE)
  add_subdirectory(mine)
endif()

if(BUILD_TESTING)
  add_subdirectory(tests)
endif()

# ---------------------------------------------------------------------------
# 收尾：cmake_language(DEFER CALL ...) 把调用推迟到"当前目录处理完毕之后"，
# 所以下面这行虽然写在这里，实际执行时 src/ 下的示例已经全部注册完了。
# 这就是现代 CMake 取代"把汇总函数调用手工放在文件最后一行"的做法。
# ---------------------------------------------------------------------------
cmake_language(DEFER CALL practice_print_capabilities)
cmake_language(DEFER CALL practice_print_summary)
