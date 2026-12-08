# =============================================================================
# Packaging.cmake —— install / export / find_package 三件套
# =============================================================================
#
# 这个文件回答一个问题：**怎么把 practice::support 变成别人能 find_package 的库。**
# 默认关闭（PRACTICE_ENABLE_INSTALL=OFF），因为它只对"库要给别人用"这件事有意义；
# 打开后本文件参与配置，其余目录里那些 `if(PRACTICE_ENABLE_INSTALL)` 包裹的
# install(TARGETS ...) 也才会生效。
#
# ── 0. 先建立心智模型：install 分三个阶段 ────────────────────────────────────
#
#   configure 阶段：install(...) 什么都不搬。它只是"登记"一段脚本片段，
#                    CMake 把它写进每个目录的 cmake_install.cmake。
#   build 阶段    ：照常产出 practice_support.lib；与 install 无关。
#   install 阶段  ：`cmake --install <build> [--prefix <dir>]` 依次执行各目录的
#                    cmake_install.cmake，把文件**复制**到 CMAKE_INSTALL_PREFIX。
#
# 所以：忘了 build 直接 --install 会报 "file INSTALL cannot find ... .lib"；
#      install 只是复制，不会编译，也不会替你下载依赖。
#
# ── 1. 装完之后磁盘上长这样（本机实测，clang-cl / Ninja / Debug） ────────────
#
#   <prefix>/
#   ├─ include/practice/support.hpp                     ← FILE_SET headers 搬来的
#   ├─ lib/practice_support.lib                         ← ARCHIVE（Windows 上的静态库）
#   └─ lib/cmake/ModernCppPractice/
#        ├─ ModernCppPracticeConfig.cmake               ← find_package 的入口（本文件生成）
#        ├─ ModernCppPracticeConfigVersion.cmake        ← 版本检查（write_basic_package_version_file）
#        ├─ ModernCppPracticeTargets.cmake              ← IMPORTED 目标定义（install(EXPORT) 生成）
#        └─ ModernCppPracticeTargets-debug.cmake        ← 每个配置一份，装的是 .lib 的路径等
#
# 四个 .cmake 的分工是本文件的核心，下面按生成顺序逐个解释。
#
# ── 2. 为什么这里没有 install(TARGETS ...) ─────────────────────────────────
#
# 现代 CMake 的惯例是"谁定义目标，谁写它的 install 规则"：
#   practice::options  → cmake/ProjectOptions.cmake（INTERFACE 库，只有用法要求，没有产物）
#   practice::support  → libs/practice_support/CMakeLists.txt（STATIC 库 + 头文件集）
# 它们通过同一个导出集合名 ModernCppPracticeTargets 汇总，最后由本文件
# install(EXPORT ...) 翻译成 Targets.cmake。这样某个库不参与导出时，只改它自己
# 的目录，不会把顶层搞乱；也不会出现"顶层列了一串目标、下面又定义了一串"的两份真相。
#
# 顺序（本文件在顶层 CMakeLists.txt 里位于 add_subdirectory(libs) 之后）：
#   install(EXPORT ...) 收集导出集合是在**生成阶段**完成的，所以严格来说先写后写
#   都能工作；这里放在 libs/ 之后，是为了让"依赖方向（libs → 打包）"一眼看得出来。
#   真正硬的约束不是顺序，而是下面这条。
#
# ── 3. 导出集合的硬约束：PUBLIC 依赖必须同集合 ─────────────────────────────
#
# practice_support 里有 `target_link_libraries(practice_support PUBLIC practice::options)`，
# PUBLIC 意味着"链接我的人也需要 options"。于是 options 必须和 support 进同一个
# 导出集合，否则生成阶段直接失败（实测报错原文）：
#
#   CMake Error: install(EXPORT "ModernCppPracticeTargets" ...) includes target
#   "practice_support" which requires target "practice_options" that is not in any
#   export set.
#
# 这也是 practice_runtime（OBJECT 库）没有 install 规则却不出错的原因：
# 它不被任何**被导出的**目标 PUBLIC 依赖，示例目标又不导出。
# 将来若让 practice::support 或 practice::options 依赖它，就必须补上
# install(TARGETS practice_runtime EXPORT ModernCppPracticeTargets ...)。
# =============================================================================

if(NOT PRACTICE_ENABLE_INSTALL)
  # 在顶层目录被 include() 时，return() 只结束本文件，不会中断整个配置。
  # 关闭状态下：不生成 install 规则、不生成 4 个 .cmake、`cmake --install` 无事可做。
  return()
endif()

