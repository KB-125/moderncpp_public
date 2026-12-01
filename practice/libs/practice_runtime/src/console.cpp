#include "practice/console.hpp"

#include <clocale>

#if defined(_WIN32)
#  include <windows.h>
#endif

namespace practice::runtime {

Utf8Console::Utf8Console() {
    std::setlocale(LC_ALL, ".UTF-8");
#if defined(_WIN32)
    previous_output_cp_ = ::GetConsoleOutputCP();
    previous_input_cp_ = ::GetConsoleCP();
    ::SetConsoleOutputCP(CP_UTF8);
    ::SetConsoleCP(CP_UTF8);
#endif
}

Utf8Console::~Utf8Console() {
#if defined(_WIN32)
    if (previous_output_cp_ != 0) ::SetConsoleOutputCP(previous_output_cp_);
    if (previous_input_cp_ != 0) ::SetConsoleCP(previous_input_cp_);
#endif
}

}  // namespace practice::runtime
