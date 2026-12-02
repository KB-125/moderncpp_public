# =============================================================================
# mine/ —— 你的练习区（与 src/ 的参考示例互不干扰）
#
# 规则与 src/ 完全一样，只有三个差异，全是"命名空间"上的：
#   PREFIX mine_   目标名 -> mine_ch06_rvalue_ref_ex01_move（状态栏敲 mine_ 只看自己的）
#   GROUP  mine    FOLDER -> mine/ch06_rvalue_ref（解决方案树里单独一组）
#   LABEL  mine    ctest  -> ctest -L mine 只跑自己的示例
#
# 加文件不需要改这个文件：在任意章节目录下新建 .cpp 即可（CONFIGURE_DEPENDS
# 会在下次构建时自动重新扫描）。
#
# 关掉它的两种方式：
#   -DPRACTICE_BUILD_MINE=OFF     只编译 src/ 的参考示例
#   -DPRACTICE_BUILD_EXAMPLES=OFF 只编译 mine/，参考示例不进构建（迭代更快）
# =============================================================================

if(NOT PRACTICE_BUILD_MINE)
  message(STATUS "practice: PRACTICE_BUILD_MINE=OFF，跳过 mine/")
  return()
endif()

practice_glob_examples("${CMAKE_CURRENT_SOURCE_DIR}"
  PREFIX "mine_"
  GROUP  "mine"
  LABEL  "mine")
