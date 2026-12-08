# =============================================================================
# practice_support —— 一个"教科书式的现代 CMake 库目标"
#
# 教学要点：
#   1. target_sources(... FILE_SET headers ...)：3.23+ 的"文件集"。它同时完成
#      三件事——把头文件登记到目标上、把 BASE_DIRS 自动加进 include 搜索路径、
#      让 install(TARGETS ... FILE_SET headers) 一句话装好头文件。
#   2. target_include_directories 用 PUBLIC + $<BUILD_INTERFACE:...>：
#      源码树里用绝对路径，安装后换成 $<INSTALL_INTERFACE:include>。
#   3. target_link_libraries(... PUBLIC practice::options)：
#      PUBLIC = "我编译时需要，链接我的人也需要"，编译选项和宏会继续向下游传播。
#   4. target_precompile_headers()：把常用标准头做成 PCH，明显加快重复编译。
#   5. EXPORT_NAME support：install(EXPORT ... NAMESPACE practice::) 之后
#      导出的名字就是 practice::support，与源码树里的 ALIAS 完全一致。
#
# 本文件是"库作者视角"的 install 教程：从 add_library 到 install(TARGETS ...)
# 一条完整链路。打包（生成 Config.cmake / Targets.cmake）在 cmake/Packaging.cmake，
# 两边用同一个导出集合名 ModernCppPracticeTargets 接上。
# =============================================================================

# ---------------------------------------------------------------------------
# 1. 定义库本体
# ---------------------------------------------------------------------------
# STATIC 决定了产物形态与下面的 install 分支：
#   STATIC  → Windows 产出 practice_support.lib（对应 install 的 ARCHIVE 类）
#             POSIX   产出 libpractice_support.a（同样是 ARCHIVE 类）
#   SHARED  → Windows 产出 .dll（RUNTIME 类）+ 导入库 .lib（ARCHIVE 类）
#             POSIX   产出 .so/.dylib（LIBRARY 类）
#   MODULE  → 只产出插件，永远不被链接（也是 LIBRARY 类）
# 这里把源文件直接写在 add_library() 里，而不是用 file(GLOB)：
# 库的源文件是"设计资产"，数量可控，逐个列出来才能让 CMake 精确追踪依赖。
# （GLOB 只适合示例那种"往目录里扔文件就该自动出现"的场景，见 AddExample.cmake。）
add_library(practice_support STATIC
  src/support.cpp)

# 源码树内和外部都叫 practice::support（ALIAS 不会被导出，靠 EXPORT_NAME 对齐）
# 两行必须成对理解：
#   ALIAS      → 只在本工程 configure 期间有效，让 target_link_libraries 能写
#                practice::support 这种"看起来像外部包"的名字；
#   EXPORT_NAME→ 只对 install(EXPORT)/export() 有效，决定安装树里的名字。
# ALIAS 不会被写进任何导出文件，所以缺了 EXPORT_NAME，安装后名字就会退化成
# practice::practice_support。命名策略：内部名带 project 前缀防撞车，
# 导出名短而稳定（这里就是 support），由 NAMESPACE practice:: 补全。
add_library(practice::support ALIAS practice_support)
set_target_properties(practice_support PROPERTIES
  EXPORT_NAME support
  # FOLDER 只影响 Visual Studio / Xcode 解决方案里的分组，对构建没有任何作用。
  # 生成的 IDE 工程会按 "meta"、"libs" 等折叠，找目标时不再是一长串平铺列表。
  FOLDER "libs")

# ---------------------------------------------------------------------------
# 2. 语言标准：PUBLIC 的传播语义
# ---------------------------------------------------------------------------
# 本库用到 <compare>／三向比较，需要 C++20。写 PUBLIC 表示"我用 C++20，
# 链接我的人至少也得按 C++20 编译"——否则使用方的 TU 里 support.hpp 无法解析。
# 注意这里用的是 compile *feature*（cxx_std_20）而非 CXX_STANDARD 属性：
#   · feature 是"需求"：CMake 会取整条依赖链上最高的那个需求，并翻译成
#     -std=c++20 / /std:c++20；调用方已经设了 C++23 就保持 23，不会降级；
#   · CXX_STANDARD 属性是"给这个目标单独设定"，不传播、也不参与依赖求解。
#     属性与 feature 同时存在时，实际生效的是二者中更高的标准。
target_compile_features(practice_support PUBLIC cxx_std_20)