# GNUInstallDirs：提供平台相关的安装子目录变量，避免把 "lib" / "bin" 硬编码。
#   CMAKE_INSTALL_BINDIR    可执行文件（Windows: bin，POSIX: bin）
#   CMAKE_INSTALL_LIBDIR    库（Windows: lib，多数 Linux 发行版: lib 或 lib64）
#   CMAKE_INSTALL_INCLUDEDIR 头文件（include）
#   CMAKE_INSTALL_DATADIR / _DATAROOTDIR / _DOCDIR ...
# 它们全部是相对 CMAKE_INSTALL_PREFIX 的**相对路径**，install 时才拼成绝对路径。
# 注意：这些变量由 include(GNUInstallDirs) 定义，所以每个用到它们的文件都要 include
# （本文件与 libs/* 都各自 include 了一次，这是允许且推荐的，模块内部有防重入）。
include(GNUInstallDirs)
# CMakePackageConfigHelpers：write_basic_package_version_file() 与
# configure_package_config_file() 两个"生成包配置文件"的工具都在这里。
include(CMakePackageConfigHelpers)

# ---------------------------------------------------------------------------
# 3.1 install(EXPORT ...)：把导出集合翻译成 Targets.cmake
# ---------------------------------------------------------------------------
#   EXPORT <集合名>  —— 与各目录 install(TARGETS ... EXPORT <同一个名字>) 对应；
#                       集合里有哪些目标，是全体 install(TARGETS) 调用累加的结果。
#   NAMESPACE        —— 给每个导入目标加前缀。库内部叫 support（EXPORT_NAME 决定），
#                       导出后就叫 practice::support，与源码树里的 ALIAS 同名 ——
#                       使用者不需要区分"源码内"与"安装后"两套名字。
#   DESTINATION      —— 生成的 .cmake 装到哪；惯例是 <libdir>/cmake/<PackageName>/，
#                       因为 find_package 会按这个模式搜索（见 samples/consume）。
# 生成的文件里是 `add_library(practice::support STATIC IMPORTED)` 加一堆
# INTERFACE_* 属性、以及 IMPORTED_LOCATION_<CONFIG>（.lib 的真实路径）。
# 注意 INTERFACE_INCLUDE_DIRECTORIES 里出现的是 ${_IMPORT_PREFIX}/include ——
# 安装树里没有源码路径，所以 ProjectOptions/practice_support 里那对
# $<BUILD_INTERFACE:...> / $<INSTALL_INTERFACE:...> 到此才见分晓。
install(EXPORT ModernCppPracticeTargets
        FILE ModernCppPracticeTargets.cmake
        NAMESPACE practice::
        DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/ModernCppPractice)

# ---------------------------------------------------------------------------
# 3.2 版本文件：让 find_package(ModernCppPractice 0.2) 能做版本检查
# ---------------------------------------------------------------------------
# 它只设置 PACKAGE_VERSION / PACKAGE_VERSION_COMPATIBLE / PACKAGE_VERSION_EXACT，
# 由 find_package 自己读取并决定是否接受这个包。
# COMPATIBILITY 的四个取值（语义差异很容易记混，这里写清楚）：
#   AnyNewerVersion  —— 装的版本 >= 请求的版本就接受（最宽松）
#   SameMajorVersion —— 主版本必须相同，且装的 >= 请求的（本工程用这个：
#                       0.x 阶段 API 随时会变，跨主版本不该被当成兼容）
#   SameMinorVersion —— 主次版本都相同
#   ExactVersion     —— 必须完全相同
# 实测逻辑（生成出来的文件里就是这样写的）：请求 0.2、装有 0.2.0 → 接受；
# 请求 0.3 → PACKAGE_VERSION_COMPATIBLE=FALSE → REQUIRED 时直接报错。
# 它生成在 **binary 目录**，因为这是构建产物，不进源码树。
write_basic_package_version_file(
  "${CMAKE_CURRENT_BINARY_DIR}/ModernCppPracticeConfigVersion.cmake"
  VERSION ${PROJECT_VERSION}
  COMPATIBILITY SameMajorVersion)

# ---------------------------------------------------------------------------
# 3.3 Config 文件：find_package 真正读取的入口
# ---------------------------------------------------------------------------
# 为什么不用 configure_file() 直接替换？因为 configure_package_config_file()
# 额外做了两件 find_package 世界里很重要的事：
#   1) 展开 @PACKAGE_INIT@ 宏包（PACKAGE_PREFIX_DIR、set_and_check、
#      check_required_components 都在里面），生成出来的文件头部有一大段注释标明
#      "本文件由 configure_package_config_file 生成，改动会被覆盖"；
#   2) 允许通过 PATH_VARS 传"需要转成相对路径的绝对路径"，并自动算出从安装位置
#      回到 prefix 的相对路径（本工程用不到，因为没有要导出的额外路径）。
# INSTALL_DESTINATION 必须与下面 install(FILES ...) 的 DESTINATION 一致，
# 否则算出来的 PACKAGE_PREFIX_DIR 层级会错，set_and_check 就会找不到文件。
configure_package_config_file(
  "${CMAKE_CURRENT_LIST_DIR}/ModernCppPracticeConfig.cmake.in"
  "${CMAKE_CURRENT_BINARY_DIR}/ModernCppPracticeConfig.cmake"
  INSTALL_DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/ModernCppPractice)

