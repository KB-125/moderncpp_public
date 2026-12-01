# =============================================================================
# AddExample.cmake —— 用一条函数把"一个 .cpp"变成"一个目标 + 一个测试"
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

  # 只读前 400 字节：注释都在文件开头，成本可以忽略
  file(READ "${abs_src}" _head LIMIT 400)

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
#                      [LIBS <目标...>]
#                      [DEFINITIONS <宏...>]
#                      [ARGS <运行时参数...>]
#                      [NO_TEST])
#
# 命名的唯一真源（工程里没有别的地方再计算目标名，状态栏 / 任务都直接用它）：
#   src/ch06_rvalue_ref/ex01_move.cpp -> ch06_rvalue_ref_ex01_move
#   src/scratch/main.cpp              -> scratch（main.cpp 用目录名）
#   src/.../app_strbuf/main.cpp       -> app_strbuf（多文件示例由自己的 CMakeLists.txt 定义）
function(practice_add_example)
  # PARSE_ARGV 0：从第一个实参开始解析（函数作用域里没有 ARGV/ARGN 的坑）
  cmake_parse_arguments(PARSE_ARGV 0 _a "" "SOURCE" "LIBS;DEFINITIONS;ARGS")
  if(NOT _a_SOURCE AND _a_UNPARSED_ARGUMENTS)
    list(GET _a_UNPARSED_ARGUMENTS 0 _a_SOURCE)   # 兼容位置参数写法
  endif()
  if(NOT _a_SOURCE)
    message(FATAL_ERROR "practice_add_example(): 缺少 SOURCE")
  endif()

  # --- 路径归一化：cmake_path 比字符串拼接可靠 -------------------------------
  cmake_path(ABSOLUTE_PATH _a_SOURCE
             BASE_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}"
             NORMALIZE OUTPUT_VARIABLE _abs)
  if(NOT EXISTS "${_abs}")
    message(FATAL_ERROR "practice_add_example(): 找不到 ${_abs}")
  endif()

  cmake_path(RELATIVE_PATH _abs
             BASE_DIRECTORY "${PROJECT_SOURCE_DIR}/src"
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
  set_target_properties(${_name} PROPERTIES
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
    VS_DEBUGGER_WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/${_dir}"
    FOLDER "examples/${_dir}")

  # --- CTest 注册：每个示例默认都要"能跑通" -------------------------------
  if(BUILD_TESTING AND NOT _a_NO_TEST)
    add_test(NAME "run/${_name}" COMMAND ${_name} ${_a_ARGS})
    set_tests_properties("run/${_name}" PROPERTIES
      TIMEOUT 60
      LABELS "examples")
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
  set_property(GLOBAL APPEND PROPERTY PRACTICE_EXAMPLE_ROWS
               "${_name}|${_std_text}|${_dir}")

  # 调试用：cmake --build <build> --target help 之外还能直接看变量
  # （取消下一行注释即可在 configure 输出里看到每次调用）
  # message(STATUS "practice: + ${_name} (${_std_text})")
endfunction()
