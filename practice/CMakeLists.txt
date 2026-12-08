# =============================================================================
# 《现代C++语言核心特性解析》(谢丙堃) 配套练习工程
#
# 设计目标：在 src/ 下丢一个 .cpp 就得到一个独立可执行文件 + 一个 CTest 用例，
#           不写任何 CMake 代码；需要多文件时再用 app_* 子目录显式声明。
#
# 本文件是"现代 CMake 语法示例"，阅读顺序建议：
#   1. 本文件顶部的版本范围 / project() / option() / add_subdirectory()
#   2. cmake/ProjectOptions.cmake   接口目标 + 生成器表达式
#   3. cmake/AddExample.cmake       函数式目标生成 + 注释驱动元数据 + add_test
#   4. cmake/CheckCompilerFeatures.cmake   try_compile 能力探测
#   5. cmake/Packaging.cmake        install / export / find_package
#   6. cmake/PracticeSummary.cmake  cmake_language(DEFER) 收尾汇总
#
# ── install 相关的位置索引（本文件只放"调度"，规则都在各自目录里）─────────
#   cmake/ProjectOptions.cmake          practice_options 的 install（INTERFACE 库）
#   libs/practice_support/CMakeLists.txt  静态库 + FILE_SET headers 的 install
#   cmake/Packaging.cmake              install(EXPORT) / Config.cmake / 版本文件
#   总开关是 PRACTICE_ENABLE_INSTALL（默认 OFF，见第 38 行）；不开它时
#   install() 一处都不存在，`cmake --install` 无事可做。原理与命令序列见
#   cmake/Packaging.cmake 的注释，那里有完整的"装 + 用"演练。
# =============================================================================

# =============================================================================
# 机制速查（读下面的代码之前先建立这四个概念，后面每一行都能对上号）
# =============================================================================
#
# A. CMake 只有"四个阶段"，命令分属不同阶段 —— 混淆阶段是 90% 困惑的来源
#    ① configure：执行所有 CMakeLists.txt（本文、子目录、被 include 的 .cmake），
#       声明目标、算变量、跑 try_compile。此阶段**不编译任何 C++ 代码**。
#    ② generate：写出构建文件（build.ninja / .vcxproj / Makefile），同时：
#         · 求值所有 $<...> 生成器表达式；
#         · 物化 install(EXPORT) 的 Targets.cmake、CTestTestfile.cmake；
#         · 把 add_test(COMMAND <目标名>) 换成可执行文件绝对路径。
#       此阶段仍然不编译。
#    ③ build：ninja/msbuild 调编译器，产生 .obj/.exe/.lib。
#    ④ install/package：执行 cmake_install.cmake，把文件复制到前缀目录。
#    命令归属举例：add_executable/target_* 属于①；$<CONFIG:...> 属于②；
#    install(...) 是①登记、④执行；add_test 是①登记、②落盘、③之后由 ctest 执行。
#
# B. 两种作用域：目录作用域（变量）+ 全局（目标）
#    · 变量：目录作用域向下继承。子目录 add_subdirectory() 能读到父目录的变量，
#      自己 set() 只影响自己及其子目录；函数有独立作用域（默认拷贝，改外面要
#      PARENT_SCOPE）；include() 则**不新建作用域**（所以在被 include 的 .cmake 里
#      set() 会直接落在调用方目录）。
#    · 目标：一旦 add_executable/add_library 就全局可见，与在哪个子目录创建无关 ——
#      所以 target_link_libraries 可以链接"兄弟目录刚建的目标"，不需要任何导出。
#      目标属性（compile options / include dirs）不继承，只能靠 target_* + PUBLIC
#      显式传播（见 cmake/ProjectOptions.cmake 的三元组表）。
#
# C. 策略（policy）与版本范围
#    cmake_minimum_required(VERSION x...y) 同时做两件事：卡最低版本、把
#    "CMakePolicyVersion" 定在 y，从而决定一批 CMPxxxx 策略的默认行为（旧行为
#    还是新行为）。所以版本号不只是"能不能跑"，还决定语义。子目录不要再写
#    这条命令，否则会把策略集降回旧版本，出现莫名其妙的兼容警告。
#
# D. 本工程的"一个入口，多条支线"
#    cmake --preset <p>            → ①+②（读 CMakePresets.json 的 cacheVariables）
#    cmake --build --preset <p>    → ③
#    ctest --preset <p>            → 跑测试
#    cmake --workflow --preset <p> → 上面三步串起来（workflowPresets）
#    cmake --install build/<p>     → ④（需 PRACTICE_ENABLE_INSTALL=ON）
#    CMAKE_EXPORT_COMPILE_COMMANDS → 生成 compile_commands.json，喂给 clangd/IDE
#
# =============================================================================

