// 第20章 结构化绑定 —— 数组 / 结构体 / pair / tuple / map
// std: c++17
// expect: apple: 3
//（ctest 断言：运行输出里必须出现上一行的文本）
#include <cstdio>
#include <map>
#include <string>
#include <tuple>

struct Config {
    int port;
    std::string host;
    bool tls;
};

std::tuple<int, int> divmod(int a, int b) {
    return {a / b, a % b};
}

int main() {
    // 1) 结构体：auto& 绑定的是引用，改它等于改原对象
    Config cfg{8080, "127.0.0.1", false};
    auto& [port, host, tls] = cfg;
    port = 9090;
    std::printf("cfg.port=%d host=%s tls=%d\n", cfg.port, host.c_str(), static_cast<int>(tls));

    // 2) 数组
    int arr[3] = {1, 2, 3};
    auto [x, y, z] = arr;
    std::printf("arr: %d %d %d\n", x, y, z);

    // 3) 函数返回 tuple
    auto [quotient, remainder] = divmod(17, 5);
    std::printf("17/5 = %d ... %d\n", quotient, remainder);

    // 4) pair
    std::pair<int, double> pr{1, 2.5};
    const auto& [id, score] = pr;
    std::printf("pair: %d %.2f\n", id, score);

    // 5) map 遍历（最常用的场景）
    std::map<std::string, int> stock{{"apple", 3}, {"banana", 5}};
    for (const auto& [name, count] : stock) {
        std::printf("%s: %d\n", name.c_str(), count);
    }

    // 6) 结构化绑定不能省略不想要的成员，C++26 才有 _ 占位符；
    //    现在可以只解构需要的部分：std::get 或者先取子 tuple
    auto [only_first, only_second] = divmod(9, 4);
    (void)only_second;
    std::printf("9/4 = %d\n", only_first);
    return 0;
}
