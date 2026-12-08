# =============================================================================
# libs/ —— 可复用的非示例代码
#
# 这里的库不是"练习内容"，而是示例会用到的公共设施。放进独立目录的目的：
# 演示 add_subdirectory 造成的目录作用域隔离，以及"库 -> 示例"的依赖方向
# （src/ 依赖 libs/，绝不允许反过来）。
#
# ── 目录作用域（directory scope）到底隔离了什么 ────────────────────────────
# add_subdirectory(x) 会新建一个"目录作用域"：
#   · 变量：子目录里 set(VAR ...) 只影响子目录及其后代，除非用 PARENT_SCOPE
#     或 CACHE 变量回传 —— 所以这里的 include(GNUInstallDirs) 不会把
#     CMAKE_INSTALL_LIBDIR 泄漏到 src/（反过来，src/ 也用不到它）；
#   · 目标：**不隔离**。add_library 建的目标是全局可见的，子目录里定义的
#     practice_support，顶层和 src/ 里都能直接 target_link_libraries 引用。
#     目标名是全局唯一的，这也是各库都加 practice_ 前缀的原因；
#   · 属性：target_* 系列命令只作用于目标本身，与所在目录无关；
#     而 set_property(GLOBAL ...) 是全局的（本工程用它收集示例列表）。
# 一句话：作用域隔离的是"变量与 include 路径"，不是"目标"。
# =============================================================================
#
# ── 为什么 install 规则写在各库自己的文件里，而不写在这里 ───────────────────
# 现代 CMake 的约定是"谁定义目标，谁负责它的 install 规则"，好处是：
#   · 增删一个库只改它自己的目录，libs/CMakeLists.txt 不用跟着动；
#   · 某个库是否导出、装到哪，读它自己的文件就能看全，不用跨文件拼凑；
#   · OBJECT 库（practice_runtime）可以干脆不导出，而不影响其他库。
# libs/ 只负责"有哪些库"，不参与打包。打包的最后一步（install(EXPORT) 把
# 各库登记进同一集合、生成 Config/Targets.cmake）在顶层 include 的
# cmake/Packaging.cmake 里，条件是 PRACTICE_ENABLE_INSTALL=ON。
#
# 顺序上的事实：这两行必须先于顶层 include(Packaging) 执行吗？
# 严格说**不需要** —— install(EXPORT) 收集导出集合是在生成阶段完成的，
# 与 configure 阶段的书写顺序无关（这一点本工程实测验证过：把 install(EXPORT)
# 写在 add_subdirectory 之前也能配置成功）。这里保持"先建库、后打包"的顺序，
# 只是为了让依赖方向在纸面上顺读。

add_subdirectory(practice_support)   # STATIC：会被多个示例链接的真实库
add_subdirectory(practice_runtime)   # OBJECT：只提供编译好的对象文件
