# =============================================================================
# ProjectOptions.cmake —— 公共编译约定（现代 CMake 的"接口目标"用法）
#
# 教学要点：
#   1. add_library(<name> INTERFACE) 不产生任何二进制，只携带"用法要求"
#      (usage requirements)。谁 target_link_libraries 链接它，谁就继承
#      头文件目录 / 宏定义 / 编译选项，这是现代 CMake 取代 include_directories()
#      和 add_definitions() 的核心机制。
#   2. ALIAS 目标 practice::options 带命名空间前缀：外部引用时一眼能看出
#      "这是本工程的接口"，而且 ALIAS 不会被 install/export 误导出。
#   3. target_compile_options 里可以写生成器表达式 $<...>，它在"生成阶段"
#      才求值，所以能按配置(Debug/Release)、语言(CXX)、编译器 ID 精确筛选，
#      比手写 CMAKE_CXX_FLAGS_DEBUG 更安全（不会污染全局、不会漏掉新目标）。
#   4. 头文件目录一律用 $<BUILD_INTERFACE:...> 包起来表示"只在源码树内有效"，
#      安装后的路径用 $<INSTALL_INTERFACE:include>，两套路径互不干扰。
#
# 这里被 include() 进来（而不是 add_subdirectory），所以作用域就是顶层目录，
# 定义的 practice_options 目标对整个工程可见。
# =============================================================================

add_library(practice_options INTERFACE)
add_library(practice::options ALIAS practice_options)

# ---------------------------------------------------------------------------
# 语言标准
#
# 这里只声明"最低地板"，因为 compile feature 与目标的 CXX_STANDARD 属性
# 取"较高者"：如果这里写 cxx_std_23，那么任何示例都无法再降到 C++17/11，
# 单文件标记 `// std: c++17` 就失效了。真正的默认值由顶层
# CMAKE_CXX_STANDARD=23 提供（属性可被单个目标覆盖）。
# ---------------------------------------------------------------------------
target_compile_features(practice_options INTERFACE cxx_std_11)

# ---------------------------------------------------------------------------
# 头文件搜索路径：BUILD_INTERFACE / INSTALL_INTERFACE 成对出现
# ---------------------------------------------------------------------------
target_include_directories(practice_options INTERFACE
  $<BUILD_INTERFACE:${PROJECT_SOURCE_DIR}/include>
  $<INSTALL_INTERFACE:include>)

# ---------------------------------------------------------------------------
# 生成器表达式示例 1：按配置切换宏
#   PRACTICE_DEBUG_BUILD 在 Debug 下为 1，其它配置为 0，
#   示例代码里就能写 #if PRACTICE_DEBUG_BUILD 而不用编译器私有宏。
# ---------------------------------------------------------------------------
target_compile_definitions(practice_options INTERFACE
  $<$<CONFIG:Debug>:PRACTICE_DEBUG_BUILD=1>
  $<$<NOT:$<CONFIG:Debug>>:PRACTICE_DEBUG_BUILD=0>
  _CRT_SECURE_NO_WARNINGS
  NOMINMAX
  WIN32_LEAN_AND_MEAN)

# ---------------------------------------------------------------------------
# 编译器相关的选项
#
# 注意：clang-cl 会同时设置 MSVC=1 且 CMAKE_CXX_COMPILER_ID=Clang，
# 所以"前端是 cl.exe"和"前端是 clang-cl"必须分开判断——这类差异只能在
# 配置期用 if() 判断，生成器表达式做不到（genex 里拿不到 MSVC 变量）。
# ---------------------------------------------------------------------------
if(MSVC)
  target_compile_options(practice_options INTERFACE
    /utf-8                 # 源文件与执行字符集都用 UTF-8，中文注释/字符串不乱码
    /W4                    # 较高警告等级
    /permissive-           # 严格一致性模式
    /Zc:__cplusplus        # 让 __cplusplus 反映真实标准，否则永远是 199711
    /EHsc
    /GR)

  if(CMAKE_CXX_COMPILER_ID STREQUAL "Clang")
    # 去掉 Debug 默认带的 /RTC1（clang-cl 不支持，会刷 "argument unused" 噪音）
    if(CMAKE_CXX_FLAGS_DEBUG)
      string(REGEX REPLACE "/RTC[1c]" "" CMAKE_CXX_FLAGS_DEBUG "${CMAKE_CXX_FLAGS_DEBUG}")
    endif()
  else()
    target_compile_options(practice_options INTERFACE
      /Zc:preprocessor     # 符合标准的预处理器，__VA_OPT__ 才可用
      /Zc:ternary
      /diagnostics:caret)  # 错误位置用 caret 标出来
  endif()
