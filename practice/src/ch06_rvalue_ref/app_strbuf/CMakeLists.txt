# =============================================================================
# app_strbuf —— 多文件示例（第6章 右值引用 / 移动语义）
#
# 单文件示例由 src/CMakeLists.txt 自动扫描，什么 CMake 都不用写；
# 只有"一个示例需要多个 .cpp / 需要自己的库"时才建 app_* 目录并写这个文件。
#
# 本文件演示的现代 CMake 用法：
#   - add_library(<name> OBJECT ...)：只编译不打包，对象文件按需复用
#   - target_include_directories(... PRIVATE ...)：内部头（strbuf.hpp）只对本目录可见
#   - target_link_libraries(app PRIVATE obj_lib)：3.12+ 直接链 OBJECT 库，
#     对象文件与用法要求一起传递（比 $<TARGET_OBJECTS:...> 更省事）
#   - target_compile_features(PRIVATE cxx_std_17)：单目标覆盖标准，且只影响自己
#   - set_target_properties(UNITY_BUILD ON)：把多个 .cpp 合并成一个编译单元，
#     减少重复解析头文件的成本；示例里故意打开，便于观察编译命令行变化
#   - 局部 add_test + PASS_REGULAR_EXPRESSION：示例自身即测试
#   - install：本文件**没有** install 规则 —— 示例不进安装树，理由见文末
#
# 为什么这里要手写 CMakeLists，而不是像别的示例那样被 glob 扫到？
#   cmake/AddExample.cmake 的 practice_glob_examples() 做两件事，靠正则把两类
#   示例分开：
#     1) GLOB_RECURSE 收 *.cpp，然后用 FILTER 排除路径里含 "/app_" 的文件 ——
#        即 app_* 目录里的 .cpp **不会**被当成"单文件示例"逐个建可执行文件；
#     2) 再 GLOB 一层 "*/app_*/CMakeLists.txt"，对每个这样的目录 add_subdirectory()
#        —— 于是本文件被 include 进来，整个目录由一个可执行文件 + 一个 OBJECT 库组成。
#   两条规则合起来的效果：只要目录名叫 app_xxx 并且里面放了 CMakeLists.txt，
#   就自动交给这个文件管理，不需要在 src/CMakeLists.txt 里登记。
#   （main.cpp 顶部的 "std: c++17" / "expect: app_strbuf ok" 标记因此在本目录
#     不生效 —— 那些标记只被 practice_add_example() 读取；这里的标准和测试
#     断言都在本文件里显式声明。）
# =============================================================================

# --- 内部实现库：strbuf.cpp 只编译一次 ---------------------------------------
#
# 为什么用 OBJECT 库而不是 STATIC？
#   · STATIC 会做一步"归档"（生成 strbuf_obj.lib），多一个中间文件、多一步链接；
#   · OBJECT 只产出 strbuf.cpp.obj，链接可执行文件时直接把对象文件并进去；
#   · 对"只有一个可执行文件要用它"的示例场景，OBJECT 是最轻的选择。
#   反过来，如果要给多个目标复用同一份实现，STATIC 更常规（OBJECT 库的
#   编译选项必须和使用方兼容，跨目标复用时容易踩坑）。
# 注意 add_library 这里写的是当前目录的 strbuf.cpp（相对路径），不是绝对路径 ——
# 相对路径由 CMAKE_CURRENT_SOURCE_DIR 解析，写在子目录 CMakeLists 里没有问题。
add_library(strbuf_obj OBJECT
  strbuf.cpp)

set_target_properties(strbuf_obj PROPERTIES
  # IDE 折叠分组（仅影响 VS/Xcode 的解决方案视图）
  FOLDER "examples/ch06"
  # PIC：位置无关代码。静态库要最终进共享库/可执行文件时建议打开；
  # Windows 的 MSVC 基本忽略它（-fPIC 在 PE 上没有概念），POSIX 上才有效。
  POSITION_INDEPENDENT_CODE ON)

# strbuf.hpp 不属于安装/公开接口，用普通 include 目录（PRIVATE 语义）
#
# 对比 practice_support：那里用 PUBLIC + BUILD_INTERFACE/INSTALL_INTERFACE，
# 因为头文件要随库发布；这里 PRIVATE + 绝对路径，因为 strbuf.hpp 只是本示例的
# 实现细节（main.cpp 和 strbuf.cpp 都在同一目录，靠 #include "strbuf.hpp" 也能
# 找到，显式列出目录是为了让"内部头"这件事在 CMake 里可见）。
# 用绝对路径而不是 "." 是习惯：目标的源文件/包含目录尽量用绝对路径，避免不同
# 调用层级下相对路径解析歧义（CMake 会按每个目标的源目录解析相对路径，但显式写
# ${CMAKE_CURRENT_SOURCE_DIR} 更不容易误解）。
target_include_directories(strbuf_obj PRIVATE
  "${CMAKE_CURRENT_SOURCE_DIR}")

