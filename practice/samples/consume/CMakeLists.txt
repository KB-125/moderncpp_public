# =============================================================================
# samples/consume —— "另一个工程"如何消费安装好的 ModernCppPractice
# =============================================================================
# 这个目录**故意不** add_subdirectory 进主工程：它扮演第三方使用方，必须
# 通过 find_package 拿到库，才能验证 install/export 这条链路真的通了。
# 它只认两样东西：一个能被搜索到的安装前缀（CMAKE_PREFIX_PATH），
# 以及包名 ModernCppPractice。
# =============================================================================
cmake_minimum_required(VERSION 3.25...4.3)
project(ConsumePractice LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# find_package(ModernCppPractice 0.2 REQUIRED) 逐字解析一遍：
#   · ModernCppPractice      —— 包名。Config 模式下找 <包名>Config.cmake，
#                               本工程装出来的那个就是它。
#   · 0.2                    —— 版本要求。find_package 会先读同目录的
#                               ModernCppPracticeConfigVersion.cmake，
#                               由它决定 PACKAGE_VERSION_COMPATIBLE。
#                               该文件是 write_basic_package_version_file()
#                               用 COMPATIBILITY SameMajorVersion 生成的：
#                               请求 0.2、装有 0.2.0 → 通过；请求 0.3 → 拒绝。
#                               注意这里只写 0.2，装 0.2.0 也算满足（前缀匹配）。
#   · REQUIRED               —— 找不到就 FATAL_ERROR，而不是留个
#                               ModernCppPractice_FOUND=FALSE 让配置继续跑下去。
# 搜索顺序与候选目录模板不在这里重复：看下面第 43 行那段，完整版在
# cmake/Packaging.cmake 第 3.5 节。这里只记日常够用的一句话：
#   先看 <包名>_DIR（缓存，粘性最强），再看 <包名>_ROOT、CMAKE_PREFIX_PATH，
#   最后才轮到系统路径。
# 所以使用方只需要一条：
#   cmake -S samples/consume -B build/consume \
#         -DCMAKE_PREFIX_PATH=F:/.../practice/build/install/clang-cl-release
# 注意必须给 Windows 风格路径：这里跑的是原生 cmake.exe，MSYS 的 /f/... 形式它不认
# （实测 /f/... 直接 find_package 失败）。
# 另外：如果同一个前缀里同时存在 Debug 和 Release 两种配置的导入库，
# Targets-debug.cmake / Targets-release.cmake 各管一份，CMake 按
# CMAKE_BUILD_TYPE（或 --config）挑对应的 IMPORTED_LOCATION_<CONFIG>。
# 想看 find_package 到底试了哪些路径：加 -DCMAKE_FIND_DEBUG_MODE=ON，
# 它会逐条打印"试了哪个前缀的哪个文件、为什么跳过"。
find_package(ModernCppPractice 0.2 REQUIRED)  # 靠 -DCMAKE_PREFIX_PATH=<安装目录> 找到

# 上面这一行的内部过程（完整版见 cmake/Packaging.cmake 第 3.5 节）：
#   1) 在 CMAKE_PREFIX_PATH / <PackageName>_DIR / 系统路径里找
#      <prefix>/lib/cmake/ModernCppPractice/ModernCppPracticeConfig.cmake；
#   2) 顺带 include 同目录的 ConfigVersion.cmake 做版本判定；
#   3) include 成功后，ModernCppPractice_FOUND=TRUE、ModernCppPractice_DIR
#      被写进 cache、ModernCppPractice_VERSION=0.2.0，并且 Targets.cmake 里的
#      IMPORTED 目标（practice::support、practice::options）已经存在。
# 排错口诀：先看 *_DIR（是不是还指着旧的安装目录），再看 CMAKE_PREFIX_PATH
# 是不是 Windows 风格路径，最后才怀疑包本身。

add_executable(consume main.cpp)
# practice::support 是 Targets.cmake 里 create 出来的 IMPORTED 目标：
# 链接它就自动带上 include 路径、-std 要求、PRACTICE_HAS_* 宏，
# 以及传递依赖 practice::options 的整套编译选项 —— 使用方一行都不用重复写。
# 这也是 CMake 推荐的"只链目标、不链文件路径"的最终回报。
target_link_libraries(consume PRIVATE practice::support)
