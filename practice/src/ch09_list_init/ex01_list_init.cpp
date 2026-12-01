// 第9章 列表初始化 —— 统一初始化语法 / initializer_list / 窄化检查
// std: c++11
#include <cstdio>
#include <initializer_list>
#include <string>
#include <vector>

struct Point {
    int x;
    int y;
};

class Bag {
public:
    Bag(std::initializer_list<int> items) : count_(0), sum_(0) {
        for (int v : items) {
            ++count_;
            sum_ += v;
        }
    }
    int count() const { return count_; }
    int sum() const { return sum_; }

private:
    int count_;
    int sum_;
};

int main() {
    // 1) 基本类型 + 空 {} 初始化（值初始化，一定清零）
    int a{42};
    int zero{};
    double d{3.14};
    // int bad{3.14};      // 编译错误：列表初始化禁止窄化转换，这是它最大的价值

    // 2) 聚合体统一初始化
    Point p{1, 2};
    Point origin{};

    // 3) 容器
    std::vector<int> v{1, 2, 3, 4};
    std::vector<std::string> names{"张三", "李四"};

    // 4) 自定义类型收 initializer_list
    Bag bag{1, 2, 3, 4, 5};

    std::printf("a=%d zero=%d d=%.2f\n", a, zero, d);
    std::printf("p=(%d,%d) origin=(%d,%d)\n", p.x, p.y, origin.x, origin.y);
    std::printf("v.size()=%zu names.size()=%zu\n", v.size(), names.size());
    std::printf("bag.count()=%d bag.sum()=%d\n", bag.count(), bag.sum());

    // 5) 坑：vector<int> v(3) 与 v{3} 语义完全不同
    std::vector<int> three_items(3);      // 3 个元素，值为 0
    std::vector<int> one_item{3};         // 1 个元素，值为 3
    std::printf("(3)->size=%zu  {3}->size=%zu\n", three_items.size(), one_item.size());
    return 0;
}
