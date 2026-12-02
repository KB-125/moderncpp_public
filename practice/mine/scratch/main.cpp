// expect: mine/scratch
// ============================================================================
// 起步骨架 —— mine/scratch/main.cpp       目标名：mine_scratch
//
// 上面第一行是"注释驱动的断言"：stdout 里出现 mine/scratch 就算通过
// （ctest -L mine 会验证；不写这一行也能正常运行，只是不做输出校验）。
// 另一个可选标记是 std: c++NN（把 NN 换成 11/14/17/20/23），用来把这个文件
// 降到某个标准编译。注意这两个标记是"文本匹配"，注释里出现完整形式就会被当真，
// 所以说明文字里要把数字写成 NN。
// 两个标记都会被配置期读取：改完注释要手动执行一次 "CMake: Configure"。
//
// 玩法：
//   1. 状态栏点 "No launch target"（或 Ctrl+Shift+P → CMake: Set Launch Target），
//      选 mine_scratch；之后 Ctrl+B 构建、Ctrl+F5 运行、F5 调试。
//   2. 按章节写就把这份文件复制到 mine/chXX_xxx/ 下改名，目标名自动变成
//      mine_chXX_xxx_文件名，不需要动任何 CMake。
//   3. 参考实现在 src/ 下，例如 src/ch01_basic_types/ex01_char_types.cpp。
// ============================================================================
#include <print>      // C++23：std::println（clang-cl 22 / MSVC 19.50 都支持）
#include <string>
#include <string_view>

int main()
{
    // 中文输出：源文件是 UTF-8，工程已加 /utf-8 与 -finput-charset，直接写即可
    std::println("你好，现代 C++");

    std::string_view where = "mine/scratch";
    std::println("当前练习：{}", where);

    // 把下面这行改成你要验证的任何东西，然后 Ctrl+Shift+B 再来一次
    return 0;
}
