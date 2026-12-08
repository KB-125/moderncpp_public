# =============================================================================
# tests/ —— 工程自检（不是"练习示例"，而是验证环境/工具链是否健康）
#
# 教学要点：
#   1. add_test() + set_tests_properties(... PASS_REGULAR_EXPRESSION ...)：
#      CTest 允许"看输出判断成败"，对没有断言框架的小工程特别省事。
#   2. 用 ctest --preset <preset> 或 cmake --workflow --preset <preset> 一起跑，
#      后者把 configure + build + test 串成一条命令（CMakePresets version 6）。
#   3. 依赖方向：tests 依赖 libs，绝不依赖 src/ 里的示例目标 —— 示例是"可丢弃"
#      的练习代码，不该成为测试的依赖。
#   4. 这里同样**没有 install**：测试程序只在本机跑，不进安装树（理由同示例）。
# =============================================================================
#
# add_test() 能生效的前提：顶层 CMakeLists.txt 里已经 include(CTest)。
# include(CTest) 做了两件事：
#   · 定义 option(BUILD_TESTING ON)，并让 add_test() 在 BUILD_TESTING=OFF 时被忽略
#     （`-DBUILD_TESTING=OFF` 等于一条测试都不注册）；
#   · 调用 enable_testing()，在构建目录里生成 CTestTestfile.cmake。
# 本工程的 add_test 分散在三处：这里、practice_add_example() 生成处、
# app_*/CMakeLists.txt 里。只要有 enable_testing()，它们都会被收进同一棵
# 测试目录树（每个含 add_test 的目录各生成一个 CTestTestfile.cmake），
# 顶层 cmake --build build --target test 或 ctest 就能一次跑全。

add_executable(practice_selfcheck
  selfcheck.cpp)

