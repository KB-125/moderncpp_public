// 第3章 auto 占位符 —— 推导规则与坑
// std: c++17
#include <cstdio>
#include <initializer_list>
#include <type_traits>
#include <vector>

int main() {
    auto i = 42;                        // int
    auto d = 3.14;                      // double
    auto u = 42u;                       // unsigned int
    auto p = &i;                        // int*
    auto& r = i;                        // 引用必须显式写出 &
    const auto c = 7;                   // const int
    auto list = {1, 2, 3};              // std::initializer_list<int>（auto 与 {} 的特例）
    std::vector<int> v{1, 2, 3};
    auto it = v.begin();                // std::vector<int>::iterator

    // auto 丢弃顶层 const 和引用：下面两个类型都不是 const/引用
    static_assert(std::is_same_v<decltype(i), int>);
    static_assert(std::is_same_v<decltype(d), double>);
    static_assert(std::is_same_v<decltype(p), int*>);
    static_assert(std::is_same_v<decltype(r), int&>);            // auto& 保留引用
    static_assert(std::is_same_v<decltype(c), const int>);       // const auto 保留 const
    static_assert(std::is_same_v<decltype(list), std::initializer_list<int>>);

    std::printf("i=%d d=%.2f u=%u *p=%d r=%d c=%d\n", i, d, u, *p, r, c);
    std::printf("list.size()=%zu, v.begin() 指向 %d\n", list.size(), *it);

    // 常见坑：auto 推导不出引用/数组，只想“复制”时它正合适
    const std::vector<int>& cv = v;
    auto  copy = cv;        // 复制一份 vector（值语义）
    auto& ref  = cv;        // 只是引用，不复制
    static_assert(!std::is_reference_v<decltype(copy)>);
    static_assert(std::is_reference_v<decltype(ref)>);
    std::printf("copy.size()=%zu ref.size()=%zu\n", copy.size(), ref.size());
    return 0;
}
