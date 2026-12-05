#include "my_test_framework.hpp"
#include <sstream>
#include <filesystem>

namespace fs = std::filesystem;

TEST_CASE( "test function 'apostol_fast_length'" ){

  std::string datafile = fs::path(fs::path(TEST_ROOT_DIR) / __FILE__)
                              .lexically_normal()
                              .replace_extension("txt")
                              .string();

  SECTION( "test for input parameters" ){
    REQUIRE_THROWS( fi::apostol_fast_length(-1) );
    REQUIRE_THROWS( fi::apostol_fast_length(0) );
    REQUIRE_THROWS( fi::apostol_fast_length(533) );
    REQUIRE_NOTHROW( fi::apostol_fast_length(1) );
  }

  SECTION( "test for return values" ){
    struct DATA {
      int param;
      int result;
    };
    auto results = TEST_FUNCTION_RESULTS_CONTAINER<DATA>(datafile, [&](const std::string& line, size_t lineN){
      std::istringstream iss(line);
      int p{}, r{};
      if (!(iss >> p) || !(iss >> r))
        throw std::runtime_error( "invalid format of test data file: '"
                                  +datafile
                                  +"'\nline: "
                                  +std::to_string(lineN) );
      return DATA{p, r};
    });
    for (const auto [param, result]: results) {
      INFO("param = " << param);
      REQUIRE( fi::apostol_fast_length(param) == result );
    }
  }

}
