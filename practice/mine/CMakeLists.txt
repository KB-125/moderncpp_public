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
#
# 为什么 PREFIX 是必要的、而不只是"好看"：
#   practice_glob_examples() 里的目标名来自"源文件相对本目录的路径"。
#   如果 mine/ 和 src/ 下出现同相对路径的文件（例如都叫
#   ch06_rvalue_ref/ex01_move.cpp —— 复制一份参考示例来改写，是最常见的玩法），
#   没有前缀时两个目标会重名，add_executable 直接报
#   "add_executable cannot create target ... because another target with the
#    same name already exists"。
#   加上 mine_ 前缀后，两侧各自独立，随便复制、随便改名都不冲突。
#   同样的道理，GROUP/LABEL 让两批目标在 IDE 树里分到不同文件夹、在 ctest 里
#   能用 -L mine / -L examples 选择性运行。
#
# 另外两个与本文件相关的 install 事实：
#   · mine/ 与 src/ 里的目标都**不进安装树**（install(TARGETS) 只出现在 libs/
#     与 cmake/ProjectOptions.cmake 里），所以练习代码装不出去，也不用担心示例名
#     和安装目标重名；
#   · 本目录在 PRACTICE_BUILD_MINE=OFF 时整段 return()，连 glob 都不会发生 ——
#     少扫一遍目录，configure 略快。

if(NOT PRACTICE_BUILD_MINE)
  # 顶层的 add_subdirectory(mine) 是无条件调用的，开关在这里生效。
  # return() 只结束**本文件**的处理（等价于"这个子目录什么都没定义"），
  # 不会中断整个 configure，后面的 add_subdirectory(tests) 照常执行。
  message(STATUS "practice: PRACTICE_BUILD_MINE=OFF，跳过 mine/")
  return()
endif()

practice_glob_examples("${CMAKE_CURRENT_SOURCE_DIR}"
  PREFIX "mine_"     # 目标名/CTest 名的命名空间，见上
  GROUP  "mine"      # FOLDER 前缀
  LABEL  "mine")     # CTest 标签：ctest -L mine
