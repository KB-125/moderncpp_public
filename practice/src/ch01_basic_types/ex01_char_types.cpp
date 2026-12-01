// 第1章 新基础类型 —— char16_t / char32_t / char8_t 与 long long
// std: c++20        (u8"" 字面量在 C++20 起是 char8_t)
// expect: 9223372036854775808
//（ctest 断言：运行输出里必须出现上一行的文本）
#include <cstdio>
#include <string>

int main() {
    // C++11 起：char16_t / char32_t 是独立类型，不再依赖 wchar_t 的宽度
    const char16_t u16[] = u"宽字符 UTF-16";
    const char32_t u32[] = U"宽字符 UTF-32";

    // C++20 起：u8"..." 的类型由 const char* 变成 const char8_t*
    const char8_t u8[] = u8"UTF-8 字符串";

    std::printf("u16 长度 = %zu, u32 长度 = %zu, u8 长度 = %zu\n",
                std::char_traits<char16_t>::length(u16),
                std::char_traits<char32_t>::length(u32),
                std::char_traits<char8_t>::length(u8));

    // char8_t 和 char 不再隐式互转，这是 C++20 的“类型安全”改进：
    // 要交给 printf/std::string 必须显式 reinterpret_cast
    std::printf("u8 字节流 : %s\n", reinterpret_cast<const char*>(u8));
    std::string head(reinterpret_cast<const char*>(u8), 5);
    std::printf("u8 前 5 字节: %s\n", head.c_str());

    // C++11 新增的整型：long long 至少 64 位
    long long big = 1LL << 40;
    unsigned long long ubig = 1ULL << 63;
    std::printf("long long = %lld, unsigned long long = %llu\n", big, ubig);

    // 检查类型宽度（C++11 <cstdint> 固定宽度整型）
    std::printf("sizeof(char16_t)=%zu sizeof(char32_t)=%zu sizeof(char8_t)=%zu sizeof(long long)=%zu\n",
                sizeof(char16_t), sizeof(char32_t), sizeof(char8_t), sizeof(long long));
    return 0;
}