# ---------------------------------------------------------------------------
# 3. FILE_SET：把头文件变成"目标的一部分"
# ---------------------------------------------------------------------------
# 传统写法是 install(FILES include/practice/support.hpp DESTINATION include/practice)，
# 缺点：头文件与目标脱钩 —— 加一个头就得改两处（target_include_directories + install）。
# FILE_SET（CMake 3.23+）把它们绑在一起：
#   PUBLIC      —— 这个文件集是"用法要求"的一部分：会传播给链接本目标的人，
#                  也只有 PUBLIC/INTERFACE 文件集才允许被 install(TARGETS ... FILE_SET) 安装；
#                  PRIVATE 文件集只能参与构建，install 时会报错。
#   TYPE HEADERS—— 类型声明。HEADERS 有特殊待遇：会被当作"可安装的头文件集"处理。
#   BASE_DIRS   —— 文件集的"根"。CMake 自动把每个 BASE_DIR 加进
#                  INTERFACE_INCLUDE_DIRECTORIES（构建期是绝对路径，安装期由下面的
#                  install(... FILE_SET headers DESTINATION ...) 换算成安装路径）。
#                  这就是为什么 FILE_SET 存在时，理论上不写 target_include_directories
#                  也能 #include <practice/support.hpp>。
#   FILES       —— 相对路径以 BASE_DIRS 为基准解析（这里 include/ 是当前目录下的
#                  include/，所以文件实际是 libs/practice_support/include/practice/support.hpp）。
# 3.23 之前没有 FILE_SET，这几行等价的手工写法是三处：登记源文件、
# target_include_directories、install(FILES ...)。项目 cmake_minimum_required 是
# 3.25，可以放心用。
target_sources(practice_support
  PUBLIC
    FILE_SET headers
    TYPE HEADERS
    BASE_DIRS include
    FILES
      include/practice/support.hpp)

# 与 FILE_SET 等价的显式写法，演示 BUILD_INTERFACE / INSTALL_INTERFACE 配对
# 既然 FILE_SET 已经自动加了 include 路径，这里为什么还要写？两个原因：
#   1) 教学：这是最经典、最不容易踩坑的写法，读者在自己的工程里可能还没用上 3.23；
#   2) 保险：BUILD_INTERFACE 显式给出源码树里的绝对路径；INSTALL_INTERFACE 给出
#      安装树里的**相对**路径。install(EXPORT) 时，落在 BUILD_INTERFACE 里的绝对
#      路径会被丢弃（否则使用方机器上根本不存在该目录，生成阶段直接报错），
#      只剩 include 这一条，由 ${_IMPORT_PREFIX} 前缀拼成 <prefix>/include。
# 代价是生成的 Targets.cmake 里 include 路径出现两次（FILE_SET 的 DESTINATION
# 也贡献一条），重复无害，CMake 取用时会去重。
# PUBLIC 与 FILE_SET 的 PUBLIC 是两套机制、同一个目的：都表示"链接我的人要能
# 找到这些头"，所以两处写 PUBLIC 是对齐的。
target_include_directories(practice_support PUBLIC
  $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
  $<INSTALL_INTERFACE:include>)

# PUBLIC：链接 practice::support 的人自动继承 practice::options 的编译选项
# 这就是 cmake/ProjectOptions.cmake 里那个 INTERFACE 库的存在意义：
# 选项只在 options 里写一遍，凡是 PUBLIC 链接了它（或链接了 support）的目标，
# 都会自动拿到 /W4、-Wall、PRACTICE_DEBUG_BUILD=1 等一整套设置。
# 反过来说：这条 PUBLIC 依赖也把 practice::options 拖进了导出集合，Packaging.cmake
# 里那条约定的"同集合"报错，就是被这一行触发的。
target_link_libraries(practice_support PUBLIC practice::options)

