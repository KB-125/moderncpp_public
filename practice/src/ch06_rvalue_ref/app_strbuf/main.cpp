// 第6章 右值引用 —— 多文件示例：移动语义到底省了什么
// 示例：app_strbuf/main.cpp
// std: c++17
// expect: app_strbuf ok
//
// 编译这一整个目录需要 CMake（两个 .cpp 一个 OBJECT 库），所以它放在 app_strbuf/
// 下由自己的 CMakeLists.txt 管理；单文件示例仍然零配置。
#include "strbuf.hpp"

#include <cstdio>
#include <string>
#include <utility>
#include <vector>

#include "practice/console.hpp"
#include "practice/support.hpp"

namespace {

void show(const char* label, const StrBuf& buffer) {
    std::printf("%-22s size=%zu capacity=%zu 内容=%.*s\n", label, buffer.size(), buffer.capacity(),
                static_cast<int>(buffer.size()), buffer.data() == nullptr ? "" : buffer.data());
}

}  // namespace

int main() {
    practice::runtime::Utf8Console console;   // OBJECT 库提供的 RAII，中文才不乱码

    std::puts("== 1. 拷贝构造 vs 移动构造 ==");
    StrBuf source(16);
    source.append("hello");
    show("source", source);

    StrBuf copied = source;             // 拷贝：新分配内存
    StrBuf moved = std::move(source);   // 移动：偷指针，O(1)
    show("copied (拷贝)", copied);
    show("moved  (移动)", moved);
    show("source (被搬空)", source);   // 注意：仍然有效，但 empty_buffer() == true
    std::printf("source 是否已被搬空：%s\n\n", source.empty_buffer() ? "是" : "否");

    std::puts("== 2. 按值返回：C++17 guaranteed copy elision ==");
    const int before = StrBuf::copy_count() + StrBuf::move_count();
    StrBuf filled = make_filled(5, 'x');
    const int after = StrBuf::copy_count() + StrBuf::move_count();
    show("filled", filled);
    std::printf("构造 filled 触发的拷贝/移动次数：%d（应为 0，编译器直接原地构造）\n\n", after - before);

    std::puts("== 3. vector 扩容时优先用 noexcept 的移动构造 ==");
    std::vector<StrBuf> buffers;
    buffers.reserve(1);                 // 先只留 1 个位置，逼它扩容
    buffers.push_back(StrBuf(8));
    const int moves_before = StrBuf::move_count();
    buffers.push_back(StrBuf(8));       // 这次扩容只能移动已有元素
    std::printf("扩容时移动次数：%d（若移动构造不是 noexcept，vector 会改成拷贝，次数会暴涨）\n\n",
                StrBuf::move_count() - moves_before);

    std::puts("== 4. 移动赋值的自赋值保护与返回值 ==");
    StrBuf a(4);
    a.append("ab");
    // 通过指针绕一下：clang 的 -Wself-move 会直接拦下 a = std::move(a)，
    // 但"自移动赋值"是必须写对的边界情况，所以故意保留这个用例。
    StrBuf* self = &a;
    StrBuf& same = (a = std::move(*self));   // 自移动赋值：必须安全
    show("自移动赋值后", same);

    std::puts("");
    practice::println("多文件示例：strbuf.cpp 被编译成 OBJECT 库，main.cpp 链接它");
    std::puts("app_strbuf ok");
    return 0;
}
