# =============================================================================
# Packaging.cmake —— install / export / find_package 三件套
#
# 默认关闭（PRACTICE_INSTALL=OFF），因为它只在"想把 practice::support 当库
# 交给别人用"时才有意义。打开方式：
#     cmake --preset clang-cl-debug -DPRACTICE_ENABLE_INSTALL=ON
#     cmake --build --preset clang-cl-debug
#     cmake --install build/clang-cl-debug --prefix <安装目录>
# 然后用另一个工程 find_package(ModernCppPractice) 就能拿到 practice::support。
#
# 教学要点：
#   - install(TARGETS ... EXPORT <集合>) 把目标登记进一个"导出集合"，
#     install(EXPORT ...) 才会把它翻译成 XXXTargets.cmake 给 find_package 用。
#   - NAMESPACE practice:: 让导出后的目标叫 practice::support，与源码树里的
#     ALIAS 目标同名，用户代码不用区分"源码内/安装后"。
#   - EXPORT_NAME 属性决定导出后的名字（去掉内部的工程前缀）。
#   - FILE_SET headers 是 3.23+ 的"文件集"：头文件跟着目标定义走，
#     install 时一句话装到 include 下，不必手写 install(FILES ...)。
# =============================================================================

if(NOT PRACTICE_ENABLE_INSTALL)
  return()
endif()

include(GNUInstallDirs)
include(CMakePackageConfigHelpers)

# 注意这里没有 install(TARGETS ...)：现代 CMake 的惯例是"谁定义目标，谁写
# 它的 install 规则"，所以 practice::options / practice::support 的
# install(TARGETS ...) 分别写在 ProjectOptions.cmake 和 libs/practice_support/
# 里，它们通过同一个 EXPORT 集合名 ModernCppPracticeTargets 汇总到这里。
# 这样某个库不参与导出时，只需改它自己的目录，不会把顶层搞乱。

install(EXPORT ModernCppPracticeTargets
        FILE ModernCppPracticeTargets.cmake
        NAMESPACE practice::
        DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/ModernCppPractice)

# 版本文件：让 find_package(ModernCppPractice 0.2) 能做版本检查
write_basic_package_version_file(
  "${CMAKE_CURRENT_BINARY_DIR}/ModernCppPracticeConfigVersion.cmake"
  VERSION ${PROJECT_VERSION}
  COMPATIBILITY SameMajorVersion)

# Config 文件：真正被 find_package 读取的入口
configure_package_config_file(
  "${CMAKE_CURRENT_LIST_DIR}/ModernCppPracticeConfig.cmake.in"
  "${CMAKE_CURRENT_BINARY_DIR}/ModernCppPracticeConfig.cmake"
  INSTALL_DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/ModernCppPractice)

install(FILES
        "${CMAKE_CURRENT_BINARY_DIR}/ModernCppPracticeConfig.cmake"
        "${CMAKE_CURRENT_BINARY_DIR}/ModernCppPracticeConfigVersion.cmake"
        DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/ModernCppPractice)

message(STATUS "practice: install rules enabled (prefix=${CMAKE_INSTALL_PREFIX})")
