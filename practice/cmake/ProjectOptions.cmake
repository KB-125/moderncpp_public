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
# EXPORT_NAME：决定"导出/安装之后叫什么名字"
#
#   add_library 的真实名字 : practice_options   （工程内部带前缀，避免与使用方的
#                                               同名目标撞车，比如别人的 options）
#   ALIAS 名               : practice::options  （只在本源码树里有效）
#   EXPORT_NAME 属性       : options            （install(EXPORT ... NAMESPACE practice::)
#                                               之后拼成 practice::options）
#
# 名字经常被弄混，记住这条：**ALIAS 不会被 install/export 带走**，安装树里的名字
# 只由 EXPORT_NAME + NAMESPACE 决定。不写 EXPORT_NAME 会怎样？导出名会退化成
# practice::practice_options —— 源码里写 practice::options 的代码一进安装树就找不到
# 目标。所以 ALIAS 与 EXPORT_NAME 必须成对设计，两边才都是 practice::options。
# （本文件末尾的 install(TARGETS practice_options EXPORT ...) 就是靠这个属性对齐的。）
set_target_properties(practice_options PROPERTIES EXPORT_NAME options)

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
#
# 为什么必须用生成器表达式包着？因为同一个目标要活在两种世界里：
#   构建树：头文件在 <源码树>/include，路径是绝对路径，且只对"本工程编出来的
#           目标"有意义；
#   安装树：头文件被 install 到 <prefix>/include，若把源码树的绝对路径写进导出
#           文件，使用方机器上根本没有那个目录 —— CMake 会直接报错拒绝生成。
# $<BUILD_INTERFACE:...> 只写进"构建期"的用法要求；
# $<INSTALL_INTERFACE:...> 只写进 install(EXPORT) 生成的 Targets.cmake，
# 并且是相对 ${_IMPORT_PREFIX} 的路径（安装后由 CMake 自己拼成绝对路径）。
#
# 注：${PROJECT_SOURCE_DIR}/include 这个目录本工程目前并不存在（没有工程级的
# include/ 目录；真正的公共头放在各库自己的 include/practice/ 下，由该库用
# FILE_SET 或 target_include_directories 带出去）。
# BUILD_INTERFACE 里不存在的目录会被静默忽略，所以这里留着是为了演示"接口库
# 给公共头目录留位置"的常规写法；将来真加 include/ 目录，什么都不用改。
# 安装后会看到 Targets.cmake 里这个目标的 INTERFACE_INCLUDE_DIRECTORIES 出现
# **两次** ${_IMPORT_PREFIX}/include（本机实测）：
#   一次来自这里的 $<INSTALL_INTERFACE:include>；
#   另一次来自文件末尾 install(TARGETS ... INCLUDES DESTINATION include)。
# 重复无害（CMake 取用时会去重），但要知道第二个来源，否则会以为是写错了。
# 对比 libs/practice_support：那边重复的两条来自 FILE_SET 的 DESTINATION 与
# 这里的 INSTALL_INTERFACE，机制不同、效果一样。
# ---------------------------------------------------------------------------
target_include_directories(practice_options INTERFACE
  $<BUILD_INTERFACE:${PROJECT_SOURCE_DIR}/include>
  $<INSTALL_INTERFACE:include>)

