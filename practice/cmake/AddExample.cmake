# =============================================================================
# AddExample.cmake —— 用函数把"一个 .cpp"变成"一个目标 + 一个测试"
#
# 两个层次：
#   practice_add_example()    单个源文件 -> 可执行目标 + CTest 用例
#   practice_glob_examples()  整个目录    -> 递归扫描后批量调用上面那个
#
# 参考区（src/）和自己的练习区（mine/）共用这两个函数，区别只在调用时
# 传的 PREFIX / GROUP / LABEL：
#   src/  -> 目标名 ch06_rvalue_ref_ex01_move，FOLDER examples/...，标签 examples
#   mine/ -> 目标名 mine_ch06_rvalue_ref_ex01_move，FOLDER mine/...，标签 mine
#
# 教学要点（本文件几乎每一段都在演示现代 CMake 的写法）：
#   - cmake_parse_arguments(PARSE_ARGV ...)：3.7+ 的现代解析方式。参数里带分号、
#     空值、以 - 开头的字符串都不会出错，比手写 ARGV0/ARGN 稳得多。
#   - cmake_path()：3.20+ 的路径命令，取代 get_filename_component/string(REPLACE)，
#     语义明确（STEM / PARENT_PATH / REPLACE_EXTENSION ...）。
#   - list(TRANSFORM ...)：对列表整体做映射，不用再写 foreach。
#   - file(READ ... LIMIT)：只读文件头几百字节，用它实现"注释驱动的元数据"
#       （// std: c++17、// expect: 输出片段），零配置又不影响编译。
#   - add_test(NAME ... COMMAND <目标名>)：COMMAND 给目标名时 CMake 自动替换成
#      构建产物的路径，不用自己拼 build/bin/xxx.exe。
#   - set_property(GLOBAL ...)：跨目录累积信息，配合顶层的
#      cmake_language(DEFER CALL ...) 做"全部处理完再汇总"。
# =============================================================================

# 读取文件头部的元数据：// std: c++NN  与  // expect: 期望输出正则
#   OUT_STD    -> 形如 "17"，没有标记则为空
#   OUT_EXPECT -> 期望出现在程序输出里的正则片段，没有则为空
function(practice_read_markers abs_src out_std out_expect)
  set(_std "")
  set(_expect "")

  # 只读前 1KB：够放许可证注释 + 两行标记，成本可以忽略。
  # 标记请写在文件开头（1KB 之内），写在函数深处不会被读到。
  file(READ "${abs_src}" _head LIMIT 1024)

  # CMake 的正则不支持 {n} 量词，所以用 [0-9][0-9]
  if(_head MATCHES "std:[ \t]*c\\+\\+([0-9][0-9])")
    set(_std "${CMAKE_MATCH_1}")
  endif()

  if(_head MATCHES "expect:[ \t]*([^\r\n]+)")
    set(_expect "${CMAKE_MATCH_1}")
    string(STRIP "${_expect}" _expect)
  endif()

  set(${out_std} "${_std}" PARENT_SCOPE)
  set(${out_expect} "${_expect}" PARENT_SCOPE)
endfunction()

