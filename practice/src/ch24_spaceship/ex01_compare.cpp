// 第24章 三向比较（operator<=>，C++20）
// 示例：ex01_compare.cpp
// std: c++20
// expect: unordered
//（ctest 断言：运行输出里必须出现上一行的文本）
//
// 要点：
//   1. a <=> b 返回三种比较类别之一，配合 <compare> 里的类型使用：
//        std::strong_ordering   （int、字符串的字典序）只有 less/equal/greater
//        std::weak_ordering     （忽略大小写的比较）多一个 equivalent
//        std::partial_ordering  （浮点）多一个 unordered，因为 NaN 无法排序
//   2. 写成 `auto operator<=>(const T&) const = default;` 就得到逐成员字典序比较，
//      编译器同时自动生成 ==、!=、<、<=、>、>=，只需再声明 `= default` 的 == 即可
//      （C++20 起两者要分开声明）。
//   3. 成员里只要出现浮点，默认的返回值就会被降级成 partial_ordering。
//   4. 手写 <=> 时各分支的返回类型必须能统一：strong_ordering 可隐式转成
//      weak_ordering / partial_ordering，反之不行，所以显式写返回类型最稳。

#include <cmath>
#include <compare>
#include <cstdio>
#include <string>

namespace {

const char* ToText(std::strong_ordering o) {
    if (o < 0) return "less";
    if (o > 0) return "greater";
    return "equal";
}

const char* ToText(std::weak_ordering o) {
    if (o < 0) return "less";
    if (o > 0) return "greater";
    return "equivalent";
}

const char* ToText(std::partial_ordering o) {
    if (o < 0) return "less";
    if (o > 0) return "greater";
    if (o == 0) return "equivalent";
    return "unordered";
}

// 成员全是 int：默认生成 strong_ordering
struct Version {
    int major{0};
    int minor{0};
    int patch{0};

    auto operator<=>(const Version&) const = default;
    bool operator==(const Version&) const = default;
};

// 成员里有 double：默认生成的返回类型被降级为 partial_ordering
struct Point {
    double x{0};
    double y{0};

    auto operator<=>(const Point&) const = default;
    bool operator==(const Point&) const = default;
};

// 手写 <=>：名字用 std::string（weak_ordering），版本用 Version（strong_ordering）。
// 返回类型必须显式写成 weak_ordering，否则 auto 推导会因两个分支类型不同而失败。
struct Package {
    std::string name;
    Version version;

    std::weak_ordering operator<=>(const Package& other) const {
        if (auto cmp = name <=> other.name; cmp != 0) {
            return cmp;  // std::string 的 <=> 是 weak_ordering
        }
        return version <=> other.version;  // strong_ordering 可隐式转 weak_ordering
    }
    bool operator==(const Package& other) const {
        return name == other.name && version == other.version;
    }
};

}  // namespace

int main() {
    std::puts("== 1. 默认生成的 <=>：int 成员 -> strong_ordering ==");
    Version v1{1, 2, 3};
    Version v2{1, 2, 4};
    std::printf("v1 <=> v2 -> %s\n", ToText(v1 <=> v2));
    std::printf("v1 < v2 = %s, v1 > v2 = %s\n", (v1 < v2) ? "true" : "false", (v1 > v2) ? "true" : "false");
    std::printf("v1 == v2 = %s, v1 != v2 = %s\n", (v1 == v2) ? "true" : "false",
                (v1 != v2) ? "true" : "false");

    std::puts("\n== 2. 浮点成员 -> 自动降级为 partial_ordering ==");
    Point p1{1.0, 2.0};
    Point p2{1.0, 3.0};
    const double nan = std::nan("");
    Point p3{nan, 2.0};
    std::printf("p1 %s p2\n", ToText(p1 <=> p2));
    std::printf("p3(NaN) %s p1   <- NaN 参与比较时所有 < <= > >= 都为 false\n", ToText(p3 <=> p1));
    std::printf("(p3 <=> p1) < 0 = %s\n", ((p3 <=> p1) < 0) ? "true" : "false");

    std::puts("\n== 3. 手写 <=>：先比名字，再比版本，返回 weak_ordering ==");
    Package a{"zlib", {1, 2, 11}};
    Package b{"zlib", {1, 2, 12}};
    Package c{"zstd", {0, 0, 1}};
    std::printf("a(zlib 1.2.11) %s b(zlib 1.2.12)\n", ToText(a <=> b));
    std::printf("a(zlib)        %s c(zstd)\n", ToText(a <=> c));
    std::printf("a < b = %s, a < c = %s\n", (a < b) ? "true" : "false", (a < c) ? "true" : "false");

    std::puts("\n== 4. 直接和 0 比较，别把 <=> 的结果当 bool 用 ==");
    std::printf("(v1 <=> v2) < 0  = %s\n", ((v1 <=> v2) < 0) ? "true" : "false");
    std::printf("(v1 <=> v2) == 0 = %s\n", ((v1 <=> v2) == 0) ? "true" : "false");
    std::printf("(v1 <=> v2) > 0  = %s\n", ((v1 <=> v2) > 0) ? "true" : "false");

    return 0;
}