# ---------------------------------------------------------------------------
# 4. 能力探测结果 -> 编译宏
# PRACTICE_HAS_PRINT 由 cmake/CheckCompilerFeatures.cmake 里的
# check_cxx_source_compiles() 探测得到（缓存在 CMakeCache.txt），这里只把它
# 翻译成 0/1 宏。
#
# PUBLIC 而不是 PRIVATE：使用方（示例）也要用同一个值 ——
# practice::has_std_print() 是头文件里的 constexpr 函数，宏不传播就会和库的
# 实现不一致（库说"有 <print>"，调用方算出来却是 false）。
# 顺带一个 install 相关的点：宏值会被写进 Targets.cmake 的
# INTERFACE_COMPILE_DEFINITIONS，所以**安装到别的机器上之后，宏值仍然是配置
# 这台机器时探测出来的结果**。也就是说，预编译好的二进制包隐含"编译器能力快照"，
# 换编译器就要重新配置、重新安装，不能指望它自动适应。
# ---------------------------------------------------------------------------
target_compile_definitions(practice_support PUBLIC
  PRACTICE_HAS_PRINT=${PRACTICE_HAS_PRINT_NUM}
  PRACTICE_HAS_FORMAT=${PRACTICE_HAS_FORMAT_NUM})

# ---------------------------------------------------------------------------
# 5. 预编译头：编译这个库时先用它，源码里就不用再重复解析这些头
# ---------------------------------------------------------------------------
# PRIVATE 的含义：PCH 只是"我自己编译时的加速手段"，不构成对使用方的要求 ——
# 使用方不需要、也不应该被迫使用这几个头。
# 用尖括号写系统头（而不是 "xxx.h"）是官方推荐形式：PCH 会按编译器的系统头
# 处理，不产生额外的文件依赖追踪。代价是必须写全 <cstdio> 这种带 c 前缀的名字。
if(PRACTICE_ENABLE_PCH)
  target_precompile_headers(practice_support PRIVATE
    <cstdio>
    <string>
    <string_view>
    <compare>)
endif()

# ---------------------------------------------------------------------------
# 6. install / export：静态库 + 头文件集一起装走
# ---------------------------------------------------------------------------
# 这段只有在 PRACTICE_ENABLE_INSTALL=ON 时才存在 —— 默认关闭，因为"能不能被
# 别人 find_package"对一个练习工程不是必需能力（详见 cmake/Packaging.cmake）。
#
# install(TARGETS ...) 的四个 DESTINATION 参数不是"四个都要用"，而是
# "按产物类型分流"，CMake 只会用到与当前目标类型匹配的那一个：
#   RUNTIME → Windows 的 .dll、所有平台的 .exe（本目标没有，永远不触发）
#   ARCHIVE → Windows 的 .lib（**静态库和导入库都走这里**，本目标就是这条）
#             POSIX 的 .a
#   LIBRARY → POSIX 的 .so/.dylib（本目标没有，永远不触发）
#   FILE_SET headers → 头文件集，把 BASE_DIRS 下的文件按相对结构铺到 include/
# 一次写全的好处：将来把 STATIC 改成 SHARED，这段一个字都不用改。
# 三个 DESTINATION 变量来自 GNUInstallDirs（所以上面要 include 它）：
#   CMAKE_INSTALL_LIBDIR=lib、CMAKE_INSTALL_BINDIR=bin、CMAKE_INSTALL_INCLUDEDIR=include
# 都是相对前缀的相对路径，真实路径在 install 时才由 --prefix 拼出来。
#
# EXPORT ModernCppPracticeTargets：把本目标"登记"进导出集合。真正的翻译工作
# 在 cmake/Packaging.cmake 的 install(EXPORT ...) 里完成 —— 那里才决定集合名、
# 命名空间、输出文件名。本目标因此必须出现在同一个集合里，否则
# "practice::support 的 PUBLIC 依赖 practice::options 不在集合中"会让生成阶段失败。
#
# 小知识：install(TARGETS) 只能装**本工程定义**的目标。IMPORTED 目标装不了
# （没有产物可装），示例/测试这类可执行目标我们也不装 —— 安装树里只有库。
if(PRACTICE_ENABLE_INSTALL)
  include(GNUInstallDirs)
  install(TARGETS practice_support
          EXPORT ModernCppPracticeTargets
          RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
          ARCHIVE DESTINATION ${CMAKE_INSTALL_LIBDIR}
          LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
          FILE_SET headers DESTINATION ${CMAKE_INSTALL_INCLUDEDIR})
endif()