# 版本范围：
#   下界 3.25 = 本工程用到的最新命令（cmake_language(DEFER)、FILE_SET 之前的
#               兜底），低于它会直接报错；
#   上界 4.3  = 已在该策略集下验证过。CMake 4.x 用 CMakePolicyVersion 决定行为，
#               写上界比"只写下界"更能表达"我在哪个版本上调过"。
#
# 这里的 "...4.3" 不是"兼容到 4.3 为止"，而是"策略集已知到 4.3"：范围内不报警告，
# 超出上界（例如 5.0）会给 author warning，提示你该复查策略了。它同时决定
# cmake_minimum_required 引入的 CMakePolicyVersion —— 影响一批策略的默认行为
# （如 CMP0126 的 set(CACHE) 语义、CMP0135 的下载时间戳）。所有子目录若想沿用
# 同一套策略，就不要在子目录里再写 cmake_minimum_required（本工程只有顶层写）。
cmake_minimum_required(VERSION 3.25...4.3)

# project() 至少要提供 NAME 与 LANGUAGES；顺便声明 VERSION，因为
#   · 它会设置 PROJECT_VERSION / ModernCppPractice_VERSION（0.2.0），
#   · cmake/Packaging.cmake 的 write_basic_package_version_file(VERSION ${PROJECT_VERSION})
#     直接用它生成版本文件 —— 于是"工程版本"和"包版本"永远一致，不用手工同步。
# LANGUAGES CXX 只启用 C++，跳过 C 编译器探测（configure 更快，也不会误判）。
# DESCRIPTION / HOMEPAGE_URL 会写进生成的 Config 文件注释里，纯元数据。
project(ModernCppPractice
        VERSION 0.2.0
        DESCRIPTION "Practice sandbox for Modern C++ (Xie Bingkun)"
        HOMEPAGE_URL "https://github.com/"
        LANGUAGES CXX)

# ---------------------------------------------------------------------------
# 工程级选项（option() 会生成同名 BOOL cache 变量，cmake -D 或 preset 都能改）
# ---------------------------------------------------------------------------
# option(<name> <描述> <默认值>) 的语义要点：
#   · 生成的是 **cache 变量**：值写进 CMakeCache.txt，重跑 configure 会保留；
#   · 若命令行/preset 已经 -D<name>=ON，option() 不会覆盖它（已存在即沿用）；
#   · 若已存在同名**普通变量**，不同策略版本下行为不同（CMP0077），
#     本工程统一只用 option() 定义，不在别处 set 同名普通变量，避免歧义；
#   · 描述字符串会出现在 cmake-gui / cmake -LH 的列表里，写清楚"ON 会怎样"最有用。
option(PRACTICE_BUILD_EXAMPLES     "构建 src/ 下的参考示例目标"              ON)
option(PRACTICE_BUILD_MINE         "构建 mine/ 下自己写的练习目标"           ON)
option(PRACTICE_ENABLE_PCH         "为 practice_support 生成预编译头"        ON)
option(PRACTICE_UNITY_BUILD        "多文件示例启用 Unity 构建（合并编译单元）" OFF)
option(PRACTICE_STRICT_WARNINGS    "警告即错误（/WX）"                      OFF)
option(PRACTICE_ENABLE_CLANG_TIDY  "编译时顺带运行 clang-tidy"              OFF)
option(PRACTICE_ENABLE_INSTALL     "生成 install/export/find_package 规则"   OFF)

