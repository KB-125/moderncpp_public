# =============================================================================
# PracticeSummary.cmake —— 收尾汇总
#
# 教学要点：
#   - 这两个函数不在 include 时调用，而是由顶层用
#       cmake_language(DEFER CALL practice_print_summary)
#     注册成"整个工程配置完之后再执行"。这样它能看到 libs/、src/、tests/
#     里注册的全部目标，不必把调用手工挪到 CMakeLists.txt 的最后一行。
#   - cmake_print_variables() / cmake_print_properties() 来自
#     include(CMakePrintHelpers)，是 CMake 自带的"变量/属性巡检"工具，
#     比 message() 手拼字符串省事，调试 CMake 脚本时非常有用。
# =============================================================================

function(practice_print_summary)
  get_property(_names GLOBAL PROPERTY PRACTICE_EXAMPLES)
  get_property(_rows GLOBAL PROPERTY PRACTICE_EXAMPLE_ROWS)
  list(SORT _names)
  list(LENGTH _names _count)

  message(STATUS "")
  message(STATUS "==================================================================")
  message(STATUS " ${PROJECT_NAME} ${PROJECT_VERSION}  |  ${CMAKE_BUILD_TYPE}")
  message(STATUS "==================================================================")

  # 一行打印多个变量：名字=值，自动对齐
  cmake_print_variables(CMAKE_CXX_COMPILER CMAKE_CXX_STANDARD CMAKE_GENERATOR)

  # 按第四段 group 数一下"参考示例"和"自己的练习"各有多少个
  set(_mine_count 0)
  foreach(_row IN LISTS _rows)
    string(REPLACE "|" ";" _parts "${_row}")
    list(LENGTH _parts _n)
    if(_n GREATER 3)
      list(GET _parts 3 _group)
      if(_group STREQUAL "mine")
        math(EXPR _mine_count "${_mine_count} + 1")
      endif()
    endif()
  endforeach()
  math(EXPR _ref_count "${_count} - ${_mine_count}")

  message(STATUS "------------------------------------------------------------------")
  message(STATUS " examples: ${_count} 个目标（参考 ${_ref_count} / 练习 ${_mine_count}）-> ${CMAKE_BINARY_DIR}/bin")
  message(STATUS "------------------------------------------------------------------")
  foreach(_row IN LISTS _rows)
    # 字符串拆分也是常见操作：list(JOIN) 是其反操作
    string(REPLACE "|" ";" _parts "${_row}")
    list(GET _parts 0 _name)
    list(GET _parts 1 _std)
    list(GET _parts 2 _dir)
    list(GET _parts 3 _group)
    if(_group STREQUAL "mine")
      set(_where "mine/${_dir}")
    else()
      set(_where "src/${_dir}")
    endif()
    message(STATUS "   ${_name}")
    message(STATUS "       标准 ${_std}  目录 ${_where}")
  endforeach()

  if(BUILD_TESTING)
    message(STATUS "------------------------------------------------------------------")
    message(STATUS " tests: ctest --preset <preset>   或  cmake --workflow --preset <preset>")
  endif()
  message(STATUS "==================================================================")
  message(STATUS "")
endfunction()

function(practice_print_capabilities)
  message(STATUS "compiler capability probes (cached in CMakeCache.txt):")
  cmake_print_variables(PRACTICE_HAS_PRINT PRACTICE_HAS_FORMAT)
  message(STATUS "")
endfunction()
