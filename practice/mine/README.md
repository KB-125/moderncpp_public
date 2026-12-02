# mine/ —— 自己写，src/ —— 对照看

`src/` 里的是我写的参考实现，`mine/` 是留给你从头写的。两边共用同一套
CMake 规则（`practice_glob_examples()`），唯一区别是 `mine/` 下的目标名带
`mine_` 前缀、FOLDER 归到 `mine/`、CTest 标签是 `mine`。

所以加代码永远只有一步：**在 `mine/<章节>/` 里新建一个 `.cpp`，不需要碰任何 CMake。**

## 三步开始

1. **选目标**：状态栏点 `No launch target`（或 `Ctrl+Shift+P` → `CMake: Set Launch Target`），
   敲 `mine_` 就只剩自己的目标。先选 `mine_scratch` 试一下。
2. **写代码**：`Ctrl+N` 新建文件保存到 `mine/ch06_rvalue_ref/ex01_move.cpp`，
   或把 `mine/scratch/main.cpp` 复制过去改名。
3. **跑**：`Ctrl+B` 构建 → `Ctrl+F5` 运行（`F5` 调试）。改了别的文件不用管，
   Ninja 只重编受影响的那一个。

## 命名与目录规则

| 你写的文件 | 目标名 | ctest 用例名 |
| --- | --- | --- |
| `mine/scratch/main.cpp` | `mine_scratch` | `run/mine_scratch` |
| `mine/ch06_rvalue_ref/ex01_move.cpp` | `mine_ch06_rvalue_ref_ex01_move` | `run/mine_ch06_rvalue_ref_ex01_move` |
| `mine/ch20_structured_binding/app_demo/`（多文件） | 由该目录的 `CMakeLists.txt` 自己定，建议 `mine_app_demo` | 自己 `add_test` |

- 目录用 `chapters.tsv` 里的 42 个名字（`ch01_basic_types` … `ch42_template_misc`），
  与书的章一一对应；空目录靠 `.gitkeep` 占位。
- 一个 `.cpp` = 一个目标。文件名只用小写字母、数字、下划线。
- 多文件示例放在 `mine/<章节>/app_xxx/` 下，自己写一个 `CMakeLists.txt`
  （可以抄 `src/ch06_rvalue_ref/app_strbuf/CMakeLists.txt`）；`app_*` 目录会被
  单文件扫描自动跳过，不会重复定义目标。

## 两个可选标记（写在文件开头 1KB 内）

```cpp
// std: c++17        // 只用 C++17 编译这个文件（默认 C++23）
// expect: sum = 7   // stdout 里必须出现这段正则，ctest 才算通过
```

改完这两行注释要**手动执行一次** `CMake: Configure`：它们在配置期被读取，
`CONFIGURE_DEPENDS` 只跟踪文件增删，不跟踪内容变化。

## 只跑自己的测试

```powershell
ctest --preset clang-cl-debug -L mine          # 只跑 mine/ 的示例
ctest --preset clang-cl-debug -L examples      # 只跑 src/ 的参考示例
ctest --preset clang-cl-debug --output-on-failure
```

CTest 面板（测试烧瓶图标）里也能按标签过滤。

## 四个开关，按需组合

| 想做的事 | 命令 |
| --- | --- |
| 两边都编（默认） | `cmake --preset clang-cl-debug` |
| 只编自己的，参考示例不进构建（迭代最快） | `cmake --preset clang-cl-debug -DPRACTICE_BUILD_EXAMPLES=OFF` |
| 只编参考示例 | `cmake --preset clang-cl-debug -DPRACTICE_BUILD_MINE=OFF` |
| 警告升级为错误，逼自己写干净代码 | `... -DPRACTICE_STRICT_WARNINGS=ON` |

开关是缓存变量，会一直生效；想恢复默认就把 `-D...` 去掉重新 configure，或直接在
`CMakePresets.json` 的 `cacheVariables` 里改。

> 只编一部分时，切换预设或改开关后最好 `CMake: Clean Reconfigure`（或删掉
> `build/<preset>`），避免旧目标的构建产物留在 `build/bin` 里看着混乱。

## 对照学习的三个用法

1. **并排看**：VSCode 里 `Ctrl+\` 分屏，左边 `src/ch06_rvalue_ref/ex01_move.cpp`，
   右边 `mine/ch06_rvalue_ref/ex01_move.cpp`，先自己写，卡住再看左边。
2. **先猜后验**：读参考实现前，先在自己的文件里写 `static_assert` / `// expect:`
   把预期固定下来，跑一次 ctest，对了再对照答案 —— 比直接读代码记得牢。
3. **反着改**：把参考示例里的 `std::move` 删掉、把 `noexcept` 去掉、把 `constexpr`
   换成 `const`，看哪个编译不过、哪个只是变慢。`git diff` 一眼能看出行为差异
   （`src/` 的文件被改脏了用 `git checkout -- practice/src` 还原）。

## 常见问题

| 现象 | 原因与处理 |
| --- | --- |
| 新建的 `.cpp` 状态栏里找不到 | `Ctrl+Shift+P` → `CMake: Configure`；`CONFIGURE_DEPENDS` 覆盖增删，但 CMake Tools 偶尔需要一次手动配置 |
| 改了 `// std:` / `// expect:` 没反应 | 同上，配置期元数据 |
| 目标名太长不好搜 | 状态栏支持模糊匹配，敲 `mchrvalue` 也能命中 |
| 中文输出乱码 | 参考示例都链接了 `practice::support` / `practice_runtime`，自己写的文件请 `#include <practice/support.hpp>` 并在 `main` 开头调用 `practice::enable_utf8_console()` |
| 想临时扔个草稿 | 直接用 `mine/scratch/main.cpp`，别再新建目录 |
