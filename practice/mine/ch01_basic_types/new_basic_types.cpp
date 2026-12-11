// 第1章 新基础类型 —— char16_t char32_t char8_t / long long
// std: c++20
// expect: null
// 参考实现：src/ch01_basic_types/ex01_chat_type.cpp
#include <cstdio>

int main() {
    // 先自己写，卡住再打开参考实现对照
    //std::puts("hello");
    // C++11 新增的整型：long long 至少 64 位
    long long int_least_64 = 1LL<<40;
    unsigned long long uint_least64 = 1ULL << 63;

    return 0;
}
