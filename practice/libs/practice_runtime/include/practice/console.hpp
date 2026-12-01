// =============================================================================
// practice/runtime/console.hpp —— OBJECT 库的公开接口
//
// RAII 封装：构造时把控制台切到 UTF-8，析构时恢复。示例的 main() 里放一行
//     practice::runtime::Utf8Console guard;
// 就够了。这段代码被编译成 .obj 一次，多个目标共用 —— 这正是 OBJECT 库的用途。
// =============================================================================
#pragma once

namespace practice::runtime {

class Utf8Console {
public:
    Utf8Console();
    ~Utf8Console();

    Utf8Console(const Utf8Console&) = delete;
    Utf8Console& operator=(const Utf8Console&) = delete;

private:
#if defined(_WIN32)
    unsigned int previous_output_cp_{0};
    unsigned int previous_input_cp_{0};
#endif
};

}  // namespace practice::runtime
