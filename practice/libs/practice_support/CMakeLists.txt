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
# =============================================================================

add_library(practice_support STATIC
  src/support.cpp)

# 源码树内和外部都叫 practice::support（ALIAS 不会被导出，靠 EXPORT_NAME 对齐）
add_library(practice::support ALIAS practice_support)
set_target_properties(practice_support PROPERTIES
  EXPORT_NAME support
  FOLDER "libs")

# 这个库自己要求 C++20（用到了 <compare> 的三向比较类型）
target_compile_features(practice_support PUBLIC cxx_std_20)

# 文件集：头文件属于目标的一部分（自动加 include 路径 + 自动可安装）
target_sources(practice_support
  PUBLIC
    FILE_SET headers
    TYPE HEADERS
    BASE_DIRS include
    FILES
      include/practice/support.hpp)

# 与 FILE_SET 等价的显式写法，演示 BUILD_INTERFACE / INSTALL_INTERFACE 配对
target_include_directories(practice_support PUBLIC
  $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
  $<INSTALL_INTERFACE:include>)

# PUBLIC：链接 practice::support 的人自动继承 practice::options 的编译选项
target_link_libraries(practice_support PUBLIC practice::options)

# ---------------------------------------------------------------------------
# 能力探测结果 -> 编译宏
# PRACTICE_HAS_PRINT 由 cmake/CheckCompilerFeatures.cmake 里的
# check_cxx_source_compiles() 探测得到（缓存在 CMakeCache.txt），这里只把它
# 翻译成 0/1 宏。
#
# PUBLIC 而不是 PRIVATE：使用方（示例）也要用同一个值 ——
# practice::has_std_print() 是头文件里的 constexpr 函数，宏不传播就会和库的
# 实现不一致（库说"有 <print>"，调用方算出来却是 false）。
# ---------------------------------------------------------------------------
target_compile_definitions(practice_support PUBLIC
  PRACTICE_HAS_PRINT=${PRACTICE_HAS_PRINT_NUM}
  PRACTICE_HAS_FORMAT=${PRACTICE_HAS_FORMAT_NUM})

# ---------------------------------------------------------------------------
# 预编译头：编译这个库时先用它，源码里就不用再重复解析这些头
# ---------------------------------------------------------------------------
if(PRACTICE_ENABLE_PCH)
  target_precompile_headers(practice_support PRIVATE
    <cstdio>
    <string>
    <string_view>
    <compare>)
endif()

# ---------------------------------------------------------------------------
# install / export：静态库 + 头文件集一起装走
#   - EXPORT 把目标登记进 ModernCppPracticeTargets，导出后名字是
#     practice::support（NAMESPACE 在前缀，EXPORT_NAME 是 support）。
#   - FILE_SET headers 让 install 自动把 BASE_DIRS 映射到 include/，
#     不用手写 install(FILES ...)。
# ---------------------------------------------------------------------------
if(PRACTICE_ENABLE_INSTALL)
  include(GNUInstallDirs)
  install(TARGETS practice_support
          EXPORT ModernCppPracticeTargets
          RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
          ARCHIVE DESTINATION ${CMAKE_INSTALL_LIBDIR}
          LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
          FILE_SET headers DESTINATION ${CMAKE_INSTALL_INCLUDEDIR})
endif()