# ---------------------------------------------------------------------------
# 3.4 把上面两个"生成"的文件装走
# ---------------------------------------------------------------------------
# 注意这两个文件在 configure 阶段就已经生成到 ${CMAKE_CURRENT_BINARY_DIR}，
# 所以 install(FILES ...) 在生成阶段能看到它们；这一步不涉及任何编译产物。
# 三个 .cmake 必须装到**同一个目录**：Config.cmake 用相对路径 include 同目录的
# Targets.cmake，ConfigVersion.cmake 由 find_package 自动找同名文件。
install(FILES
        "${CMAKE_CURRENT_BINARY_DIR}/ModernCppPracticeConfig.cmake"
        "${CMAKE_CURRENT_BINARY_DIR}/ModernCppPracticeConfigVersion.cmake"
        DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/ModernCppPractice)

# ---------------------------------------------------------------------------
# 3.5 机制：find_package 在别的工程里到底做了什么（消费者视角）
# ---------------------------------------------------------------------------
# 前面几步都是"生产者"视角，这一节把 find_package 拆开讲。
#
# A. 两种模式，默认先 Module 后 Config
#    Module 模式：找 Find<PackageName>.cmake —— 先 CMAKE_MODULE_PATH，
#      再 CMake 自带 Modules/ 目录（例如 FindThreads.cmake）。这是"CMake 官方
#      或你手写一份查找脚本"的模式，老库（没有 Config 文件）只能这么找。
#    Config 模式：找 <PackageName>Config.cmake 或 <package-name>-config.cmake，
#      由**包自己**在安装时提供。本工程属于这一种。
#    顺序默认 Module → Config；set(CMAKE_FIND_PACKAGE_PREFER_CONFIG ON) 可反转；
#    也可以直接写死：find_package(X CONFIG) / find_package(X MODULE)。
#
# B. Config 模式的搜索过程（官方四步，压缩成"从哪些前缀里找哪个文件名"）
#    1) 前缀候选（按优先级，括号内是常见来源）：
#         <PackageName>_ROOT            变量或同名环境变量
#         <PackageName>_DIR             上一次成功的缓存值（**优先，而且会粘住**）
#         CMAKE_PREFIX_PATH             变量 + 环境变量，日常最常用
#         CMAKE_FRAMEWORK_PATH / CMAKE_APPBUNDLE_PATH / 系统路径
#    2) 在每个前缀下按固定后缀模板找**目录**，再在目录里找**固定文件名**：
#         <prefix>/(lib/<arch>|lib*|share)/cmake/<name>*/
#         <prefix>/(lib/<arch>|lib*|share)/<name>*/
#         <prefix>/(lib/<arch>|lib*|share)/<name>*/(cmake|CMake)/
#         <prefix>/<name>*/(cmake|CMake)/          （Windows 上常见）
#       本工程装到 lib/cmake/ModernCppPractice，正好命中第一条模板。
#    3) 两种拼法都认：<Name>Config.cmake 与 <lowercase>-config.cmake
#       （后者是 pkg-config 风格的兼容写法）。
#    4) 找到后 include() 那个文件；它再 include 同目录的 Targets.cmake，
#       "导入目标"这时才真正存在于内存中。
#
# C. 找到之后设置了哪些变量（排错就按这张表查）
#      <Name>_FOUND              TRUE/FALSE；REQUIRED 时 FALSE 直接 FATAL_ERROR
#      <Name>_CONFIG             命中的 Config 文件绝对路径
#      <Name>_DIR                "哪个前缀生效了"，**写进 cache**
#      <Name>_VERSION / _VERSION_MAJOR / _MINOR / _PATCH / _TWEAK / _COUNT
#      <Name>_CONSIDERED_CONFIGS / _CONSIDERED_VERSIONS  看过哪些候选
#    ⚠ 最常见的坑：<Name>_DIR 是缓存变量。换了安装前缀但这个变量还指着旧目录，
#      find_package 会继续用旧目录，甚至报"旧路径下找不到文件"。换前缀时：
#         cmake -U "*_DIR" ...      或者直接删 CMakeCache.txt
#      这就是"明明装了却找不到 / 明明换了却还用旧的"的头号原因。
#
# D. 版本文件怎么被使用（本工程由 write_basic_package_version_file 生成）
#    find_package(X 1.2) 时，CMake 先 include 同目录的 XConfigVersion.cmake，
#    并预置一组 PACKAGE_FIND_* 变量（PACKAGE_FIND_VERSION 等）。版本文件只需要
#    把结论写进三个变量：
#      PACKAGE_VERSION             本包实际版本
#      PACKAGE_VERSION_COMPATIBLE  是否**满足**请求（SameMajorVersion 等策略在此实现）
#      PACKAGE_VERSION_EXACT       是否**完全等于**请求（EXACT 请求时必须为真）
#    另有特殊值 PACKAGE_VERSION_UNSUITABLE（版本无法确定，等价于不兼容）。
#    find_package 只看 COMPATIBLE（以及 EXACT 请求下的 EXACT），别的都不看。
#
# E. 组件检查由 check_required_components 收尾
#    Config 文件末尾那句 check_required_components(ModernCppPractice) 展开后逐个
#    检查 ModernCppPractice_<comp>_FOUND；任一 REQUIRED 组件为 FALSE 就把
#    ModernCppPractice_FOUND 置 FALSE 并写 <Name>_NOT_FOUND_MESSAGE。
#    本工程暂没有组件，所以这句目前是"空转"，但它是模板的固定收尾，别删。
#
# F. 导入目标为什么能让使用方零配置
#    Targets.cmake 里生成的是 add_library(practice::support STATIC IMPORTED)，
#    随后灌入这几类属性：
#      IMPORTED_LOCATION_<CONFIG> / IMPORTED_IMPLIB_<CONFIG>  真实库文件
#      INTERFACE_INCLUDE_DIRECTORIES                          头文件目录
#      INTERFACE_COMPILE_FEATURES / INTERFACE_COMPILE_DEFINITIONS
#      INTERFACE_LINK_LIBRARIES                               传递依赖 practice::options
#    于是 target_link_libraries(app PRIVATE practice::support) 一行，就把"路径 +
#    标准 + 宏 + 编译选项"全带进来。库作者改目录结构，使用方一行都不用动 ——
#    这就是"链目标、不链路径"的最终兑现方式。
#
# G. 调试搜索过程：cmake -DCMAKE_FIND_DEBUG_MODE=ON ... 会逐条打印
#    "试了哪个前缀的哪个文件、为什么跳过"。找不到包时先开它，比猜快十倍。
#    想锁死范围就用 find_package(X CONFIG REQUIRED NO_DEFAULT_PATH) 配合
#    CMAKE_PREFIX_PATH，保证"只用我指定的那一份"。
# ---------------------------------------------------------------------------

