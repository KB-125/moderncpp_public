# =============================================================================
# src/ —— 示例区：一个 .cpp = 一个可执行目标 + 一个 CTest 用例
#
# 教学要点：
#   1. file(GLOB_RECURSE ... CONFIGURE_DEPENDS)：新增/删除/重命名 .cpp 时，
#      下次构建会自动重新扫描，不用手动 reconfigure。加 CONFIGURE_DEPENDS
#      是关键，否则新文件要等下次 configure 才被发现。
#   2. list(FILTER ... EXCLUDE REGEX ...)：把 app_* 多文件示例目录排除掉，
#      它们由各自的 CMakeLists.txt 负责（见文件下半部分）。
#   3. list(SORT)：让遍历顺序稳定，构建日志和 cmake_print 输出可复现。
#   4. 整个 for 循环体只有一行 —— 把所有"魔法"收进 practice_add_example()，
#      让这里保持声明式；这是大规模工程的常见分层。
# =============================================================================

file(GLOB_RECURSE _practice_sources CONFIGURE_DEPENDS
     "${CMAKE_CURRENT_SOURCE_DIR}/*.cpp")

# app_* 目录留给"多文件示例"，不参与单文件自动扫描
list(FILTER _practice_sources EXCLUDE REGEX "/app_[^/]+/")
list(SORT _practice_sources)

foreach(_src IN LISTS _practice_sources)
  practice_add_example("${_src}"
    LIBS practice::support        # 静态库：println / to_text / enable_utf8_console
         practice_runtime)        # OBJECT 库：UTF-8 控制台 RAII
endforeach()

# ---------------------------------------------------------------------------
# 多文件示例：src/**/app_*/CMakeLists.txt
# 这类示例自己的构建设置写在各自的 CMakeLists.txt 里，这里只负责 add_subdirectory。
# 用 GLOB 找目录 + CONFIGURE_DEPENDS，同样做到"新建目录不用改这个文件"。
# ---------------------------------------------------------------------------
file(GLOB_RECURSE _practice_multi_apps CONFIGURE_DEPENDS
     RELATIVE "${CMAKE_CURRENT_SOURCE_DIR}"
     "${CMAKE_CURRENT_SOURCE_DIR}/*/app_*/CMakeLists.txt")
list(SORT _practice_multi_apps)

foreach(_app_cmake IN LISTS _practice_multi_apps)
  get_filename_component(_app_dir "${_app_cmake}" DIRECTORY)
  message(STATUS "practice: 发现多文件示例 src/${_app_dir}")
  add_subdirectory("${_app_dir}")
endforeach()
