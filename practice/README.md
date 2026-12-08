# 现代C++练习工程（ModernCppPractice）

配套《现代C++语言核心特性解析》（谢丙堃）的动手练习工作区：**一个 .cpp 就是一个小程序**，
保存后按一次快捷键就能编译并看到输出，不用为每个例子新建工程、也不用手动改构建脚本。

- 位置：`F:\Learning\CPP\ModernCPP\moderncpp_public\practice`
- 工具链：VSCode + **CMake Tools** + Ninja + clang-cl（默认）/ MSVC
- 标准：默认 C++23，每个文件可以用一行注释单独指定
- **没有任何 .ps1 / .bat / .cmd 中间层**：配置、构建、运行、调试、测试全部由
  CMake（`CMakePresets.json` + `cmake/` 里的脚本）和 CMake Tools 扩展直接驱动。

---

## 1. 三步开始

```bat
cd F:\Learning\CPP\ModernCPP\moderncpp_public\practice
code .
```

1. 首次打开时 CMake Tools 会读 `CMakePresets.json`，右下角提示或状态栏里选
   **`clang-cl-debug`**（默认预设，不需要 vcvars，最快）。
2. 点状态栏的 **`Build`** 目标图标（或 `CMake: Set Build Target`）选要跑的例子，
   再点旁边的 **`▶` / `🐞`**（`CMake: Set Launch/Debug Target` 选同一个目标）。
3. 打开 `src\scratch\main.cpp` 随便改一行：

- **Ctrl+Shift+B**：构建（`cmake.type` 任务，增量，改一个文件通常 < 1 秒）
- **F5**：调试当前 launch target（`cmake.buildBeforeRun` 会先只增量构建它）
- **Ctrl+F5**：不调试直接运行（`CMake: Run Without Debugging`）

---

## 2. 目录结构

```
practice/
├─ CMakeLists.txt              # 顶层工程：C++23、compile_commands.json、输出目录
├─ CMakePresets.json           # configure / build / test / workflow 四类预设
├─ chapters.tsv                # 42 章 ↔ 目录名 ↔ 中文标题（纯数据，供查找）
├─ README.md                   # 本文件
├─ cmake/                      # 现代 CMake 的“教学区”，每个文件都带中文讲解
│  ├─ ProjectOptions.cmake     # practice::options 接口目标（编译选项都挂在这里）
│  ├─ AddExample.cmake         # practice_add_example() / practice_glob_examples()
│  │                           # 命名、标准、ctest、输出目录；src/ 与 mine/ 共用
│  ├─ CheckCompilerFeatures.cmake # check_cxx_source_compiles 能力探测（<print>/<format>）
│  ├─ PracticeSummary.cmake    # 配置结束时打印能力与示例清单
│  ├─ Packaging.cmake          # install / export / find_package（默认关闭）
│  └─ ModernCppPracticeConfig.cmake.in  # 包配置模板
├─ libs/                       # 可复用库（示例通过 ALIAS 目标链接）
│  ├─ practice_support/        # STATIC + FILE_SET headers + 预编译头 + 能力宏
│  └─ practice_runtime/        # OBJECT 库：UTF-8 控制台 RAII
├─ src/                        # 参考示例（我写的，只读对照）
│  ├─ CMakeLists.txt           # 一行 practice_glob_examples()
│  ├─ ch01_basic_types/ … ch42_template_misc/   # 按书里 42 章预建好的目录
│  ├─ ch06_rvalue_ref/app_strbuf/               # 多文件示例（自带 CMakeLists.txt）
│  └─ scratch/main.cpp         # 随手实验的地方（目标名就叫 scratch）
├─ mine/                       # 你的练习区（目标名统一 mine_ 前缀）
│  ├─ CMakeLists.txt           # 同样一行 practice_glob_examples()，只换三个参数
│  ├─ README.md                # 三步开始 / 对照学习 / 四个开关 / 常见问题
│  ├─ ch01_basic_types/ … ch42_template_misc/   # 42 章目录（空目录由 .gitkeep 占位）
│  └─ scratch/main.cpp         # 起步骨架（目标名 mine_scratch）
├─ tests/CMakeLists.txt        # CTest 自检：编译器/库/标准
├─ samples/consume/            # 用 find_package(ModernCppPractice) 的消费方示例
└─ .vscode/
   ├─ tasks.json               # 5 个纯 CMake 任务（type: cmake / cmake -E）
   ├─ launch.json              # 调试「状态栏选中的 launch target」
   ├─ settings.json            # CMake Tools / IntelliSense / 终端设置
   └─ cpp.code-snippets        # ex / mine / exstd / exsup 四个骨架片段
```

