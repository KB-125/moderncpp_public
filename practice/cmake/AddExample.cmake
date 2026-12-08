# =============================================================================
# AddExample.cmake —— 把"一个 .cpp 文件"变成"一个可执行目标 + 一个 CTest 用例"
# =============================================================================
#
# 本文件的主题只有一个：**源文件怎么变成目标**。整个工程 90% 的 CMake 逻辑都在这里，
# 顶层 CMakeLists.txt 与 src/、mine/ 的子目录脚本都只是"调用方"。
#
# ── 0. 一张地图：源文件从哪来，到哪去 ────────────────────────────────────────
#
#   src/**/*.cpp ─────────┐
#                         │  practice_glob_examples()      （本文件，自动扫描）
#   mine/**/*.cpp ────────┘   file(GLOB_RECURSE)
#                                    │
#   src/**/app_*/CMakeLists.txt ─────┤   多文件示例：扫描器只 add_subdirectory()，
#   （目录名 app_ 开头，自带脚本）     │   里面的 add_executable 由人自己写
#                                    ▼
#                        practice_add_example()             （本文件，单个文件）
#                                    │
#              ┌─────────────────────┼──────────────────────────┐
#              ▼                     ▼                          ▼
#      add_executable()        add_test("run/<目标名>")    set_property(GLOBAL)
#      （1 个源文件）          （每个示例默认进 ctest）     （清单，供 DEFER 汇总打印）
#
# ── 1. 三条入口，对应三种"源文件组织方式" ────────────────────────────────────
#
#   1) 单文件示例：src/ch07_lambda/ex01_lambda_basics.cpp
#      → 自动扫描，一个 .cpp = 一个目标 = 一个测试，构建脚本一行不用改。
#        这是本工程的主线：加练习 = 新建文件，不碰 CMake。
#
#   2) 多文件示例：src/ch06_rvalue_ref/app_strbuf/{main.cpp, strbuf.cpp, strbuf.hpp}
#      → 目录名以 app_ 开头，目录内自带 CMakeLists.txt；扫描器只负责发现目录并
#        add_subdirectory()。为什么不让扫描器也处理多文件？因为"哪几个 .cpp 属于
#        同一个程序"这件事无法从文件名推断，必须由人显式声明（见该目录的注释）。
#
#   3) 手工调用：practice_add_example(SOURCE xxx.cpp LIBS ... ARGS ... NO_TEST)
#      → 想给单个示例额外链接库 / 加宏 / 传运行参数时用。目前只在 practice_glob_examples()
#        内部调用，但它是普通函数，任何子目录都能直接调。
#
#   参考区（src/）和练习区（mine/）共用这两个函数，差异只在调用时传的三个命名空间
#   参数（见 src/CMakeLists.txt 与 mine/CMakeLists.txt）：
#     src/  → 目标名 ch06_rvalue_ref_ex01_move       FOLDER examples/…  标签 examples
#     mine/ → 目标名 mine_ch06_rvalue_ref_ex01_move  FOLDER mine/…      标签 mine
#   目标名、IDE 分组、ctest 标签三者同源，所以"只看自己的东西"在任何入口都成立
#   （状态栏敲 mine_、解决方案树 mine/、ctest -L mine）。
#
# ── 2. 为什么敢用 file(GLOB) 收集源文件（CMake 官方不推荐） ──────────────────
#
# 官方文档明确写着：不要用 file(GLOB) 列出源文件，因为"新增/删除文件不会触发重新
# 配置，构建系统会漏掉新文件"。本工程反着来，前提与代价都写清楚：
#
#   * 前提：每次都带 CONFIGURE_DEPENDS。CMake 会把这次 glob 的结果记进
#     build/<preset>/CMakeFiles/VerifyGlobs.cmake（里面甚至标了是哪一行归档的），
#     并生成一条构建前置规则（Ninja 下的目标名是 VERIFY_GLOBS）。每次构建前先跑
#     这个脚本比较"当前目录内容 vs 上次记录"，变了就 touch cmake.verify_globs，
#     进而触发 cmake 重跑。构建日志里那行 "Re-checking globbed directories..."
#     就是它干的活。
#   * 代价：每次构建多一次目录遍历（本工程几百个文件，毫秒级）。
#   * 收益：几百个练习文件，不可能每个都手写 add_executable + add_test + 属性；
#     而"扔个 .cpp 就能跑"正是这个工程存在的意义。
#   * 边界（很重要）：glob 只用于"发现要编译的源文件"，绝不用于
#     install(FILES ...)、打包清单之类"安装时必须确定的文件列表"。原因：
#     CONFIGURE_DEPENDS 保的是**构建正确**，install 规则本身不会因为文件变化而
#     重新配置，列表一旦漏项是静默的。所以安装/导出那部分（Packaging.cmake、
#     libs/practice_support）全部是显式文件集 FILE_SET，一个 glob 都没有。
#   * 另一个边界：CONFIGURE_DEPENDS 只监视"文件集合"，不监视文件内容。只改
#     `// std:` / `// expect:` 这两行注释里**已经存在的值**不会触发重新配置
#     （集合没变），需要手动 configure 一次 —— README 里那条注意事项说的就是这个。
#
# ── 3. 目标名的唯一真源 ─────────────────────────────────────────────────────
#
# 全工程没有第二处计算目标名，IDE 状态栏、ctest、README 表格都依赖这里的规则：
#   src/ch06_rvalue_ref/ex01_move.cpp  → ch06_rvalue_ref_ex01_move
#   src/scratch/main.cpp               → scratch              （main.cpp 取目录名）
#   mine/ch06_rvalue_ref/ex01_move.cpp → mine_ch06_rvalue_ref_ex01_move
#     （PREFIX 最后拼，所以 mine/ 与 src/ 天然分属两个命名空间，绝不会撞名）
# =============================================================================

