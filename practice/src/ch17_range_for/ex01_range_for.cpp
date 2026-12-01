// 第17章 基于范围的 for 循环
// std: c++17        (第 4 段用了结构化绑定，需要 C++17)
#include <cstdio>
#include <map>
#include <string>
#include <vector>

struct Item {
    std::string name;
    int count;
};

int main() {
    // 1) 想修改元素就必须用引用
    std::vector<int> v{1, 2, 3, 4};
    for (auto& x : v) {
        x *= 2;
    }
    for (const auto& x : v) {
        std::printf("%d ", x);
    }
    std::printf("\n");

    // 2) 数组也可以（编译器知道长度）
    int arr[] = {10, 20, 30};
    for (int x : arr) {
        std::printf("arr: %d\n", x);
    }

    // 3) 花括号列表是 initializer_list，本身是临时对象的拷贝，安全
    for (auto&& x : {7, 8, 9}) {
        std::printf("tmp: %d\n", x);
    }

    // 4) 与结构化绑定配合遍历 map（C++17）
    std::map<std::string, int> m{{"apple", 3}, {"banana", 5}};
    for (const auto& [key, value] : m) {
        std::printf("%s -> %d\n", key.c_str(), value);
    }

    // 5) 结构化对象的成员
    std::vector<Item> items{{"pen", 2}, {"book", 1}};
    for (const Item& it : items) {
        std::printf("%s x %d\n", it.name.c_str(), it.count);
    }

    // 6) 注意：range-for 里不要 push_back 同一个容器（迭代器失效）
    return 0;
}