编译产物一律在 `build\<预设名>\`，可执行文件在 `build\<预设名>\bin\`。

---

## 3. 两处入口：CMake Tools 与命令行

### A. CMake Tools（日常首选）

| 操作 | 位置 |
| --- | --- |
| 选预设（clang-cl-debug / release / msvc-*） | 状态栏预设名，或 `CMake: Select Configure Preset` |
| 选要构建的目标 | 状态栏 `Build` 图标，或 `CMake: Set Build Target` |
| 选要运行/调试的目标 | 状态栏 `▶` 图标，或 `CMake: Set Launch/Debug Target` |
| 构建 | `Ctrl+Shift+B`（默认构建任务）/ 状态栏 `Build` 按钮 |
| 运行（不调试） | `Ctrl+F5` / 状态栏 `▶` |
| 调试 | `F5`（`cmake.buildBeforeRun` 先增量构建该目标） |
| 测试 | Testing 侧边栏（已开 `cmake.testExplorerIntegrationEnabled`）/ 命令面板 `CMake: Run Tests` |
| 单独构建某个示例 | CMake 侧边栏里展开 `examples/<章节>` → 右键目标 → Build |

`Ctrl+Shift+P` 里这些命令都可用：`CMake: Configure`、`CMake: Build`、
`CMake: Build Target`、`CMake: Run Without Debugging`、`CMake: Debug`、
`CMake: Run Tests`、`CMake: Clean`、`CMake: Delete Cache and Reconfigure`。

### B. 任务（`.vscode/tasks.json`，全是 CMake 原生动作）

| 任务 | 实际执行的东西 |
| --- | --- |
| `🔧 CMake: 构建全部`（默认构建任务） | `type: cmake` → `build` |
| `⚙ CMake: 重新配置` | `type: cmake` → `configure` |
| `🧪 CMake: 测试（ctest）`（默认测试任务） | `type: cmake` → `test` |
| `🗑 CMake: clean` | `type: cmake` → `clean` |
| `🧹 删除 build 目录` | `cmake -E rm -rf build`（CMake 自带命令） |

> 单个目标不靠任务：在状态栏点目标名（或 `Shift+F7` → `CMake: Build Target` 选一个），
> 之后 `Ctrl+B` 只构建它，`Ctrl+F5` / `F5` 也只跑它。任务表里刻意没放"按当前文件名
> 猜目标名"的条目——`src/` 和 `mine/` 的命名前缀不同，猜不准反而添乱，交给状态栏更稳。

### C. 命令行（等价复现，不经过任何脚本）

```bat
cmake --preset clang-cl-debug                     :: 配置
cmake --build --preset clang-cl-debug             :: 构建全部
cmake --build --preset clang-cl-debug --target ch24_spaceship_ex01_compare
ctest --preset clang-cl-debug                     :: 跑全部测试
ctest --preset clang-cl-debug -R selfcheck        :: 只跑自检
cmake --workflow --preset clang-cl-debug          :: configure + build + test 一条龙
```

---

## 4. 加一个新示例：参考区 `src/` 还是练习区 `mine/`

两个目录的收录规则完全相同（都是 `practice_glob_examples()` 一行调用），
区别只在"命名空间"，方便你写的东西和参考实现彻底分开：

| 区域 | 用途 | 目标名 | FOLDER | ctest 标签 |
| --- | --- | --- | --- | --- |
| `src/` | 我写好的参考实现，对照用，保持干净 | `ch06_rvalue_ref_ex01_move` | `examples/` | `examples` |
| `mine/` | 你从头写的练习，随便改、随便删 | `mine_ch06_rvalue_ref_ex01_move` | `mine/` | `mine` |

`mine/` 已按 42 章预建好（外加 `scratch/` 草稿区），细节见
[`mine/README.md`](mine/README.md)。改脏了想还原参考实现：
`git checkout -- practice/src`。

1. 在 `mine/<章节>/` 里新建 `.cpp`（如 `ex02_move_ctor.cpp`），或把
   `mine/scratch/main.cpp` 复制过去改名。输入片段前缀 **`mine`** + Tab 生成
   带"参考实现路径"注释的骨架；前缀 **`ex`** + Tab 生成通用骨架：

```cpp
// 第6章 右值引用（C++11）
// std: c++11
// expect: 输出里必须出现的文本
#include <cstdio>