# PRIVATE cxx_std_17：只给这一个目标设标准，不传播给使用方。
# 为什么这里不用顶层统一设置的 C++23？本示例刻意停在 C++17（对应"移动语义"那章
# 的教学顺序），而 main.cpp 里用了 C++17 才有的 if constexpr/结构化绑定之类，
# 用 17 足够。由于是 PRIVATE，app_strbuf 自己的标准不受影响（它继承顶层的 23）。
# 注意 PRIVATE 的 feature 也会参与"编译这个目标时的标准求解"，只是不向外传播。
target_compile_features(strbuf_obj PRIVATE cxx_std_17)
# PRIVATE 链接 practice::options：只为本目标拿编译选项（/W4、-Wall、宏），
# 不把 options 变成"链接 strbuf_obj 的人也必须接受"的要求。
target_link_libraries(strbuf_obj PRIVATE practice::options)

# --- 可执行文件：链接 OBJECT 库，对象文件自动并入 --------------------------
add_executable(app_strbuf
  main.cpp)

# target_link_libraries 里混写 OBJECT 库、STATIC 库、另一个 OBJECT 库，
# 是 3.12+ 的常规用法，CMake 会分别处理：
#   · OBJECT 库：把它的对象文件加入本次链接，同时继承它的 INTERFACE 用法要求；
#   · STATIC 库：正常作为链接输入（.lib/.a）；
#   · practice::runtime 也是 OBJECT 库（UTF-8 控制台初始化）。
# 老写法 `$<TARGET_OBJECTS:strbuf_obj>` 只能拿到对象文件，拿不到 include 目录，
# 所以现代写法优先用 target_link_libraries。
target_link_libraries(app_strbuf PRIVATE
  strbuf_obj              # OBJECT 库：源码 + 用法要求一起传递
  practice::support       # 公共静态库
  practice::runtime)      # OBJECT 库（UTF-8 控制台）

set_target_properties(app_strbuf PROPERTIES
  FOLDER "examples/ch06"
  # 统一输出到 <build>/bin，方便 ctest / 手工运行时找可执行文件；
  # 顶层已用 CMAKE_RUNTIME_OUTPUT_DIRECTORY 设过全局值，这里重复一次是显式的
  # 教学写法（子目录里也写一遍，读代码时不必回顶层确认）。
  RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
  # 仅对 Visual Studio 调试器生效：Ctrl+F5 时的工作目录设为源码目录，
  # 这样示例里用相对路径读的数据文件能找到。它**不影响** ctest ——
  # add_test 的工作目录默认是构建目录（见下）。
  VS_DEBUGGER_WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}")

# Unity 构建：把目标里的多个 .cpp 合并进少数几个编译单元（-j1 效果的反面）
# 注意：只能在"头和实现互相不冲突"时用，本例安全。用 option 全局开关演示。
# UNITY_BUILD_MODE BATCH 表示"按批合并"，默认批大小由 CMAKE_UNITY_BUILD_BATCH_SIZE
# 控制（默认 8）。对本例只有一个 .cpp 的 OBJECT 库其实没有收益，写在这里是为了
# 让读者能通过 `-DPRACTICE_UNITY_BUILD=ON` 对比编译命令行里 unity_*.cxx 的出现。
if(PRACTICE_UNITY_BUILD)
  set_target_properties(strbuf_obj PROPERTIES UNITY_BUILD ON UNITY_BUILD_MODE BATCH)
endif()

# 示例自身也可以是个测试：main 打印 "app_strbuf ok" 即算通过
#
# add_test(COMMAND app_strbuf) 里的 app_strbuf 是**目标名**，CMake 会自动替换成
# 可执行文件的真实路径（这就是为什么不用写 $<TARGET_FILE:app_strbuf>）。
# 两个容易踩的细节：
#   1) 工作目录：ctest 默认在**构建目录**（这里是 src/ch06_rvalue_ref/app_strbuf
#      对应的二进制定目录）运行，而不是源码目录，也不受 VS_DEBUGGER_WORKING_DIRECTORY
#      影响。示例若要读数据文件，得用 WORKING_DIRECTORY 参数显式指定。
#   2) PASS_REGULAR_EXPRESSION：一旦设置，测试的"通过"就由**正则是否匹配输出**
#      决定，而不再看进程退出码（除非同时设置 FAIL_REGULAR_EXPRESSION）。
#      这也是它和 practice_add_example 里自动生成的测试保持一致的写法。
# 标签 "examples;multi-file" 让 ctest -L multi-file 能单独跑多文件示例。
add_test(NAME "run/app_strbuf" COMMAND app_strbuf)
set_tests_properties("run/app_strbuf" PROPERTIES
  TIMEOUT 60
  LABELS "examples;multi-file"
  PASS_REGULAR_EXPRESSION "app_strbuf ok")

# =============================================================================
# 为什么这里没有 install()：
#   示例/可执行文件不进安装树 —— 安装树只放"给别的工程用的库"（practice::support
#   与 practice::options，见 cmake/Packaging.cmake 与 libs/ 下两个文件）。
#   把示例也装出去，会让 --prefix 下混入一堆练习程序，还带上对 practice::runtime
#   的依赖（它没有导出），得不偿失。
#   对照：libs/practice_support/CMakeLists.txt 的末尾有完整的 install(TARGETS ...)
#   示例 —— 那才是"库作者"该写的那一段。
# =============================================================================
