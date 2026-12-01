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