int main() {
    // ...
}
```

2. 保存。`src/CMakeLists.txt` 与 `mine/CMakeLists.txt` 都只有一行
   `practice_glob_examples(...)`，内部用
   `file(GLOB_RECURSE ... CONFIGURE_DEPENDS)`，文件**新增/删除**时 CMake 会自动重新配置，
   新目标立刻出现在 CMake 侧边栏和状态栏的目标列表里，不需要改任何构建脚本。
3. 状态栏选目标（敲 `mine_` 只剩自己的）→ `Ctrl+B` 构建 → `Ctrl+F5` 运行 / `F5` 调试。

### 只编一半，迭代更快

| 目的 | 命令 |
| --- | --- |
| 两边都编（默认） | `cmake --preset clang-cl-debug` |
| 只编自己的练习（参考示例不进构建） | `cmake --preset clang-cl-debug -DPRACTICE_BUILD_EXAMPLES=OFF` |
| 只编参考示例 | `cmake --preset clang-cl-debug -DPRACTICE_BUILD_MINE=OFF` |

开关是缓存变量，一直有效；改回默认就把 `-D...` 去掉重新 configure。
只编一部分时建议删掉 `build/<preset>` 再配置，避免 `build/bin` 里残留旧产物看着乱。

### 只跑自己的测试

```powershell
ctest --preset clang-cl-debug -L mine        # mine/ 的示例
ctest --preset clang-cl-debug -L examples    # src/ 的参考示例
```

### 目标命名规则（需要按名字构建/运行时用）

| 源文件 | 目标名 |
| --- | --- |
| `src/ch20_structured_binding/ex01_structured_binding.cpp` | `ch20_structured_binding_ex01_structured_binding` |
| `mine/ch20_structured_binding/ex01_structured_binding.cpp` | `mine_ch20_structured_binding_ex01_structured_binding` |
| `src/scratch/main.cpp` | `scratch`（`main.cpp` 用目录名） |
| `mine/scratch/main.cpp` | `mine_scratch` |
| `src/ch06_rvalue_ref/app_strbuf/`（多文件示例） | `app_strbuf`（由该目录的 `CMakeLists.txt` 定义） |
| `mine/ch06_rvalue_ref/app_xxx/`（多文件示例） | 自己定义，建议 `mine_app_xxx` |

发现规则在 `cmake/AddExample.cmake` 里（`BASE_DIR` / `PREFIX` / `GROUP` / `LABEL`
四个参数），改规则只需要改那一处。

### 每个文件的元数据注释

```cpp
// std: c++20      -> 该目标单独用 C++20（11/14/17/20/23/26）
// expect: 文本    -> 生成 CTest 的 PASS_REGULAR_EXPRESSION，输出里必须出现这段文本
```

两行都是**配置期**读取的（`file(READ ... LIMIT 1024)` + 正则，所以请写在文件开头
1KB 之内），因此：

- **文件增删**：`CONFIGURE_DEPENDS` 会自动重新配置；
- **只改注释**：需要手动 `CMake: Configure`（状态栏或命令面板），或跑一次
  `cmake --workflow --preset clang-cl-debug`。
- `expect` 内容是正则：写括号要转义，写普通中文/英文则不需要处理。

---

## 5. 换编译器 / 换标准 / 换构建类型

- **换预设**：状态栏点预设名，或 `CMake: Select Configure Preset`。可选项：
  `clang-cl-debug`（默认，免 vcvars，终端里最快）、`clang-cl-release`、
  `msvc-debug`、`msvc-release`。
- **命令行跑 MSVC 预设**：需要先有 VS 开发者环境（`cl.exe` 在 PATH 里），二选一：
  从「x64 Native Tools Command Prompt for VS」/「Developer PowerShell for VS」启动，或先执行
  `Enter-VsDevShell -VsInstallPath "<VS安装目录>" -SkipAutomaticLocation -DevCmdArguments "-arch=x64"`。
  之后 `cmake --preset msvc-debug` 等命令照常。
  （VSCode 里不用管这些：`cmake.useVsDeveloperEnvironment: always` 会自动注入，见 settings.json。）
- **日常建议**：命令行只用 `clang-cl-*` 预设（零环境依赖）；MSVC 留在 IDE 里按需切换。
- **换默认标准**：改 `CMakeLists.txt` 里的 `CMAKE_CXX_STANDARD`，或在某个文件里加 `// std: c++20`。
- **删掉重建**：任务 `🧹 删除 build 目录`，或命令面板 `CMake: Delete Cache and Reconfigure`。
- **预设分四类**（`CMakePresets.json` v6）：`configurePresets`（编译器/缓存变量）、
  `buildPresets`（并行度）、`testPresets`（`outputOnFailure`）、`workflowPresets`
  （configure+build+test 一条命令）。同一个名字在四类里都能用：`clang-cl-debug` 既是
  configure 预设，也是 build/test/workflow 预设，所以
  `cmake --build / ctest / cmake --workflow --preset clang-cl-debug` 都成立。

