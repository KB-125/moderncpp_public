// 第41章 概念和约束 —— concept / requires / 简写模板
// std: c++20
// expect: sum = 7
//（ctest 断言：运行输出里必须出现上一行的文本）
#include <concepts>
#include <cstddef>
#include <cstdio>
#include <string>
#include <type_traits>

// 1) 基本概念：用已有 concept 组合
template <class T>
concept Numeric = std::integral<T> || std::floating_point<T>;

// 2) 用 concept 约束模板参数
template <Numeric T>
T twice(T v) {
    return v + v;
}

// 3) requires 表达式：要求表达式合法（这里要求有 .size()）
template <class T>
    requires requires(const T& t) { t.size(); }
void show_size(const T& t) {
    std::printf("size = %zu\n", static_cast<std::size_t>(t.size()));
}

// 4) 简写模板 + 约束重载：编译器按约束挑选
void describe(std::integral auto v) {
    std::printf("integral: %lld\n", static_cast<long long>(v));
}

void describe(std::floating_point auto v) {
    std::printf("floating: %f\n", static_cast<double>(v));
}

// 5) 自定义 concept：要求能相加且结果可打印
template <class T>
concept Addable = requires(T a, T b) {
    { a + b } -> std::convertible_to<T>;
};

template <Addable T>
void print_sum(T a, T b) {
    T r = a + b;
    std::printf("sum = %lld\n", static_cast<long long>(r));
}

int main() {
    std::printf("twice(21) = %d\n", twice(21));
    std::printf("twice(1.5) = %.2f\n", twice(1.5));

    show_size(std::string("hello"));
    describe(42);
    describe(2.5);

    print_sum(3, 4);

    static_assert(Numeric<int>);
    static_assert(Numeric<double>);
    static_assert(!Numeric<std::string>);
    // twice(std::string("a"));   // 编译期就报错，错误信息直接指出约束不满足
    return 0;
}