# ---------------------------------------------------------------------------
# 全局默认值
#   标准：C++23（单个示例可用 `// std: c++17` 降级，见 AddExample.cmake）
#   说明：这里用 CMAKE_CXX_STANDARD 而不是 target_compile_features，
#         因为 compile feature 与目标属性取"较高者"，用属性才能被单文件覆盖。
# ---------------------------------------------------------------------------
# 这四行是**目录作用域变量**，不是全局缓存：它们只影响本目录及其后
# add_subdirectory() 进来的子目录。所以：
#   · 子目录里可以再 set(CMAKE_CXX_STANDARD ...) 覆盖（本工程没这么做，
#     单文件覆盖走 AddExample.cmake 里的 target 属性，粒度更细）；
#   · CMAKE_CXX_STANDARD 与 practice_support 的 PUBLIC cxx_std_20 同时存在时，
#     实际生效的是两者中较高者（23），不会被库的 20 "拉低"。
# CMAKE_CXX_EXTENSIONS OFF 表示不用编译器方言（-std=c++23 而非 gnu++23），
# 可移植性更好；在要求 ON 的第三方代码面前可能不兼容，本工程统一 OFF。
set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# 所有可执行文件统一输出到 build/<preset>/bin
# 这是"变量默认值"，目标上的 RUNTIME_OUTPUT_DIRECTORY 属性会覆盖它
# （本工程若干文件里重复设置了同一个值，只是为了就地可读）。
# 注意它同样只对**本目录及子目录中创建的目标**生效，且必须在 add_subdirectory
# 之前设置 —— 目标一旦创建，属性就已按当时的值固化。
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")

# 给 clangd / cpptools 用的编译数据库（Ninja / Makefile 生成器才支持）
# 输出到 <build>/compile_commands.json；VS 生成器不支持它（会静默忽略）。
# 想精确控制输出路径也可以用 CMAKE_EXPORT_COMPILE_COMMANDS + 后处理，
# 但 clangd 默认就在构建目录找，够用。
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

# ---------------------------------------------------------------------------
# 自己写的模块目录加入 CMAKE_MODULE_PATH（之后 include(Xxx) 就能找到）
# 现代写法更推荐直接 include(cmake/Xxx.cmake) 的相对路径，这里两种都演示。
# ---------------------------------------------------------------------------
# include(Xxx) 的搜索顺序：先是 CMAKE_MODULE_PATH 里的每一级，再是 CMake 自带
# 模块目录（如 GNUInstallDirs、CMakePackageConfigHelpers 都在那里）。
# 用 list(APPEND) 而非 set 是为了不覆盖使用者可能已经加进来的路径 ——
# 这几乎是所有"把自己模块目录挂上去"的工程的正确写法。
#
# 关于 install 的实用技巧：想给一个内联模块（没有独立文件）也在安装树里可用时，
# 可以用 configure_file(<file> COPYONLY) 把它复制到 <build> 再 install(FILES ...)，
# 让使用方也 include 得到。本工程只 install 生成的 Config/Targets，用不到这招。
list(APPEND CMAKE_MODULE_PATH "${CMAKE_CURRENT_SOURCE_DIR}/cmake")

# CTest：定义 enable_testing()，并顺带提供 BUILD_TESTING 这个标准开关
include(CTest)
# CMake 自带的调试帮手：cmake_print_variables / cmake_print_properties
include(CMakePrintHelpers)

include(ProjectOptions)          # practice::options 接口目标
include(AddExample)              # practice_add_example()
include(CheckCompilerFeatures)   # try_compile 能力探测 -> PRACTICE_HAS_PRINT
include(PracticeSummary)         # 汇总函数（由下面的 DEFER 调用）

# ---------------------------------------------------------------------------
# 目标树：libs（可复用库）-> src（示例）-> tests（自检）
# ---------------------------------------------------------------------------
# 这里就是全部"目标来源"：4 个 add_subdirectory 加上 2 个已经 include 进来的
# 模块（ProjectOptions 建接口库、AddExample 只定义函数不建目标）。
# 顺序的硬约束只有一条：某目标被 target_link_libraries 引用时必须已经定义，
# 所以 libs/ 要先于 src/ 与 tests/。
add_subdirectory(libs)