---

## 6. 调试

- `F5` 用 `.vscode/launch.json` 里的 `🐞 调试 CMake 目标（状态栏选中的 launch target）`：
  `program` 是 `${command:cmake.launchTargetPath}`，所以**先在状态栏选 launch target**，
  再按 F5，断点就落在你选的那个示例里。
- 想在 `main` 就停下：选 `🐞 调试 CMake 目标（停在 main 入口）`（`stopAtEntry: true`）。
- 构建由 `cmake.buildBeforeRun: true` 负责，只会增量构建当前目标，不再有 preLaunchTask。
- 调试器是 `cppvsdbg`（Visual Studio 调试引擎），PDB 在 `build\<预设>\` 下自动找到。

---

## 7. 常见问题

**Q：中文输出乱码？**
`practice::enable_utf8_console()` 负责把控制台切到 UTF-8；直接写的示例如果自己 `printf`
中文，也建议先调用它。`.vscode/settings.json` 已设 `files.encoding: utf8`。

**Q：`#include <practice/support.hpp>` 报红？**
先确认这个目标链接了 `practice::support`（见 `src/.../app_strbuf/CMakeLists.txt` 的写法），
然后重新配置一次，让 `compile_commands.json` 更新（根目录那份由
`cmake.copyCompileCommands` 自动同步）。

**Q：状态栏没有出现 CMake 图标？**
工作区根目录必须是 `practice/`（`CMakeLists.txt` 所在处），或设置
`cmake.sourceDirectory` 指向它。

**Q：找不到 `cl.exe`（msvc-* 预设）？**
`cmake.useVsDeveloperEnvironment` 设为 `always`，或在“Developer PowerShell for VS”里启动 VSCode。

**Q：`<print>` / `<format>` 编译不过？**
C++23 的 `<print>` 需要较新的标准库。`cmake/CheckCompilerFeatures.cmake` 会在配置期探测并打印
`PRACTICE_HAS_PRINT`；示例里用 `practice::has_std_print()` 做运行期分支，
`practice::println()` 自动回退到 `printf`。看配置输出的 `-- print: ...` 一行就知道支持情况。

**Q：按 F5 提示找不到 launch target？**
先用状态栏 `▶` 图标或 `CMake: Set Launch/Debug Target` 选一个目标（选过一次会被记住）。

**Q：改了 `// std:` 或 `// expect:` 没生效？**
那是配置期元数据，执行一次 `CMake: Configure`（或 `cmake --preset <预设>`）。

---