else()
  target_compile_options(practice_options INTERFACE
    -Wall -Wextra -Wpedantic
    -finput-charset=UTF-8 -fexec-charset=UTF-8)
endif()

# ---------------------------------------------------------------------------
# 生成器表达式示例 2：按配置 + 语言设置优化级别
#   $<COMPILE_LANGUAGE:CXX> 让这套开关只作用于 C++ 编译，
#   $<CONFIG:...> 让 Debug/Release 各走各的，不需要再动 CMAKE_CXX_FLAGS_*。
# ---------------------------------------------------------------------------
target_compile_options(practice_options INTERFACE
  $<$<AND:$<COMPILE_LANGUAGE:CXX>,$<CONFIG:Debug>>:/Od>
  $<$<AND:$<COMPILE_LANGUAGE:CXX>,$<CONFIG:Release>>:/O2>)

# ---------------------------------------------------------------------------
# 可选：警告即错误（默认关闭，练习时被警告打断会很烦）
# 打开方式：cmake --preset clang-cl-debug -DPRACTICE_STRICT_WARNINGS=ON
# ---------------------------------------------------------------------------
if(PRACTICE_STRICT_WARNINGS)
  target_compile_options(practice_options INTERFACE
    $<$<COMPILE_LANGUAGE:CXX>:/WX>)
  message(STATUS "practice: strict warnings enabled (/WX)")
endif()

# ---------------------------------------------------------------------------
# 可选：把 clang-tidy 挂到编译流程上
#   CMAKE_CXX_CLANG_TIDY 是 CMake 内置钩子：设置后每次编译都会顺带跑 clang-tidy，
#   诊断直接进构建日志（VSCode 的"问题"面板也能看到）。
# ---------------------------------------------------------------------------
if(PRACTICE_ENABLE_CLANG_TIDY)
  find_program(PRACTICE_CLANG_TIDY_EXE NAMES clang-tidy clang-tidy.exe)
  if(PRACTICE_CLANG_TIDY_EXE)
    set(CMAKE_CXX_CLANG_TIDY "${PRACTICE_CLANG_TIDY_EXE};--quiet" CACHE STRING
        "clang-tidy 命令行（由 PRACTICE_ENABLE_CLANG_TIDY 控制）" FORCE)
    message(STATUS "practice: clang-tidy -> ${PRACTICE_CLANG_TIDY_EXE}")
  else()
    message(WARNING "practice: clang-tidy not found, PRACTICE_ENABLE_CLANG_TIDY ignored")
  endif()
endif()

# 在 IDE 的目标树里把这类元目标收进一个虚拟文件夹
set_property(TARGET practice_options PROPERTY FOLDER "meta")

# ---------------------------------------------------------------------------
# install / export：把 practice::options 登记进导出集合
#
# 现代 CMake 的约定是"谁定义目标，谁写 install(TARGETS ...)"，
# 顶层 cmake/Packaging.cmake 只负责 install(EXPORT ...) 与配置文件。
# 这里用同一个导出集合名 ModernCppPracticeTargets 把多个库汇总成一个
# ModernCppPracticeTargets.cmake，供 find_package 使用。
# ---------------------------------------------------------------------------
if(PRACTICE_ENABLE_INSTALL)
  include(GNUInstallDirs)
  install(TARGETS practice_options
          EXPORT ModernCppPracticeTargets
          INCLUDES DESTINATION ${CMAKE_INSTALL_INCLUDEDIR})
endif()
