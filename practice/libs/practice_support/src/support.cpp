#include "practice/support.hpp"

#include <cstdio>

#if defined(PRACTICE_HAS_PRINT) && PRACTICE_HAS_PRINT
#  include <print>   // C++23：用探测过的能力，而不是写 #ifdef _MSC_VER
#endif

#if defined(_WIN32)
#  include <windows.h>
#endif

namespace practice {

void enable_utf8_console() {
#if defined(_WIN32)
    ::SetConsoleOutputCP(CP_UTF8);
    ::SetConsoleCP(CP_UTF8);
#endif
}

void println(std::string_view text) {
#if defined(PRACTICE_HAS_PRINT) && PRACTICE_HAS_PRINT
    std::println("{}", text);   // 探测通过才用，避免老标准库链接失败
#else
    std::printf("%.*s\n", static_cast<int>(text.size()), text.data());
#endif
}

const char* to_text(std::strong_ordering value) {
    if (value < 0) return "less";
    if (value > 0) return "greater";
    return "equal";
}

const char* to_text(std::weak_ordering value) {
    if (value < 0) return "less";
    if (value > 0) return "greater";
    return "equivalent";
}

const char* to_text(std::partial_ordering value) {
    if (value < 0) return "less";
    if (value > 0) return "greater";
    if (value == 0) return "equivalent";
    return "unordered";
}

}  // namespace practice