# ---------------------------------------------------------------------------
# 机制：PRIVATE / PUBLIC / INTERFACE 三元组到底在传播什么
# ---------------------------------------------------------------------------
# 这三个关键字不是"访问权限"，而是"这条用法要求，谁需要它"：
#
#   ┌──────────────────┬──────────────┬──────────────┬──────────────┐
#   │ 写在哪个命令上    │ 自己编译时用  │ 传给链接我的人 │ 出现在导出文件 │
#   ├──────────────────┼──────────────┼──────────────┼──────────────┤
#   │ PRIVATE          │      ✓       │      ✗       │      ✗       │
#   │ PUBLIC           │      ✓       │      ✓       │      ✓       │
#   │ INTERFACE        │      ✗       │      ✓       │      ✓       │
#   └──────────────────┴──────────────┴──────────────┴──────────────┘
#
#   例：target_include_directories(lib PUBLIC include)
#       → 编译 lib 时 -I include；链接 lib 的人也会自动 -I include；
#         因为 PUBLIC，install(EXPORT) 时它进 INTERFACE_INCLUDE_DIRECTORIES。
#   而 target_include_directories(lib PRIVATE src)
#       → 只影响 lib 自己，使用方看不到（内部实现目录）。
#   INTERFACE 是给"自己没有源文件"的库用的：纯头文件库、纯开关库（本文件里的
#   practice::options 就是这种：它一个 .cpp 都没有，全部要求都靠 INTERFACE 传播）。
#
# 依赖传播是**传递闭包**的：A PUBLIC B、B PUBLIC C ⇒ 链接 A 的人自动拿到 C 的
# 整套要求。这也是"导出集合必须完整"的根源（A 的接口里写着 B，导出时 B 缺了，
# 使用方链接 A 就会指向一个不存在的目标）—— 详见 cmake/Packaging.cmake 第 3 节。
# ---------------------------------------------------------------------------
# 机制：生成器表达式（genex）的求值时机
#   $<...> 不是配置期展开的，它只是一个**占位字符串**被写进构建文件；真正求值
#   发生在 generate 阶段（甚至更晚，$<TARGET_FILE:...> 这类要等链接路径确定）。
#   三条推论：
#     1) if() 里不能判断 genex（那时它还是个字符串），只能判断 MSVC/编译器 ID 之类；
#     2) genex 可以引用"配置"（$<CONFIG:Debug>）、"语言"（$<COMPILE_LANGUAGE:CXX>）、
#        "目标属性"（$<TARGET_PROPERTY:...>）—— 这些在配置期根本不知道；
#     3) 写错嵌套括号不会立刻报错，而是在 generate 阶段抛
#        "Error evaluating generator expression"，排错时看构建文件比看 CMakeLists 快。
# ---------------------------------------------------------------------------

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
#   $<COMPILE_LANGUAGE:CXX> 让这套开关只作用于 C++ 编译（同目录将来若有 C
#   源文件或 CUDA/ASM，不会被这些开关波及）；
#   $<CONFIG:...> 让 Debug/Release 各走各的，不需要再动 CMAKE_CXX_FLAGS_*。
# 注意 /Od 与 /O2 是 MSVC 风格开关：本工程的默认工具链是 clang-cl，clang-cl
# 接受它们；若换成 GNU/Clang(GNU 前端)，这两个表达式会因为"未知选项"而失败，
# 那时应改成 -O0 / -O2（genex 无法按编译器切换，只能在外面用 if(MSVC) 分开）。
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
#
# 三个参数逐个说：
#   EXPORT ModernCppPracticeTargets
#       —— 登记进集合。这个名字必须与 libs/practice_support 和 Packaging.cmake
#          里的写法**逐字相同**，否则生成阶段会报
#          "requires target ... that is not in any export set"。
#   INCLUDES DESTINATION <dir>
#       —— 专门给 INTERFACE 库用的简写：等价于
#          target_include_directories(practice_options INTERFACE
#            $<INSTALL_INTERFACE:<dir>>)。
#          因为 INTERFACE 库没有产物可装（没有 ARCHIVE/LIBRARY/RUNTIME），
#          install(TARGETS) 对它唯一的实质作用就是"把用法要求写进导出文件"。
#          这也是上面 Targets.cmake 里 include 路径出现两次的第二个来源。
#   没有 FILE_SET headers / 没有 ARCHIVE 等 —— INTERFACE 库没有文件可装，
#      带头文件的是 practice_support 那一侧。
# 重要：本目标之所以必须被导出，不是因为"想装它"，而是因为
# practice_support 的 PUBLIC 依赖指向它（导出集合完整性约束，详见
# cmake/Packaging.cmake 第 3 节）。去掉这段 install，PRACTICE_ENABLE_INSTALL=ON
# 时整个配置会失败。
# ---------------------------------------------------------------------------
if(PRACTICE_ENABLE_INSTALL)
  include(GNUInstallDirs)
  install(TARGETS practice_options
          EXPORT ModernCppPracticeTargets
          INCLUDES DESTINATION ${CMAKE_INSTALL_INCLUDEDIR})
endif()