# ---------------------------------------------------------------------------
# 3.1 注释驱动的元数据：// std: c++NN   与   // expect: 期望输出正则
# ---------------------------------------------------------------------------
# 目的：让"这个示例用哪个标准""跑起来该输出什么"跟着源文件走，而不是散落在
# CMake 里。收益是一个文件拿走就能独立看懂；代价是元数据必须写在文件开头。
#
# 输出参数（CMake 没有返回值，靠调用方传变量名进来赋值）：
#   out_std    → "17" 这样的两位数字；没有标记则空字符串
#   out_expect → 期望出现在程序输出里的正则片段；没有标记则空字符串
function(practice_read_markers abs_src out_std out_expect)
  set(_std "")
  set(_expect "")

  # LIMIT 1024：只读前 1KB。为什么敢截断？元数据约定写在文件头部（许可证注释之后），
  # 而且 configure 阶段要给几百个文件各读一次，整文件读会明显拖慢配置。
  # 副作用：标记写在 1KB 之外（比如函数深处）不会被读到，且**不会报错**。
  file(READ "${abs_src}" _head LIMIT 1024)

  # CMake 的正则（POSIX 扩展）不支持 {n} 量词，所以"两位数字"只能写 [0-9][0-9]。
  #
  # 转义有两层，必须分开数：
  #   第一层是 CMake 字符串本身：引号里 \t \r \n 会变成真正的制表/回车/换行，
  #                               \\ 会变成一个反斜杠；
  #   第二层才是正则：正则里 \+ 表示字面量加号（裸 + 是"重复一次以上"）。
  # 于是：
  #   源码里写 [ \t]     → CMake 替换成"空格或制表符" → 正则按字符类理解，正确；
  #   源码里写 c\\+\\+   → CMake 得到 c\+\+          → 正则理解为字面量 "++"，正确；
  #   源码里写 c\\\\+    → CMake 得到 c\\+           → 正则理解为"反斜杠重复"，
  #                        匹配不到 "c++"，而且**不报错**，只是静默匹配失败，
  #                        结果是所有 `// std:` 标记都被当成"没写"。
  # 这就是"双层转义"唯一容易踩的坑：多转义一层不会报错，只会悄悄失效。
  if(_head MATCHES "std:[ \t]*c\\+\\+([0-9][0-9])")
    set(_std "${CMAKE_MATCH_1}")
  endif()

  # [^\r\n]+ 一次吃到行尾：避免 expect 后面不小心带出的空白混进正则。
  # 这两个 \r \n 是 CMake 字符串层的转义（换成真正的回车/换行字符），
  # 再交给正则当字符类里的"排除项"，所以不需要写成 \\r\\n。
  # 注意 expect 的内容会被原样交给 ctest 的 PASS_REGULAR_EXPRESSION，
  # 所以里面写括号/星号就是正则语义；写普通中英文则无需转义。
  if(_head MATCHES "expect:[ \t]*([^\r\n]+)")
    set(_expect "${CMAKE_MATCH_1}")
    string(STRIP "${_expect}" _expect)
  endif()

  # 函数作用域默认是"拷贝"，想改调用方的变量必须显式 PARENT_SCOPE。
  # 变量名由 ${out_std} / ${out_expect} 展开得到，这是 CMake 版的"输出参数"。
  set(${out_std} "${_std}" PARENT_SCOPE)
  set(${out_expect} "${_expect}" PARENT_SCOPE)