## 7.5 机制讲解索引（注释里的"原理课"在哪）

想系统理解这套 CMake 的机制，不必四处翻；下面每一条都是 CMakeLists.txt 里的
注释块，按"从调用方到原理"排好序：

| 想搞清楚的问题 | 去哪读 |
| --- | --- |
| CMake 的四个阶段（configure / generate / build / install）各自做什么、命令属于哪个阶段 | `CMakeLists.txt` 顶部"机制速查" |
| 变量作用域（目录 / 函数 / include）与"目标全局可见"的区别 | 同上，B 段 |
| 策略与 `cmake_minimum_required(VERSION 3.25...4.3)` 的语义 | 同上，C 段 |
| `PRIVATE / PUBLIC / INTERFACE` 各自传播什么、为什么导出文件会受影响 | `cmake/ProjectOptions.cmake` 顶部表格 |
| 生成器表达式为什么不能在 `if()` 里判断、什么时候求值 | 同上，genex 段 |
| `try_compile` 怎么探测编译器能力、缓存为什么会让探测"说谎" | `cmake/CheckCompilerFeatures.cmake` 顶部 |
| 一个 `.cpp` 怎么变成一个目标 + 一条测试（含 `CONFIGURE_DEPENDS` 机制） | `cmake/AddExample.cmake` 顶部 1~3 节 |
| `// std:` `// expect:` 标记的正则与转义细节 | 同文件 `practice_read_markers()` |
| `ctest` 如何把散落各处的 `add_test` 收成一棵树、判定规则与常用属性 | `tests/CMakeLists.txt` 末尾"机制附录" |
| `add_test` 的 `COMMAND` 写目标名 vs 写命令的差别 | 同附录第 2 条 |
| install 分几个阶段、装完的目录长什么样 | `cmake/Packaging.cmake` 第 0~1 节 |
| 导出集合为什么必须完整（PUBLIC 依赖不能漏） | 同文件第 3 节 |
| `find_package` 的搜索算法、`<Name>_DIR` 缓存陷阱、版本文件契约、组件检查 | 同文件第 3.5 节 |
| `FILE_SET headers` 与 `install(TARGETS ... FILE_SET)` 的配合 | `libs/practice_support/CMakeLists.txt` |
| 为什么 OBJECT 库不需要 install、将来要导出要补什么 | `libs/practice_runtime/CMakeLists.txt` |
| `@PACKAGE_INIT@` 展开后提供了什么、`check_required_components` 怎么收尾 | `cmake/ModernCppPracticeConfig.cmake.in` |
| 消费方视角：`find_package` + 链接 IMPORTED 目标 | `samples/consume/CMakeLists.txt` |
| 多文件示例为什么必须手写 `CMakeLists.txt`、OBJECT 库怎么复用 | `src/ch06_rvalue_ref/app_strbuf/CMakeLists.txt` |

## 8. 现代 CMake 特性地图

这一节的目的是“顺手学会现代 CMake”：练习工程的构建脚本本身就是教材，每个特性都能在
`cmake/` 里找到对应文件，注释写了为什么这么写。

