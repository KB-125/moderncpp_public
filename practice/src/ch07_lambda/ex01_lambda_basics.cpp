// 第7章 lambda 表达式 —— 捕获方式 / mutable / 泛型 lambda
// std: c++17
#include <algorithm>
#include <cstdio>
#include <functional>
#include <vector>

int main() {
    int base = 10;

    // 按值捕获：拷贝一份，之后外部改 base 不影响 lambda
    auto add = [base](int x) { return x + base; };

    // 按引用捕获：能改外部变量
    auto add_ref = [&base](int x) { base += x; };

    // C++14 初始化捕获：在捕获列表里定义新变量
    auto times = [n = 5](int x) { return x * n; };

    // C++14 泛型 lambda：参数用 auto
    auto sum = [](auto a, auto b) { return a + b; };

    // mutable：按值捕获的变量在 lambda 内部可改（改的是副本）
    auto counter = [n = 0]() mutable { return ++n; };

    std::printf("add(1)        = %d\n", add(1));
    add_ref(5);
    std::printf("base         = %d  (lambda 内的副本仍是 10)\n", base);
    std::printf("times(3)     = %d\n", times(3));
    std::printf("sum(1,2)     = %d\n", sum(1, 2));
    std::printf("sum(1.5,2.5) = %.2f\n", sum(1.5, 2.5));

    // 分两次调用，避免依赖实参求值顺序（第28章）
    int c1 = counter();
    int c2 = counter();
    std::printf("counter(): %d, %d\n", c1, c2);

    // 与算法配合：按引用捕获累加
    std::vector<int> v{1, 2, 3, 4, 5};
    int total = 0;
    std::for_each(v.begin(), v.end(), [&total](int x) { total += x; });
    std::printf("total = %d\n", total);

    // 存进 std::function：注意有类型擦除开销
    std::function<int(int)> f = [base](int x) { return x * base; };
    std::printf("f(3) = %d\n", f(3));
    return 0;
}