endfunction()

# ---------------------------------------------------------------------------
# 3.2 practice_add_example()：一个源文件 → 一个目标 + 一个测试
# ---------------------------------------------------------------------------
# practice_add_example(SOURCE <相对或绝对路径>
#                      [BASE_DIR <基准目录>]   默认 ${PROJECT_SOURCE_DIR}/src
#                      [PREFIX <目标名前缀>]   默认空（mine/ 传 mine_）
#                      [GROUP <FOLDER 前缀>]   默认 examples（mine/ 传 mine）
#                      [LABEL <CTest 标签>]    默认 examples（mine/ 传 mine）
#                      [LIBS <目标...>]        额外链接的库（默认已含 practice::options）
#                      [DEFINITIONS <宏...>]   额外宏
#                      [ARGS <运行时参数...>]  传给 add_test 的命令行参数
#                      [NO_TEST])              只建目标，不进 ctest
function(practice_add_example)
  # ── 参数解析 ─────────────────────────────────────────────────────────────
  # cmake_parse_arguments(PARSE_ARGV <起始下标> <前缀> <开关> <单值关键字> <多值关键字>)
  #   PARSE_ARGV 0 = 从第一个实参开始解析（函数内没有 ARGV0/ARGN 那套历史包袱，
  #   并且能正确处理"参数值里带分号""参数值以 - 开头""参数值为空"这些坑）。
  #   本函数没有开关型参数，所以第三组给空串 ""。
  #   SOURCE/BASE_DIR/... 是单值关键字（后一个关键字出现即终止）；
  #   LIBS/DEFINITIONS/ARGS 是多值关键字（可以跟一串，直到遇到下一个关键字）。
  cmake_parse_arguments(PARSE_ARGV 0 _a ""
    "SOURCE;BASE_DIR;PREFIX;GROUP;LABEL"
    "LIBS;DEFINITIONS;ARGS")

  # 兼容 practice_add_example(some/file.cpp) 这种位置参数写法：
  # 没有被任何关键字认领的实参都落在 _a_UNPARSED_ARGUMENTS 里。
  if(NOT _a_SOURCE AND _a_UNPARSED_ARGUMENTS)
    list(GET _a_UNPARSED_ARGUMENTS 0 _a_SOURCE)
  endif()
  if(NOT _a_SOURCE)
    message(FATAL_ERROR "practice_add_example(): 缺少 SOURCE")
  endif()

  # 默认值集中补齐：空字符串与"没传"等价，函数里统一处理掉，
  # 这样调用方（src/、mine/、tests/）不必重复写默认值。
  set(_base "${_a_BASE_DIR}")
  if(NOT _base)
    set(_base "${PROJECT_SOURCE_DIR}/src")
  endif()
  set(_prefix "${_a_PREFIX}")
  set(_group "${_a_GROUP}")
  if(NOT _group)
    set(_group "examples")
  endif()
  set(_label "${_a_LABEL}")
  if(NOT _label)
    set(_label "examples")
  endif()

  # ── 路径归一化 ───────────────────────────────────────────────────────────
  # 三个理由必须用 cmake_path 而不是字符串拼接：
  #   1) 相对路径要相对**调用方目录**解析，函数内部无法凭空知道调用方在哪，
  #      所以显式传 BASE_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}"。函数不新建
  #      目录作用域，CMAKE_CURRENT_SOURCE_DIR 在这里就是"谁调用的我"。
  #   2) NORMALIZE 消掉 `./`、`a/../b` 之类的冗余段，避免同一个文件因写法不同
  #      被当成两个源文件（Windows 上还涉及 / 与 \ 混用）。
  #   3) 3.20+ 的 cmake_path 语义清晰（ABS/RELATIVE/GET/REPLACE_…），
  #      取代了过去 get_filename_component 一堆模式参数 + string(REPLACE)。
  cmake_path(ABSOLUTE_PATH _a_SOURCE
             BASE_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}"
             NORMALIZE OUTPUT_VARIABLE _abs)
  if(NOT EXISTS "${_abs}")
    message(FATAL_ERROR "practice_add_example(): 找不到 ${_abs}")
  endif()

  # 相对 BASE_DIR 取路径，用来生成"干净"的目标名：
  #   src/  → ch06_rvalue_ref/ex01_move.cpp
  #   mine/ → 同样两段（不会出现 ../ 前缀，也不会把 F:/Learning/... 带进来）
  # 这一步是"目标名与磁盘布局解耦"的关键：目标名只依赖 BASE_DIR 之下的相对结构，
  # 工程整体挪到别的盘符/目录也不影响名字。
  cmake_path(RELATIVE_PATH _abs
             BASE_DIRECTORY "${_base}"
             OUTPUT_VARIABLE _rel)
  # PARENT_PATH：取目录部分。文件直接放在 BASE_DIR 下时结果为空串（这一点很容易
  # 被忽略，下面的 if(_dir STREQUAL "") 分支就是为它准备的）。
  cmake_path(GET _rel PARENT_PATH _dir)
  # STEM：取"最后一段文件名去掉扩展名"。LAST_ONLY 表示只对路径最后一段做 GET
  # （对普通文件路径与不带参数结果相同，写出来是为了表意明确、排除 .. 之类的歧义）。
  cmake_path(GET _rel STEM LAST_ONLY _stem)

  # ── 目标名：main.cpp 用目录名，其余用 <目录>_<文件名> ────────────────────
  # 为什么 main.cpp 特殊？因为 `src/scratch/main.cpp` 这种"一节一个可运行程序"的
  # 写法里，目录名才是它的身份；两个不同目录下的 main.cpp 也不会撞名。
  if(_stem STREQUAL "main")
    set(_name "${_dir}")
  elseif(_dir STREQUAL "")
    set(_name "${_stem}")
  else()
    set(_name "${_dir}/${_stem}")
  endif()
  # list(TRANSFORM) 对单元素列表同样适用：把 "/" 全换成 "_" 一行搞定。
  # 注意这一步会**丢失层级信息**，理论上 ch01/x.cpp 与 ch01_x.cpp 都会变成
  # ch01_x 而冲突 —— 实际不会发生，但真撞了，报错是 CMake 的
  # "another target with the same name already exists"，不是这里给的提示。
  list(TRANSFORM _name REPLACE "/" "_")
  # 文件名里的空格换成下划线：目标名带空格在 Ninja/Make 里都要额外转义，不划算。
  string(REPLACE " " "_" _name "${_name}")
  # 前缀最后拼：mine/ 的示例因此天然与参考示例分属两个命名空间。
  set(_name "${_prefix}${_name}")
  if(_name STREQUAL "")
    message(FATAL_ERROR "practice_add_example(): 目标名为空（${_abs}）")
  endif()

  # ── 目标本身：一个可执行文件，一期只吃一个源文件 ─────────────────────────
  # 这里刻意不收集"同目录下的其它 .cpp"：一个 .cpp 就是一个独立程序，这是本工程
  # 的核心约定。要多个源文件时走 app_* 目录（那里由人写 add_executable 显式列出，
  # 见 src/ch06_rvalue_ref/app_strbuf/CMakeLists.txt）。
  add_executable(${_name} "${_abs}")
  # PRIVATE：编译/链接要求不向"链接了本示例的目标"传播。可执行文件本来也没人链接，
  # 但写明确比写默认值更好读；同时 practice::options 的 /W4、/utf-8、宏等用法要求
  # 正是在这里被"继承"进来 —— 这就是现代 CMake 的依赖传播，替代全局 include_directories()。
  target_link_libraries(${_name} PRIVATE practice::options ${_a_LIBS})

  if(_a_DEFINITIONS)
    target_compile_definitions(${_name} PRIVATE ${_a_DEFINITIONS})
  endif()

  # ── 语言标准覆盖：注释标记优先 ───────────────────────────────────────────
  # 优先级要用对：target_compile_features(cxx_std_XX) 与目标属性 CXX_STANDARD
  # 之间，CMake 取"较高者"。特性只能把标准**抬上去**，抬不下来；所以要
  # "把某个示例降级到 C++17"只能用属性（顶层已通过 CMAKE_CXX_STANDARD=23
  # 给了默认值，属性会覆盖它，特性不会）。
  practice_read_markers("${_abs}" _std _expect)
  if(_std)
    if(_std GREATER_EQUAL 26)
      # cxx_std_26 这个元特性从 CMake 3.30 才有；在没有更新的标准可用时，
      # 编译器侧等价于 /std:c++latest。
      target_compile_features(${_name} PRIVATE cxx_std_26)
    else()
      set_target_properties(${_name} PROPERTIES
        CXX_STANDARD ${_std}
        CXX_STANDARD_REQUIRED ON
        CXX_EXTENSIONS OFF)
    endif()
  endif()

  # ── 输出目录 / 调试工作目录 / IDE 分组 ───────────────────────────────────
  # RUNTIME_OUTPUT_DIRECTORY：可执行文件的落盘位置。顶层已经用
  # CMAKE_RUNTIME_OUTPUT_DIRECTORY 统一设过 build/<preset>/bin，这里再写一遍是
  # 演示"逐目标覆盖"的写法（单配置生成器下二者等价；多配置生成器会给每个配置
  # 追加 /<CONFIG> 子目录，除非属性里含生成器表达式）。
  # VS_DEBUGGER_WORKING_DIRECTORY：调试器启动时的当前目录。示例里若用相对路径
  # 读写文件，就必须让它落在源码目录，而不是 build/bin。
  #   注意 "${CMAKE_CURRENT_SOURCE_DIR}/${_dir}" 依赖"调用方目录 == BASE_DIR"，
  #   src/、mine/ 都满足；将来若从别处调用并传了别的 BASE_DIR，这里要跟着改。
  # FOLDER：只影响 IDE（VS 解决方案树 / CMake Tools 分组），对构建没有任何作用。
  if(_dir STREQUAL "")
    set(_folder "${_group}")
  else()
    set(_folder "${_group}/${_dir}")
  endif()
  set_target_properties(${_name} PROPERTIES
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
    VS_DEBUGGER_WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/${_dir}"
    FOLDER "${_folder}")

  # ── CTest 注册：每个示例默认都要"能跑通" ─────────────────────────────────
  # add_test(NAME ... COMMAND <目标名>)：COMMAND 给目标名时，CMake 在生成阶段自动
  # 换成构建产物的完整路径（含 .exe 与配置子目录），不用自己拼 build/bin/xxx.exe。
  # 测试名统一加 "run/" 前缀，是为了让 ctest -R run/ 只挑示例，
  # 与 tests/ 里的 "selfcheck/" 分开。ctest 默认**串行**执行（并行要显式
  # ctest -j N）；本工程的示例互不依赖，所以并行也安全。
  # 测试的工作目录默认是"调用 add_test 的那个 CMakeLists.txt 对应的构建目录"，
  # 不是 VS_DEBUGGER_WORKING_DIRECTORY —— 两者是不同机制，别指望互相生效。
  if(BUILD_TESTING AND NOT _a_NO_TEST)
    add_test(NAME "run/${_name}" COMMAND ${_name} ${_a_ARGS})
    set_tests_properties("run/${_name}" PROPERTIES
      TIMEOUT 60
      LABELS "${_label}")
    # 注释驱动的断言：源文件里写 // expect: 输出片段 就变成 PASS_REGULAR_EXPRESSION。
    # 判定顺序是：先看返回码（非 0 直接失败），再看输出。一旦设置了这个属性，
    # 输出里**找不到**匹配就算失败，即使程序正常返回 0；同理，返回码为 0 也
    # 不能救命。所以示例即使没有断言框架，也能验证"行为对不对"，而不只是
    # "有没有崩"。
    if(_expect)
      set_tests_properties("run/${_name}" PROPERTIES
        PASS_REGULAR_EXPRESSION "${_expect}")
    endif()
  endif()

  # ── 汇总信息：供顶层 cmake_language(DEFER ...) 统一打印 ──────────────────
  # GLOBAL 属性是跨目录、跨函数作用域的"工程级登记簿"：每个示例追加一条，
  # 顶层在**所有子目录处理完之后**再统一读取（DEFER 的用法见 PracticeSummary.cmake）。
  # 这里之所以能这么干，是因为 message() 只能顺序输出，而"想要结尾汇总"的需求
  # 在 CMake 里没有别的干净实现。
  if(_std)
    set(_std_text "c++${_std}")
  else()
    set(_std_text "c++${CMAKE_CXX_STANDARD}(默认)")
  endif()
  set_property(GLOBAL APPEND PROPERTY PRACTICE_EXAMPLES "${_name}")
  # 第四段 group 用来区分"参考示例"和"自己的练习"，README/汇总按它分组。
  # 用 | 分隔是为了让读取方 string(REPLACE "|" ";" …) 一次拆成列表。
  set_property(GLOBAL APPEND PROPERTY PRACTICE_EXAMPLE_ROWS
               "${_name}|${_std_text}|${_dir}|${_group}")

  # 调试用：取消下一行注释即可在 configure 输出里看到每次调用
  # （排查"为什么这个文件没有目标"时非常有用）。
  # message(STATUS "practice: + ${_name} (${_std_text})")
