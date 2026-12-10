add_library(catch2
  "${CMAKE_CURRENT_LIST_DIR}/catch_amalgamated.cpp"
  "${CMAKE_CURRENT_LIST_DIR}/catch_amalgamated.hpp"
)
target_compile_features(catch2 PUBLIC cxx_std_20)
target_include_directories(catch2 PUBLIC $<BUILD_INTERFACE:${CMAKE_CURRENT_LIST_DIR}>)
target_compile_definitions(catch2 PUBLIC TEST_ROOT_DIR="${CMAKE_CURRENT_LIST_DIR}")

add_executable(easter_date_test
  "${CMAKE_CURRENT_LIST_DIR}/easter_date_test.cpp"
  "${CMAKE_CURRENT_LIST_DIR}/my_test_framework.hpp"
)
target_link_libraries(easter_date_test PRIVATE catch2 fullindiction)

add_executable(find_date_test
  "${CMAKE_CURRENT_LIST_DIR}/find_date_test.cpp"
  "${CMAKE_CURRENT_LIST_DIR}/my_test_framework.hpp"
)
target_link_libraries(find_date_test PRIVATE catch2 fullindiction)

add_executable(find_properties_test
  "${CMAKE_CURRENT_LIST_DIR}/find_properties_test.cpp"
  "${CMAKE_CURRENT_LIST_DIR}/my_test_framework.hpp"
)
target_link_libraries(find_properties_test PRIVATE catch2 fullindiction)

add_executable(apostol_fast_length_test
  "${CMAKE_CURRENT_LIST_DIR}/apostol_fast_length.cpp"
  "${CMAKE_CURRENT_LIST_DIR}/my_test_framework.hpp"
)
target_link_libraries(apostol_fast_length_test PRIVATE catch2 fullindiction)

add_executable(to_year_number_in_fullindiction_test
  "${CMAKE_CURRENT_LIST_DIR}/to_year_number_in_fullindiction.cpp"
  "${CMAKE_CURRENT_LIST_DIR}/my_test_framework.hpp"
)
target_link_libraries(to_year_number_in_fullindiction_test PRIVATE catch2 fullindiction)

add_executable(n_after_pentecost_test
  "${CMAKE_CURRENT_LIST_DIR}/n_after_pentecost.cpp"
  "${CMAKE_CURRENT_LIST_DIR}/my_test_framework.hpp"
)
target_link_libraries(n_after_pentecost_test PRIVATE catch2 fullindiction)

add_executable(readings_indent_test
  "${CMAKE_CURRENT_LIST_DIR}/readings_indent.cpp"
  "${CMAKE_CURRENT_LIST_DIR}/my_test_framework.hpp"
)
target_link_libraries(readings_indent_test PRIVATE catch2 fullindiction)

add_test(
  NAME fullindiction_lua_test
  COMMAND ${LUA_EXECUTABLE} fullindiction_lua_test.lua
  WORKING_DIRECTORY ${CMAKE_CURRENT_LIST_DIR}
)
add_test(NAME easter_date_test COMMAND easter_date_test)
add_test(NAME find_date_test COMMAND find_date_test)
add_test(NAME find_properties_test COMMAND find_properties_test)
add_test(NAME apostol_fast_length_test COMMAND apostol_fast_length_test)
add_test(NAME to_year_number_in_fullindiction_test COMMAND to_year_number_in_fullindiction_test)
add_test(NAME n_after_pentecost_test COMMAND n_after_pentecost_test)
add_test(NAME readings_indent_test COMMAND readings_indent_test)