# ── install/export 的位置与真实约束 ─────────────────────────────────────────
# 早先这里写的是"install/export 规则必须在库目标定义之后，顺序即依赖"。
# 实测下来这句话是**错的**，容易误导读者，这里改成准确表述：
#
#   install(TARGETS ... EXPORT X) 只是把目标"登记"进导出集合 X；
#   install(EXPORT X ...) 真正读取集合、生成 Targets.cmake，发生在**生成阶段**
#   （generate step），此时 configure 阶段的所有登记（无论写在前后）已经全部
#   完成。所以把 include(Packaging) 提到 add_subdirectory(libs) 之前，configure
#   依然成功 —— 本工程实测验证过这一点。
#
# 真正硬的约束是"导出集合的完整性"：被导出的目标，其 **PUBLIC/INTERFACE 依赖**
# 也必须在同一集合里，否则生成阶段直接失败（本工程实测报错原文）：
#   install(EXPORT "ModernCppPracticeTargets" ...) includes target
#   "practice_support" which requires target "practice_options" that is not in
#   any export set.
# 因为 practice::support PUBLIC 链接了 practice::options，两者必须同集合 ——
# 它们同集合不是靠"这里写了 install"，而是靠 ProjectOptions.cmake 与
# practice_support/CMakeLists.txt 里各自的 install(TARGETS ... EXPORT
# ModernCppPracticeTargets) 用了同一个集合名。
#
# 与"必须定义在前"容易混淆的是**另一类**约束：本文件里
#   if(PRACTICE_ENABLE_INSTALL) ... endif() 这种包围在 install(TARGETS) 外的
# 判断，要求 option 在该文件被 include 之前就已声明 —— 这就是 option() 放在
# 文件上半部分的原因。Packaging.cmake 里 `if(NOT PRACTICE_ENABLE_INSTALL) return()`
# 同理。至于它与 add_subdirectory(libs) 谁在前，纯粹是可读性选择。
include(Packaging)               # 默认 return()，只有 PRACTICE_ENABLE_INSTALL=ON 才生效

if(PRACTICE_BUILD_EXAMPLES)
  add_subdirectory(src)          # 挨个 glob 建目标 + 注册 CTest 用例
endif()

# mine/ 是你的练习区：同样的扫描规则，目标名加 mine_ 前缀，
# 与 src/ 参考示例互不干扰（详见 mine/README.md）
# 注意 if 与 mine/CMakeLists.txt 里的 return() 是**双重保险**：前者连
# add_subdirectory 都不做，后者保证即使有人无条件 add_subdirectory 也不建目标。
if(PRACTICE_BUILD_MINE)
  add_subdirectory(mine)
endif()

# BUILD_TESTING 由 include(CTest) 定义的 option 提供，默认 ON；
# 关掉它则 add_test() 全部失效（ctest 一条用例都没有），但目标照常构建。
# 本工程的 tests/ 装的是"环境自检"，与示例自带的用例是两批不同的 CTest 条目。
if(BUILD_TESTING)
  add_subdirectory(tests)
endif()

# ---------------------------------------------------------------------------
# 收尾：cmake_language(DEFER CALL ...) 把调用推迟到"当前目录处理完毕之后"，
# 所以下面这行虽然写在这里，实际执行时 src/ 下的示例已经全部注册完了。
# 这就是现代 CMake 取代"把汇总函数调用手工放在文件最后一行"的做法。
# ---------------------------------------------------------------------------
# 细节：DEFER 的默认调度点是"当前目录的 CMakeLists.txt 执行结束时"，不是
# "整个 configure 结束时"。因为这里就是顶层目录，当前目录结束 ≈ 全局结束，
# 效果上等同；若把同样的语句写在子目录里，它只会等到该子目录处理完。
# DEFER CALL 后面的函数名必须是已定义的命令（本文件上方已 include
# PracticeSummary.cmake），且参数按"命令名 + 参数"形式传，不要带括号。
cmake_language(DEFER CALL practice_print_capabilities)
cmake_language(DEFER CALL practice_print_summary)