endfunction()

# ---------------------------------------------------------------------------
# 3.3 practice_glob_examples()：扫描一个目录，批量生成示例
# ---------------------------------------------------------------------------
# practice_glob_examples(<目录> [PREFIX ...] [GROUP ...] [LABEL ...])
#   src/ 与 mine/ 各调用一次；调用方只剩一行，加新章节不用改任何 CMake。
#
# 教学要点：
#   - "扫描 + 过滤 + 排序 + 批量调用"全收进函数，调用点保持一行；
#   - CONFIGURE_DEPENDS 让文件增删自动触发重新配置（机制见文件头第 2 节）；
#   - list(FILTER ... EXCLUDE REGEX ...) 排除多文件示例目录 app_*；
#   - list(SORT) 保证遍历顺序稳定 —— 目标创建顺序影响 IDE 树与日志，稳定才可复现。
function(practice_glob_examples dir)
  # PARSE_ARGV 1：跳过第一个位置参数（就是上面的 <目录>），从第二个实参开始解析。
  cmake_parse_arguments(PARSE_ARGV 1 _a "" "PREFIX;GROUP;LABEL" "")

  set(_prefix "${_a_PREFIX}")
  set(_group "${_a_GROUP}")
  if(NOT _group)
    set(_group "examples")
  endif()
  set(_label "${_a_LABEL}")
  if(NOT _label)
    set(_label "examples")
  endif()

  # GLOB_RECURSE：递归所有子目录。CONFIGURE_DEPENDS 是这里的命门（见文件头第 2 节）。
  # 注意 glob 的求值时机是 **configure 期**：得到的是普通变量列表，之后文件再多变，
  # 也要等下一次 configure 才会反映（CONFIGURE_DEPENDS 只是帮你自动触发那一次）。
  file(GLOB_RECURSE _sources CONFIGURE_DEPENDS "${dir}/*.cpp")

  # app_* 目录留给"多文件示例"：它们的 .cpp 由各自 CMakeLists.txt 里的
  # add_executable 显式消费，绝不能在这里再生成单文件目标，
  # 否则同一个 .cpp 会进两个目标（编译两次、目标名也对不上）。
  # 正则里的前后斜杠是刻意的：只匹配"名为 app_xxx 的路径段"，而不是 "my_app_x"。
  list(FILTER _sources EXCLUDE REGEX "/app_[^/]+/")
  list(SORT _sources)

  # 逐个文件生成目标。LIBS 是这里固定的两条默认依赖：
  #   practice::support  STATIC 库：println / to_text / enable_utf8_console
  #   practice_runtime    OBJECT 库：UTF-8 控制台 RAII（只编一次，多个目标共用）
  # 运行参数：本工程目前没有需要命令行参数的示例，需要时用 ARGS 加。
  foreach(_src IN LISTS _sources)
    practice_add_example("${_src}"
      BASE_DIR "${dir}"
      PREFIX "${_prefix}"
      GROUP  "${_group}"
      LABEL  "${_label}"
      LIBS practice::support
           practice_runtime)
  endforeach()

  # 多文件示例：<目录>/**/app_*/CMakeLists.txt
  # RELATIVE "${dir}" 让结果变成 "ch06_rvalue_ref/app_strbuf" 这样的相对路径，
  # 方便后面拼 add_subdirectory 的路径、也让日志好读。
  file(GLOB_RECURSE _multi_apps CONFIGURE_DEPENDS
       RELATIVE "${dir}"
       "${dir}/*/app_*/CMakeLists.txt")
  list(SORT _multi_apps)

  foreach(_app_cmake IN LISTS _multi_apps)
    get_filename_component(_app_dir "${_app_cmake}" DIRECTORY)
    message(STATUS "practice: 发现多文件示例 ${dir}/${_app_dir}")
    # add_subdirectory(source_dir)：把这个目录当成一个独立的"子工程"处理。
    # 它带来两件事：
    #   1) 一个新的目录作用域（变量的修改不外泄，目标仍然全局可见）；
    #   2) 一个新的二进制目录 build/<preset>/<相对路径>，产物与临时文件各归各位。
    # 约束：同一 source_dir 只能 add_subdirectory 一次（二进制目录会重复），
    # 所以 practice_glob_examples() 对一个目录也只能调用一次。
    # 由于 glob 带 CONFIGURE_DEPENDS，新建一个 app_xxx 目录后下次构建会自动重新配置，
    # 这个 foreach 就能发现它 —— 这是"多文件示例也不需要改构建脚本"的实现方式。
    add_subdirectory("${dir}/${_app_dir}")
  endforeach()
endfunction()

# =============================================================================
# 4. 常见坑（改这个文件之前先读一遍）
# =============================================================================
# 1) 目标名冲突：两个源文件按规则算出同一个名字（如 a/b.cpp 与 a_b.cpp）时，
#    CMake 报 "another target with the same name already exists"，与本文件逻辑无关，
#    改名即可。
# 2) app_* 目录里忘记写 add_executable：该目录的 .cpp 会被 FILTER 排除，
#    也不会有任何目标消费它，结果是"文件在、目标没有"，**不会报错**。
# 3) 删了 .cpp 之后 build/bin 里旧的 .exe 仍然在：CMake/Ninja 只删自己知道的产物，
#    重命名同理。要干净就删整个 build/<preset>（README 里"只编一半"那条建议同理）。
# 4) 只改 `// std:` / `// expect:` 的**值**不会触发重新配置（文件集合没变），
#    要手动 Configure 一次；新增/删除文件则会自动触发。
# 5) install 与 glob 是两条线：本文件生成的示例目标**不参与安装**
#    （见 Packaging.cmake 开头的说明）。想把某个示例装出去，就得在它自己的
#    目录里显式写 install(TARGETS ...)，不要试图让 glob 帮忙。
# =============================================================================
