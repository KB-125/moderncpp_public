// 随手实验区 (scratch)
//
// 用法：改这个文件，然后
//   Ctrl+Shift+B        直接编译并运行（不经过 CMake，最快）
//   F5                  编译（调试版）并断点调试
//
// 这里随便怎么写都行；试验成功的代码再挪到 src/chXX_xxx/exNN_xxx.cpp 里正式成篇。
#include <cstdio>
#include <vector>

int main() {
    std::vector<int> v{1, 2, 3};
    for (int x : v) {
        std::printf("%d ", x);
    }
    std::printf("\nhello, modern C++\n");
    return 0;
}
