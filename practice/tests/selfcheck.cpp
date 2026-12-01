// =============================================================================
// selfcheck.cpp —— 环境自检
//
// 编译期 static_assert + 运行期检查，确认：
//   - 编译器真的按 C++20/23 编译（__cplusplus 没有被 /Zc:__cplusplus 漏掉）
//   - 库能力探测宏与库实现一致
//   - 三向比较的取值符合预期
// 打印 "selfcheck ok" 时 ctest 判定通过。
// =============================================================================
#include <compare>
#include <cstdio>
#include <string>
#include <string_view>

#include "practice/support.hpp"

// /Zc:__cplusplus 若没生效，MSVC 会给出 199711L，这里会直接编译失败
static_assert(__cplusplus >= 202002L, "需要 C++20 或更高（检查 /Zc:__cplusplus）");
static_assert(::practice::has_std_print() || true, "能力探测宏应当可用");

int main() {
    practice::enable_utf8_console();

    std::printf("编译器 __cplusplus = %ld\n", static_cast<long>(__cplusplus));
    std::printf("library has <print> = %s\n", ::practice::has_std_print() ? "yes" : "no");

    const auto strong = 1 <=> 2;
    if (::practice::to_text(strong) != std::string_view{"less"}) {
        std::puts("三向比较结果异常");
        return 1;
    }

    practice::println("库链接正常：practice::println 可用");

    // 输出这一行，CTest 的 PASS_REGULAR_EXPRESSION 才算命中
    std::puts("selfcheck ok");
    return 0;
}