| 特性 | 出现在哪 | 一句话说明 |
| --- | --- | --- |
| `cmake_minimum_required(VERSION 3.25...4.3)` | `CMakeLists.txt` | 版本范围：最低要求 + 策略上限，比单值写法更明确 |
| `project(... VERSION DESCRIPTION HOMEPAGE_URL LANGUAGES)` | `CMakeLists.txt` | 工程元信息集中声明，`${PROJECT_VERSION}` 可复用 |
| `option()` + `if()` 开关 | `CMakeLists.txt` | 7 个开关：示例、练习区、PCH、Unity、严格警告、clang-tidy、install |
| 目标（target）与 `ALIAS` | `ProjectOptions.cmake`、`libs/*` | `practice::options` 这类带命名空间的别名，杜绝全局变量传参 |
| `target_compile_features` vs `CXX_STANDARD` | `AddExample.cmake` | 特性驱动 vs 标准驱动；示例里演示“最低要求”的陷阱 |
| `target_include_directories` + `$<BUILD_INTERFACE>`/`$<INSTALL_INTERFACE>` | `ProjectOptions.cmake` | 构建树与安装树用不同 include 路径 |
| `target_compile_definitions` + `$<CONFIG:Debug>` | `ProjectOptions.cmake` | 生成器表达式按配置注入宏，不用手写 if(CMAKE_BUILD_TYPE) |
| `$<COMPILE_LANGUAGE:CXX>` | `ProjectOptions.cmake` | 只对 C++ 生效的选项（混编 C 时不会误伤） |
| `PRIVATE` / `PUBLIC` / `INTERFACE` | `libs/*/CMakeLists.txt` | 依赖传播的三档语义，直接决定使用者能不能看到头文件 |
| `FILE_SET headers` | `libs/practice_support` | 3.23+ 文件集：头文件跟目标走，install 自动搬运 |
| `target_precompile_headers` | `libs/practice_support` | 预编译头，按开关启用 |
| `UNITY_BUILD` | `src/.../app_strbuf` | 合并编译单元加速，示例里演示开关差异 |
| `cmake_parse_arguments(PARSE_ARGV ...)` | `AddExample.cmake` | 函数参数解析（新式写法，能拿到位置参数） |
| `cmake_path(...)` | `AddExample.cmake` | 跨平台的路径运算（替代一堆 `get_filename_component`） |
| `list(TRANSFORM ... REPLACE ...)` | `AddExample.cmake` | 列表批量变换，函数式写法 |
| `file(GLOB_RECURSE ... CONFIGURE_DEPENDS)` + `list(FILTER ...)` | `src/CMakeLists.txt` | 自动收集源文件，同时排除多文件示例目录 |
| `add_subdirectory` + 目录级 `add_test` | `src/.../app_strbuf` | 局部构建与局部测试 |
| `check_cxx_source_compiles` + `cmake_push_check_state` | `CheckCompilerFeatures.cmake` | 配置期探测 `<print>`/`<format>` 是否可用 |
| `cmake_print_variables` | `PracticeSummary.cmake` | 调试/汇报时一行打印多个变量 |
| `cmake_language(DEFER CALL ...)` | `CMakeLists.txt` | 把汇总打印推迟到所有子目录处理完之后 |
| `set_property(GLOBAL ...)` | `AddExample.cmake` | 自定义全局属性收集示例清单，供 DEFER 汇总 |
| `set_property(TARGET ... PROPERTY FOLDER)` | `*` | 让 IDE 里的目标树分组 |
| `install(TARGETS ... EXPORT)` + `install(EXPORT ... NAMESPACE ...)` | `libs/*`、`ProjectOptions.cmake`、`Packaging.cmake` | 各目标自己登记导出集合，`Packaging.cmake` 统一翻译成带 `practice::` 命名空间的 Targets 文件 |
| `write_basic_package_version_file` / `configure_package_config_file` | `Packaging.cmake` | 生成 `ModernCppPracticeConfig.cmake`，支持 `find_package(... 0.2 REQUIRED)` |
| `GNUInstallDirs` | `Packaging.cmake` | 安装路径用 `CMAKE_INSTALL_LIBDIR` 等标准变量 |
| `add_test` / `set_tests_properties` | `AddExample.cmake`、`tests/` | 标签、超时、正则断言，全部汇总到 ctest |
| `CMakePresets.json` v6 | `CMakePresets.json` | configure / build / test / **workflow** 四类预设，命令行与 VSCode 共用 |
| `cmake --workflow --preset <名字>` | `CMakePresets.json` | configure+build+test 串成一条命令，CI 友好 |

### 示例输出断言（`// expect:`）

源文件头部两行注释会被 `practice_add_example()` 在**配置期**读取，`expect` 直接变成
CTest 的 `PASS_REGULAR_EXPRESSION`，所以 `ctest` 不只看“程序有没有崩”，还看“输出对不对”。

### install / export / find_package（默认关闭，用来学打包）

