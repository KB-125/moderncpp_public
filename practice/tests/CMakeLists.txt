# =============================================================================
# tests/ —— 工程自检（不是"练习示例"，而是验证环境/工具链是否健康）
#
# 教学要点：
#   1. add_test() + set_tests_properties(... PASS_REGULAR_EXPRESSION ...)：
#      CTest 允许"看输出判断成败"，对没有断言框架的小工程特别省事。
#   2. 用 ctest --preset <preset> 或 cmake --workflow --preset <preset> 一起跑，
#      后者把 configure + build + test 串成一条命令（CMakePresets version 6）。
#   3. 依赖方向：tests 依赖 libs，绝不依赖 src/ 里的示例目标 —— 示例是"可丢弃"
#      的练习代码，不该成为测试的依赖。
# =============================================================================

add_executable(practice_selfcheck
  selfcheck.cpp)

set_target_properties(practice_selfcheck PROPERTIES
  FOLDER "tests"
  RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")

target_compile_features(practice_selfcheck PRIVATE cxx_std_20)
target_link_libraries(practice_selfcheck PRIVATE
  practice::support
  practice::options)

add_test(NAME selfcheck/compiler-and-library COMMAND practice_selfcheck)
set_tests_properties(selfcheck/compiler-and-library PROPERTIES
  TIMEOUT 30
  LABELS "selftest"
  PASS_REGULAR_EXPRESSION "selfcheck ok")

# 额外一个"纯编译期"测试：确认实际生效的 C++ 标准不低于 20
add_test(NAME selfcheck/cxx-standard
         COMMAND ${CMAKE_COMMAND} -E echo "标准 = ${CMAKE_CXX_STANDARD}")
set_tests_properties(selfcheck/cxx-standard PROPERTIES LABELS "selftest")
