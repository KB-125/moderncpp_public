# =============================================================================
# src/ —— 参考示例区（由本工程预先写好，供对照学习）
#
# 一个 .cpp = 一个可执行目标 + 一个 CTest 用例，规则全在
# practice_glob_examples() 里（见 cmake/AddExample.cmake），这个文件只负责
# 声明"扫描哪个目录、目标名前缀、FOLDER 分组、CTest 标签"。
#
# 想写自己的代码不要改这里 —— 用旁边的 mine/ 目录（同样一行调用）。
#
# 两行代码背后的账（详见 AddExample.cmake 的注释）：
#   · 目录会被 GLOB_RECURSE 递归扫 *.cpp，每个文件建一个可执行目标；
#     目标名 = 源文件相对路径（去掉 .cpp，路径分隔符换成 _）；
#   · main.cpp 的文件名会被忽略，用目录名代替 —— 所以一个示例一个目录；
#   · 每个目标还会被注册成一条 CTest 用例（run/<目标名>），断言取自源码头部注释；
#   · app_*/CMakeLists.txt 会被单独 add_subdirectory()，用于多文件示例。
# =============================================================================

practice_glob_examples("${CMAKE_CURRENT_SOURCE_DIR}"
  PREFIX ""          # 参考示例不加前缀：ch06_rvalue_ref_ex01_move
  GROUP  "examples"  # 解决方案树里的分组
  LABEL  "examples") # ctest -L examples 只跑参考示例
