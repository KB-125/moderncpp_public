# =============================================================================
# practice_runtime —— OBJECT 库
#
# 教学要点：
#   OBJECT 库只把 .obj 编译出来，不打包成 .lib/.a。使用方有两种写法：
#     A) add_executable(app ... $<TARGET_OBJECTS:practice_runtime>)   ← 老写法
#     B) target_link_libraries(app PRIVATE practice_runtime)          ← 现代写法
#   推荐 B：它会把对象文件"和"用法要求（include 目录、编译选项）一起传下去，
#   A 只传对象文件，include 路径还得自己补。
#
#   典型用途：一段"只编译一次、多个目标共用"的初始化代码（控制台 UTF-8 设置、
#   崩溃处理、日志初始化……）。
#
# 本文件同时是"没写 install 的库长什么样"的对照样本：它不是漏写，而是有意的，
# 理由见文件末尾第 4 节 —— 那里也写清了"哪天要导出这个库，必须补哪几行"。
# =============================================================================

# ---------------------------------------------------------------------------
# 1. OBJECT 库的产物边界
# ---------------------------------------------------------------------------
# PUBLIC 的 cxx_std_20 是必须的：console.hpp 里用了 C++20 的东西（concepts 等），
# 而使用方要 #include 这个头，所以标准要求必须传播出去。
# 与 STATIC 的关键差别：OBJECT 目标**没有"库文件"这一实体**，构建树里只有
# CMakeFiles/practice_runtime.dir/src/console.obj 这样的对象文件。这直接决定了
# install 行为（见第 4 节）：没有 ARCHIVE 可装，只有可选的对象文件目录。
add_library(practice_runtime OBJECT
  src/console.cpp)

# ALIAS + EXPORT_NAME 同 practice_support：源码里 practice::runtime，
# 安装树里（若将来导出）也会是 practice::runtime。
add_library(practice::runtime ALIAS practice_runtime)
set_target_properties(practice_runtime PROPERTIES
  EXPORT_NAME runtime
  # 仅影响 IDE 解决方案分组，不参与构建。
  FOLDER "libs")

# ---------------------------------------------------------------------------
# 2. 用法要求：标准 + 头文件集 + include 目录（与 practice_support 完全同构）
# ---------------------------------------------------------------------------
# 这里仍写 PUBLIC 的 cxx_std_20：虽然 OBJECT 库不产出库文件，但它的**用法要求**
# 会随"链接"传播给使用方，使用方编译自己的 main.cpp 时就会带上 C++20。
target_compile_features(practice_runtime PUBLIC cxx_std_20)

# FILE_SET headers（CMake 3.23+）：登记头文件 + 自动贡献 include 路径。
# PUBLIC 让它们传播；TYPE HEADERS 让它们成为"可安装头文件集"（当前没装，
# 但一旦补上 install(TARGETS ... FILE_SET headers DESTINATION ...) 即刻生效）。
target_sources(practice_runtime
  PUBLIC
    FILE_SET headers
    TYPE HEADERS
    BASE_DIRS include
    FILES
      include/practice/console.hpp)

# 与 FILE_SET 冗余但保留：显式给出构建期绝对路径与安装期相对路径的配对，
# 与 practice_support 保持一致，读者对照看更容易理解。
target_include_directories(practice_runtime PUBLIC
  $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
  $<INSTALL_INTERFACE:include>)

# PUBLIC 链接 practice::options：本库的 .obj 是用 /W4、-Wall 那套选项编出来的，
# 使用方也应该拿到同一套（宏 PRACTICE_DEBUG_BUILD 之类必须一致，否则头文件里的
# 条件编译会和 .obj 里的实现分叉）。
target_link_libraries(practice_runtime PUBLIC practice::options)

# ---------------------------------------------------------------------------
# 3. 为什么这里没有 install(TARGETS ...)
# ---------------------------------------------------------------------------
# 不是因为忘了。导出集合的硬约束是"被导出的目标的 PUBLIC 依赖必须也在同一集合里"，
# 反过来**没有约束要求每个目标都必须导出**。practice_runtime 不被任何已导出的
# 目标 PUBLIC 依赖（practice::support 只依赖 options），示例与测试目标本身也不
# 导出，所以它完全可以只活在本工程的构建树里。
#
# 更实际的理由：OBJECT 库的"安装"语义很暧昧 —— 它没有库文件，真正能被消费的东西
# 是一堆对象文件，而对象文件能不能跨工程复用，取决于编译器、ABI、标准库版本
# 是否完全一致（比 .a 的约束还强）。把它留给"本仓库内共享编译产物"是最稳妥的用法。
#
# 若将来确实要导出它，需要补的是（示意，当前不启用）：
#   install(TARGETS practice_runtime
#           EXPORT ModernCppPracticeTargets
#           OBJECTS DESTINATION ${CMAKE_INSTALL_LIBDIR}/objects)   # 对象文件目录
#   并且导出后使用方依旧写 target_link_libraries(app PRIVATE practice::runtime)
#   —— CMake 会把对象文件和用法要求一起带过去；OBJECTS DESTINATION 决定这些
#   .obj 被复制到安装树的哪个位置（不写它也能导出，只是对象文件不落盘）。
# 另外注意：一旦 practice::support 或 practice::options 改为 PUBLIC 依赖本库，
# 上面这段就必须真的加上，否则 install(EXPORT) 会在生成阶段报
# "requires target ... that is not in any export set"。
# ---------------------------------------------------------------------------
# (无 install 规则：见上)
# ---------------------------------------------------------------------------