```bat
cmake --preset clang-cl-release -DPRACTICE_ENABLE_INSTALL=ON
cmake --build --preset clang-cl-release
cmake --install build\clang-cl-release --prefix build\install\clang-cl-release

:: 另一个工程（samples/consume）把它当普通第三方库用
cmake -S samples\consume -B build\consume -G Ninja ^
      -DCMAKE_BUILD_TYPE=Release -DCMAKE_CXX_COMPILER=clang-cl ^
      -DCMAKE_PREFIX_PATH=%CD%\build\install\clang-cl-release
cmake --build build\consume
```

装完的树形：`lib/practice_support.lib` + `include/practice/support.hpp` +
`lib/cmake/ModernCppPractice/{Config,ConfigVersion,Targets,Targets-release}.cmake`。
消费方只要 `find_package(ModernCppPractice 0.2 REQUIRED)` 再
`target_link_libraries(app PRIVATE practice::support)`。

> MSVC/clang-cl 下 Debug 与 Release 的 `_ITERATOR_DEBUG_LEVEL` 不同，**库和程序必须同配置**
> 否则链接报 `mismatch detected for '_ITERATOR_DEBUG_LEVEL'`。

---

## 9. 已收录的示例（读一章、跑一个）

| 章节 | 文件 | 标准 | 演示内容 |
| --- | --- | --- | --- |
| 第1章 新基础类型 | `src/ch01_basic_types/ex01_char_types.cpp` | c++20 | `char8_t`/`char16_t`/`char32_t`、UTF-8 字面量 |
| 第3章 auto | `src/ch03_auto/ex01_auto_basics.cpp` | c++17 | 占位符推导、引用/指针退化、decltype(auto) 对照 |
| 第6章 右值引用 | `src/ch06_rvalue_ref/ex01_move_semantics.cpp` | c++11 | 移动构造/移动赋值、std::move、被搬空的对象状态 |
| 第7章 lambda | `src/ch07_lambda/ex01_lambda_basics.cpp` | c++17 | 捕获列表、mutable、泛型 lambda、初始化捕获 |
| 第9章 列表初始化 | `src/ch09_list_init/ex01_list_init.cpp` | c++11 | 花括号初始化、窄化转换报错、initializer_list |
| 第17章 range for | `src/ch17_range_for/ex01_range_for.cpp` | c++17 | 三种遍历写法、引用 vs 拷贝、结构化绑定 |
| 第20章 结构化绑定 | `src/ch20_structured_binding/ex01_structured_binding.cpp` | c++17 | 数组/pair/结构体、`auto&` 与 `auto` 的差别 |
| 第24章 三向比较 | `src/ch24_spaceship/ex01_compare.cpp` | c++20 | `<=>` 三种比较类别、`= default` 生成规则、NaN |
| 第33章 协程 | `src/ch33_coroutine/ex01_generator.cpp` | c++20 | 手写 `Generator<T>`、co_await/co_yield、惰性求值 |
| 第41章 概念和约束 | `src/ch41_concepts/ex01_concepts.cpp` | c++20 | requires 子句、concept 组合、约束重载 |
| 第6章（多文件示例） | `src/ch06_rvalue_ref/app_strbuf/main.cpp` | c++23 | 手写 `StrBuf` 类：拷贝/移动计数、NRVO、自移动赋值 |
| 自检 | `tests/selfcheck.cpp` | c++20 | `static_assert` 检查标准与库能力，`ctest` 里跑 |
| 随手实验 | `src/scratch/main.cpp` | c++23 | 空着的草稿区 |

其余 31 章目录已经建好，`chapters.tsv` 里有完整对照表；新建 `.cpp` 后用 `ex` 片段开局即可。

---

## 10. 想再快一点（可选）

- 状态栏 `Build` 只构建选中的目标，Ninja 增量编译通常 < 100 ms；改一个文件只重编一个目标。
- `build\<预设>\` 已经在 `.gitignore` 里；本工程所有配置都可以直接提交，换机器即用。
- 想全量加速：`-DPRACTICE_UNITY_BUILD=ON`（合并编译单元）或 `-DPRACTICE_ENABLE_PCH=ON`（默认开）。
- WSL / Linux 下同样能用：在 `CMakePresets.json` 里加一个 gcc/clang 预设即可，
  `cmake/AddExample.cmake` 与平台无关。