# =============================================================================
# 4. 完整操作序列（装 + 用）
# =============================================================================
#   # 1) 配置时打开开关（或直接改 CMakeCache）
#   cmake --preset clang-cl-release -DPRACTICE_ENABLE_INSTALL=ON
#   # 2) 先构建，install 不会替你编译
#   cmake --build --preset clang-cl-release
#   # 3) 安装；--prefix 覆盖 CMAKE_INSTALL_PREFIX（preset 里的 installDir 也是这么用的）
#   cmake --install build/clang-cl-release --prefix build/install/clang-cl-release
#
#   # 4) 另一个工程把它当第三方库用：find_package 走 Config 模式搜索，
#   #    CMAKE_PREFIX_PATH 下会找 <prefix>/lib/cmake/<Name>/<Name>Config.cmake
#   cmake -S samples/consume -B build/consume -DCMAKE_CXX_COMPILER=clang-cl \
#         -DCMAKE_PREFIX_PATH=F:/.../build/install/clang-cl-release
#   cmake --build build/consume
#
# ── 5. 常见坑 ───────────────────────────────────────────────────────────────
# 1) Windows 上 CMAKE_INSTALL_PREFIX 的默认值是
#    "C:/Program Files (x86)/<PROJECT_NAME>"（本机实测为
#    C:/Program Files (x86)/ModernCppPractice）。不加 --prefix 就装到系统目录，
#    既需要管理员权限，也会污染机器 —— 所以一律显式给 --prefix。
# 2) 多配置生成器（Visual Studio / Xcode）install 时必须带 --config Debug|Release，
#    否则只有默认配置；本工程的 Ninja 预设是单配置，可以省略。
# 3) DESTDIR 环境变量可以再加一层"暂存根"，做打包（deb/msi/绿色包）时有用：
#    DESTDIR=stage cmake --install build/x --prefix /usr
# 4) CMake 没有内置的 uninstall 目标（它只会写 install_manifest.txt 记录装了什么）。
#    卸载 = 删安装目录；要精确删除，就照 install_manifest.txt 逐条删。
# 5) install(TARGETS) 只能安装**本工程定义**的目标；IMPORTED 目标装不了
#    （它们是别人给的，本来就没有产物）。示例/测试这类"可丢弃"的目标也不装 ——
#    本工程只有 practice::options 与 practice::support 进导出集合。
# =============================================================================
message(STATUS "practice: install rules enabled (prefix=${CMAKE_INSTALL_PREFIX})")
