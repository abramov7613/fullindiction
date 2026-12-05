#include "my_test_framework.hpp"
#include <sstream>
#include <filesystem>

namespace fs = std::filesystem;

TEST_CASE( "test function 'readings_indent'" ){

  std::string datafile = fs::path(fs::path(TEST_ROOT_DIR) / __FILE__)
                              .lexically_normal()
                              .replace_extension("txt")
                              .string();

  SECTION( "test for input parameters" ){
    REQUIRE_THROWS( fi::readings_indent(-1) );
    REQUIRE_THROWS( fi::readings_indent(0) );
    REQUIRE_THROWS( fi::readings_indent(533) );
    REQUIRE_NOTHROW( fi::readings_indent(1) );
  }

  SECTION( "test for return values" ){
    struct DATA {
      int param;
      int result1;
      int result2;
    };
    auto results = TEST_FUNCTION_RESULTS_CONTAINER<DATA>(datafile, [&](const std::string& line, size_t lineN){
      std::istringstream iss(line);
      int p{}, r1{}, r2{} ;
      if (!(iss >> p) || !(iss >> r1) || !(iss >> r2) )
        throw std::runtime_error( "invalid format of test data file: '"
                                  +datafile
                                  +"'\nline: "
                                  +std::to_string(lineN) );
      return DATA{p, r1, r2};
    });
    for (auto [param, result1, result2]: results) {
      INFO("param = " << param << "; " << "result1 = " << result1 << "; " << "result2 = " << result2);
      REQUIRE( fi::readings_indent(param) == std::make_pair(result1, result2) );
    }
  }

}