# practice_add_example(SOURCE <相对或绝对路径>
#                      [BASE_DIR <基准目录>]      默认 ${PROJECT_SOURCE_DIR}/src
#                      [PREFIX <目标名前缀>]      默认空（mine/ 传 mine_）
#                      [GROUP <FOLDER 前缀>]      默认 examples（mine/ 传 mine）
#                      [LABEL <CTest 标签>]        默认 examples（mine/ 传 mine）
#                      [LIBS <目标...>]
#                      [DEFINITIONS <宏...>]
#                      [ARGS <运行时参数...>]
#                      [NO_TEST])
#
# 目标名的唯一真源（工程里没有别的地方再计算目标名，状态栏 / 任务都直接用它）：
#   src/ch06_rvalue_ref/ex01_move.cpp -> ch06_rvalue_ref_ex01_move
#   src/scratch/main.cpp              -> scratch（main.cpp 用目录名）
#   mine/ch06_rvalue_ref/ex01_move.cpp-> mine_ch06_rvalue_ref_ex01_move（带前缀）
function(practice_add_example)
  # PARSE_ARGV 0：从第一个实参开始解析（函数作用域里没有 ARGV/ARGN 的坑）
  cmake_parse_arguments(PARSE_ARGV 0 _a ""
    "SOURCE;BASE_DIR;PREFIX;GROUP;LABEL"
    "LIBS;DEFINITIONS;ARGS")
  if(NOT _a_SOURCE AND _a_UNPARSED_ARGUMENTS)
    list(GET _a_UNPARSED_ARGUMENTS 0 _a_SOURCE)   # 兼容位置参数写法
  endif()
  if(NOT _a_SOURCE)
    message(FATAL_ERROR "practice_add_example(): 缺少 SOURCE")
  endif()

  # 默认值集中处理：空字符串与"没传"等价，函数里统一补默认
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

  # --- 路径归一化：cmake_path 比字符串拼接可靠 -------------------------------
  cmake_path(ABSOLUTE_PATH _a_SOURCE
             BASE_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}"
             NORMALIZE OUTPUT_VARIABLE _abs)
  if(NOT EXISTS "${_abs}")
    message(FATAL_ERROR "practice_add_example(): 找不到 ${_abs}")
  endif()

  # 相对 BASE_DIR 取路径：src/ 得到 "ch06_rvalue_ref/ex01_move.cpp"，
  # mine/ 同样得到干净的两段相对路径
  cmake_path(RELATIVE_PATH _abs
             BASE_DIRECTORY "${_base}"
             OUTPUT_VARIABLE _rel)
  cmake_path(GET _rel PARENT_PATH _dir)
  cmake_path(GET _rel STEM LAST_ONLY _stem)

  # --- 目标名：main.cpp 用目录名，其余用 <目录>_<文件名> ---------------------
  if(_stem STREQUAL "main")
    set(_name "${_dir}")
  elseif(_dir STREQUAL "")
    set(_name "${_stem}")
  else()
    set(_name "${_dir}/${_stem}")
  endif()
  # list(TRANSFORM) 对单元素列表同样适用，一行完成全部替换
  list(TRANSFORM _name REPLACE "/" "_")
  string(REPLACE " " "_" _name "${_name}")
  # 前缀最后加：mine/ 下的文件因此天然与参考示例分属两个命名空间，
  # 状态栏里敲 "mine_" 就能只看自己的目标
  set(_name "${_prefix}${_name}")
  if(_name STREQUAL "")
    message(FATAL_ERROR "practice_add_example(): 目标名为空（${_abs}）")
  endif()

  # --- 目标 ---------------------------------------------------------------
  add_executable(${_name} "${_abs}")
  # PRIVATE：编译选项不向"链接了本示例"的其它目标传播（可执行文件也没人链接它）
  target_link_libraries(${_name} PRIVATE practice::options ${_a_LIBS})

  if(_a_DEFINITIONS)
    target_compile_definitions(${_name} PRIVATE ${_a_DEFINITIONS})
  endif()

  # --- 标准覆盖：注释标记优先 ---------------------------------------------
  practice_read_markers("${_abs}" _std _expect)
  if(_std)
    if(_std GREATER_EQUAL 26)
      # CMake 3.30+ 才认识 cxx_std_26，等价于 /std:c++latest
      target_compile_features(${_name} PRIVATE cxx_std_26)
    else()
      # 属性优先级低于 compile feature，所以"降低标准"只能靠属性
      set_target_properties(${_name} PROPERTIES
        CXX_STANDARD ${_std}
        CXX_STANDARD_REQUIRED ON
        CXX_EXTENSIONS OFF)
    endif()
  endif()

  # --- 输出目录与调试工作目录 ---------------------------------------------
  # RUNTIME_OUTPUT_DIRECTORY 逐目标设置（也可在顶层用 CMAKE_RUNTIME_OUTPUT_DIRECTORY 统一设）
  if(_dir STREQUAL "")
    set(_folder "${_group}")
  else()
    set(_folder "${_group}/${_dir}")
  endif()
  set_target_properties(${_name} PROPERTIES
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
    VS_DEBUGGER_WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/${_dir}"
    FOLDER "${_folder}")

  # --- CTest 注册：每个示例默认都要"能跑通" -------------------------------
  if(BUILD_TESTING AND NOT _a_NO_TEST)
    add_test(NAME "run/${_name}" COMMAND ${_name} ${_a_ARGS})
    set_tests_properties("run/${_name}" PROPERTIES
      TIMEOUT 60
      LABELS "${_label}")
    # 注释驱动的断言：源文件里写 // expect: 输出片段 就会生成 PASS_REGULAR_EXPRESSION
    if(_expect)
      set_tests_properties("run/${_name}" PROPERTIES
        PASS_REGULAR_EXPRESSION "${_expect}")
    endif()
  endif()

  # --- 汇总信息：供顶层的 cmake_language(DEFER ...) 统一打印 --------------
  if(_std)
    set(_std_text "c++${_std}")
  else()
    set(_std_text "c++${CMAKE_CXX_STANDARD}(默认)")
  endif()
  set_property(GLOBAL APPEND PROPERTY PRACTICE_EXAMPLES "${_name}")
  # 第四段 group 用来区分"参考示例"和"自己的练习"，README 里按它分组
  set_property(GLOBAL APPEND PROPERTY PRACTICE_EXAMPLE_ROWS
               "${_name}|${_std_text}|${_dir}|${_group}")

  # 调试用：cmake --build <build> --target help 之外还能直接看变量
  # （取消下一行注释即可在 configure 输出里看到每次调用）
  # message(STATUS "practice: + ${_name} (${_std_text})")
