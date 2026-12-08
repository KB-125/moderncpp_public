# =============================================================================
# CheckCompilerFeatures.cmake —— 配置阶段的编译器能力探测
#
# 教学要点：
#   1. check_cxx_source_compiles() 属于 try_compile() 家族：它在 configure 阶段
#      真的调用一次编译器去编译一段代码，能编过就把结果写进 CMakeCache
#      （形如 PRACTICE_HAS_PRINT:INTERNAL=1）。第二次 configure 直接命中缓存，
#      不会重复付出编译时间。
#   2. 探测结果可以直接变成编译宏 / 条件编译，这就是"同一份源码适配不同编译器"
#      的标准做法（比写一堆 #ifdef _MSC_VER 更可靠）。
#   3. [[]] 是 CMake 的"括号参数"(bracket argument)：内容不做变量展开、
#      不需要转义反斜杠和引号，非常适合塞一段 C++ 源码。
#   4. 本文件是被 include() 进来的，不是 include_guard 的模块，也不要用
#      set(... PARENT_SCOPE) —— 顶层目录下 include 时没有"父作用域"，
#      PARENT_SCOPE 会触发 "current scope has no parent" 的开发警告。
#      普通 set() 就落在顶层目录作用域，之后 add_subdirectory() 的子目录都能读到。
# =============================================================================

# ---------------------------------------------------------------------------
# 机制：try_compile 家族在 configure 阶段到底做了什么
# ---------------------------------------------------------------------------
# check_cxx_source_compiles(CODE VAR) 不是一个"查表"函数 —— 它真的会跑编译器：
#
#   1) 在 <build>/CMakeFiles/CMakeScratch/TryCompile-xxxx/ 下临时生成一个极小的
#      工程（CMakeLists.txt + 被测源码），用**当前工具链、当前生成器、当前
#      CMAKE_CXX_FLAGS/CMAKE_CXX_STANDARD** 去配置并编译链接它；
#   2) 编过 → VAR=1；编不过 → VAR 为空串（不是 0，所以判断要写 if("${VAR}")）；
#   3) 结果写进 CMakeCache（INTERNAL 类型），**第二次 configure 直接命中缓存**，
#      不再付出编译时间。
#
# 由此带来两个必须知道的后果：
#   · 缓存会骗人。改了编译器、改了 CMAKE_CXX_FLAGS、升级了标准库，探测结果不会
#     自动失效 —— 因为缓存里已经有值。要重测就清缓存键：
#        cmake -U "PRACTICE_HAS_*" ...
#     这是"我明明加了 -std=c++23 还是说没有 <print>"这类问题的根源。
#   · try_compile 只保证"能编能链"，不保证"能跑"；需要运行时行为用
#     check_cxx_source_runs，而它在交叉编译下不可用（产物无法在本机执行）。
#
# 想亲眼看临时工程长什么样：configure 时加 --debug-trycompile，CMake 会保留
# TryCompile-* 目录并打印路径。3.26+ 还会把每次探测的完整日志写进
# <build>/CMakeFiles/CMakeConfigureLog.yaml，翻它比翻屏滚日志省事。
# ---------------------------------------------------------------------------

option(PRACTICE_CHECK_COMPILER_FEATURES "配置阶段探测编译器能力（结果缓存在 CMakeCache）" ON)

# include() 的脚本里可以用 return() 提前退出，比把整段包进 if() 更好读
if(NOT PRACTICE_CHECK_COMPILER_FEATURES)
  return()
endif()

include(CheckCXXSourceCompiles)
include(CMakePushCheckState)

# CMakePushCheckState：保存/恢复 CMAKE_REQUIRED_* 这一组变量，避免探测污染全局
cmake_push_check_state(RESET)

# 探测 1：C++23 的 <print>（MSVC 19.4x / libstdc++ 14 / libc++ 18 起才有）
check_cxx_source_compiles([[
#include <print>
int main() {
  std::println("{}", 42);
}
]] PRACTICE_HAS_PRINT)

# 探测 2：C++20 的 <format>（比 <print> 普及早很多）
check_cxx_source_compiles([[
#include <format>
#include <string>
int main() {
  return static_cast<int>(std::format("{}", 42).size());
}
]] PRACTICE_HAS_FORMAT)

cmake_pop_check_state()

# 把探测结果翻成 0/1，方便直接当宏用（探测失败时缓存值就是空字符串）。
# 注意 if("${...}") 要带引号：不加引号时空值会让 if() 变成无参数调用而报错。
foreach(_name IN ITEMS PRACTICE_HAS_PRINT PRACTICE_HAS_FORMAT)
  if("${${_name}}")
    set(${_name}_NUM 1)
  else()
    set(${_name}_NUM 0)
  endif()
endforeach()

# 汇总给 PracticeSummary.cmake / 日志看
set(PRACTICE_CAPABILITIES
    "print=${PRACTICE_HAS_PRINT_NUM}"
    "format=${PRACTICE_HAS_FORMAT_NUM}")
