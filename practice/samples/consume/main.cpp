#include <compare>
#include <practice/support.hpp>

int main() {
    practice::println(practice::to_text(std::strong_ordering::less));   // less
    practice::println(practice::has_std_print() ? "std::print 可用" : "std::print 不可用");
    practice::enable_utf8_console();
    practice::println("消费工程链接 practice::support 成功");
}