endfunction()

# practice_glob_examples(<目录> [PREFIX ...] [GROUP ...] [LABEL ...])
#
# 递归扫描 <目录>/*.cpp，每个文件生成一个示例目标；app_* 子目录作为
# 多文件示例交给各自的 CMakeLists.txt。src/ 和 mine/ 各调用一次。
#
# 教学要点：
#   - 把"扫描 + 过滤 + 排序"收进函数，调用方只剩一行，加新章节不用改任何 CMake；
#   - CONFIGURE_DEPENDS：文件增删/改名后下次构建自动重扫（内容改动不需要）；
#   - list(FILTER ... EXCLUDE REGEX ...) 排除多文件示例目录；
#   - list(SORT) 保证遍历顺序稳定，构建日志可复现。
function(practice_glob_examples dir)
  # PARSE_ARGV 1：跳过第一个位置参数（目录），从第二个开始解析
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

  file(GLOB_RECURSE _sources CONFIGURE_DEPENDS "${dir}/*.cpp")
  # app_* 目录留给"多文件示例"，不参与单文件自动扫描
  list(FILTER _sources EXCLUDE REGEX "/app_[^/]+/")
  list(SORT _sources)

  foreach(_src IN LISTS _sources)
    practice_add_example("${_src}"
      BASE_DIR "${dir}"
      PREFIX "${_prefix}"
      GROUP  "${_group}"
      LABEL  "${_label}"
      LIBS practice::support        # 静态库：println / to_text / enable_utf8_console
           practice_runtime)        # OBJECT 库：UTF-8 控制台 RAII
  endforeach()

  # 多文件示例：<目录>/**/app_*/CMakeLists.txt，构建设置写在各自的 CMakeLists.txt 里
  file(GLOB_RECURSE _multi_apps CONFIGURE_DEPENDS
       RELATIVE "${dir}"
       "${dir}/*/app_*/CMakeLists.txt")
  list(SORT _multi_apps)

  foreach(_app_cmake IN LISTS _multi_apps)
    get_filename_component(_app_dir "${_app_cmake}" DIRECTORY)
    message(STATUS "practice: 发现多文件示例 ${dir}/${_app_dir}")
    add_subdirectory("${dir}/${_app_dir}")
  endforeach()
endfunction()