set_target_properties(practice_selfcheck PROPERTIES
  FOLDER "tests"
  # 与其他可执行文件统一输出到 <build>/bin。注意：这不是 add_test 的工作目录，
  # 只是为了手工运行时方便。
  RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")

# PRIVATE cxx_std_20：测试程序自己需要 20（selfcheck.cpp 里用了 concepts 等），
# 但不应该把"你需要 C++20"这件事传播给别人 —— 它不被任何人链接。
target_compile_features(practice_selfcheck PRIVATE cxx_std_20)
# 同时链 support 和 options：
#   support 提供被验证的实现（例如 practice::has_std_print() 的结果）；
#   options 只为拿那套编译选项与宏（其实 support 已 PUBLIC 依赖 options，
#   这里显式再写一次是"依赖显式化"的写法，也让本目标不依赖 support 的传递行为）。
# 如果将来 support 改成 PRIVATE 依赖 options，这一行仍然保证测试拿到同样的宏，
# 不会出现"库和测试对同一个宏理解不一致"的情况。
target_link_libraries(practice_selfcheck PRIVATE
  practice::support
  practice::options)

# 测试名用 "组/被测对象" 的形式，ctest -R selfcheck/ 就能筛出本目录全部用例。
# COMMAND practice_selfcheck 写目标名即可，CMake 会自动换成可执行文件的绝对路径。
add_test(NAME selfcheck/compiler-and-library COMMAND practice_selfcheck)
set_tests_properties(selfcheck/compiler-and-library PROPERTIES
  TIMEOUT 30
  LABELS "selftest"
  # 关键：设置 PASS_REGULAR_EXPRESSION 后，判定标准变成"输出里必须匹配这条正则"，
  # 进程退出码不再是唯一依据（返回 0 但不打印这句话，测试依然失败）。
  # 这让 selfcheck.cpp 可以只用 printf 而不引入任何测试框架。
  PASS_REGULAR_EXPRESSION "selfcheck ok")

# 额外一个"纯编译期"测试：确认实际生效的 C++ 标准不低于 20
#
# 用 `cmake -E echo` 当被执行的程序，演示"任何命令都能成为一条测试"：
# 好处是不用为它编译一个可执行文件；代价是 —— 注意看，它只**打印**标准值，
# 既没有 PASS_REGULAR_EXPRESSION 也没有退出码判断，所以这条测试永远通过，
# 实际上只是一个"把配置信息显示在 ctest 输出里"的脚手架。
# 想做真正的断言，可以二选一：
#   PASS_REGULAR_EXPRESSION "标准 = (2[0-9]|[3-9][0-9])"   ← 正则兜底
#   或写一个小 CMake 脚本用 if(CMAKE_CXX_STANDARD LESS 20) message(FATAL_ERROR) 判死。
# 保留成现在这样，是因为它示范的是"测试 = 命令 + 属性"，而不是"如何断言标准号"。
add_test(NAME selfcheck/cxx-standard
         COMMAND ${CMAKE_COMMAND} -E echo "标准 = ${CMAKE_CXX_STANDARD}")
set_tests_properties(selfcheck/cxx-standard PROPERTIES LABELS "selftest")

# =============================================================================
# 机制附录：CTest 是怎么把"散落各处的 add_test"收起来的
# =============================================================================
#
# 1. 三个层次：enable_testing() → CTestTestfile.cmake → ctest
#    enable_testing() 在**当前目录**生成 <build>/CTestTestfile.cmake，文件里记下
#    本目录的 add_test，以及 subdirs("<子目录>") 指向每个子目录的同名文件。
#    顶层调一次（include(CTest) 会替你调），整棵构建树就被串起来。实测本工程
#    顶层的 CTestTestfile.cmake 里有效内容只有四行：
#        subdirs("libs")   subdirs("src")   subdirs("mine")   subdirs("tests")
#    ctest 从构建根目录出发递归这些 subdirs —— 于是"glob 自动生成的示例测试"
#    与"tests/ 里手写的测试"被同一条命令覆盖。这就是**没有测试清单文件**的原因：
#    清单不是写出来的，是 enable_testing() 在生成阶段拼出来的目录树。
#
# 2. add_test 落到文件里长什么样（实测 src/CTestTestfile.cmake 摘录）
#      add_test([=[run/ch01_basic_types_ex01_char_types]=]
#               "F:/.../build/clang-cl-debug/bin/ch01_basic_types_ex01_char_types.exe")
#      set_tests_properties([=[run/...]=] PROPERTIES LABELS "examples"
#               PASS_REGULAR_EXPRESSION "9223372036854775808" TIMEOUT "60"
#               _BACKTRACE_TRIPLES ".../AddExample.cmake;294;add_test;...")
#    两个细节：
#      · COMMAND 写目标名时，生成阶段就替换成**绝对路径**（含 .exe），ctest
#        不依赖 PATH；写非目标命令（如 cmake -E echo）则原样保留、运行期再找。
#      · _BACKTRACE_TRIPLES 是 CMake 自动附加的"这个测试由哪几行生成"的调用链，
#        排查"这个测试是谁注册的"时极其有用（也能在 ctest --show-only=json-v1 里看到）。
#
# 3. 测试的工作目录 = 调用 add_test() 那个 CMakeLists.txt 对应的**二进制目录**。
#    本文件里的测试在 build/<preset>/tests 下跑，示例的在 build/<preset>/src/... 下跑；
#    与 RUNTIME_OUTPUT_DIRECTORY、VS_DEBUGGER_WORKING_DIRECTORY 全都无关。
#    测试真要读写相对路径的文件，显式设 WORKING_DIRECTORY 最稳妥。
#
# 4. 判定规则（按优先级，理解这五条就不会被"假通过"骗）
#      · 进程返回非 0                              → 失败（除非设了 WILL_FAIL）
#      · FAIL_REGULAR_EXPRESSION 命中输出           → 失败（即使返回 0）
#      · PASS_REGULAR_EXPRESSION 未命中输出         → 失败（即使返回 0）
#      · SKIP_REGULAR_EXPRESSION 命中输出           → 跳过（3.16+，返回码被忽略）
#      · 超时（TIMEOUT，未设置时默认 1500 秒）      → 失败
#    最大误区："返回 0 就算过"。一旦写了 PASS_REGULAR_EXPRESSION，返回 0 只
#    是必要条件，输出不匹配照样红。
#
# 5. 其他常用属性
#      LABELS          ctest -L 分组（本工程：examples / mine / selftest / multi-file）
#      TIMEOUT         秒；示例 60、自检 30，防止死循环把 CI 挂死
#      COST            调度权重，并行时大的先跑
#      RUN_SERIAL      不许与其他测试并行（抢独占资源时用）
#      RESOURCE_LOCK   资源互斥锁名，比 RUN_SERIAL 粒度细
#      FIXTURES_SETUP / FIXTURES_REQUIRED / FIXTURES_CLEANUP
#                      前置/后置测试（建库、起服务、清目录的标准做法）
#      DEPENDS         测试间顺序依赖（只影响顺序，不传递数据）
#      ENVIRONMENT     注入环境变量（PATH、LOCALE、TZ …）
#      ATTACHED_FILES  失败时一并输出的日志文件（CI 上很好看）
#
# 6. 命令行入口与差别
#      ctest -N                            只列不跑（确认名字与数量）
#      ctest -R run/ -j 8                  正则筛选 + 并行
#      ctest -L mine --output-on-failure   只跑练习区，失败时打印程序输出
#      ctest -C Release                    多配置生成器必须给配置
#      ctest --repeat until-pass:3         失败重试，对付偶发 flaky
#      cmake --build <dir> --target test   在构建目录跑 ctest，但**不会先编译**
#      cmake --workflow --preset <p>       按 CMakePresets 的 workflowPresets 跑
#                                          configure → build → test 一条龙
#    退出码：0 = 全过；8 = 有测试失败（CI 靠它判定）。
#
# 7. 成本模型（为什么本工程敢给每个示例都注册测试）
#    每条测试就是一次进程启动（毫秒级），十几个用例总共 1 秒左右；真正的成本
#    在编译，而编译与测试是两件事。示例测试的价值不在"覆盖率"，而在"每个示例
#    都必须能编译并跑出预期输出"—— 把教材式小程序的正确性变成构建系统自动
#    执行的门槛，而不是靠人记得去点一下。
# =============================================================================

