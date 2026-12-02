# =============================================================================
# src/ —— 参考示例区（由本工程预先写好，供对照学习）
#
# 一个 .cpp = 一个可执行目标 + 一个 CTest 用例，规则全在
# practice_glob_examples() 里（见 cmake/AddExample.cmake），这个文件只负责
# 声明"扫描哪个目录、目标名前缀、FOLDER 分组、CTest 标签"。
#
# 想写自己的代码不要改这里 —— 用旁边的 mine/ 目录（同样一行调用）。
# =============================================================================

practice_glob_examples("${CMAKE_CURRENT_SOURCE_DIR}"
  PREFIX ""          # 参考示例不加前缀：ch06_rvalue_ref_ex01_move
  GROUP  "examples"  # 解决方案树里的分组
  LABEL  "examples") # ctest -L examples 只跑参考示例
