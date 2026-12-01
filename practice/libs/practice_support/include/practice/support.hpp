// =============================================================================
// practice/support.hpp —— 示例程序共用的小工具
//
// 这个头文件存在的意义：让"库目标"有真实内容，从而能演示
//   - FILE_SET headers / BUILD_INTERFACE 与 INSTALL_INTERFACE
//   - PUBLIC 依赖传播（示例只要链接 practice::support 就自动拿到 /utf-8 等选项）
//   - 能力探测宏（PRACTICE_HAS_PRINT）如何影响库的实现而不污染使用方
// 只放 inline 友好的小函数，示例里用起来零成本。
// =============================================================================
#pragma once

#include <compare>
#include <string>
#include <string_view>

namespace practice {

// 把控制台切到 UTF-8（Windows 上避免中文乱码；其它平台空操作）。
// 定义在 support.cpp 里 —— 所以这是个真实需要编译+链接的库，不是纯头文件库。
void enable_utf8_console();

// 输出一行。有 <print> 就用 std::println，否则退回 std::printf。
// 实现差异被关在库里，示例代码只看到 practice::println。
void println(std::string_view text);

// 把三向比较的结果转成可读文本；三个重载对应三种比较类别。
const char* to_text(std::strong_ordering value);
const char* to_text(std::weak_ordering value);
const char* to_text(std::partial_ordering value);

// 编译期能力（来自 cmake/CheckCompilerFeatures.cmake 的 try_compile 探测结果）
constexpr bool has_std_print() {
#if defined(PRACTICE_HAS_PRINT) && PRACTICE_HAS_PRINT
    return true;
#else
    return false;
#endif
}

}  // namespace practice
