#include "my_test_framework.hpp"
#include <sstream>
#include <filesystem>

namespace fs = std::filesystem;

TEST_CASE( "test function 'n_after_pentecost'" ){

  std::string datafile = fs::path(fs::path(TEST_ROOT_DIR) / __FILE__)
                              .lexically_normal()
                              .replace_extension("txt")
                              .string();

  SECTION( "test for input parameters" ){
    REQUIRE_THROWS( fi::n_after_pentecost(-1, MD{1,1}) );
    REQUIRE_THROWS( fi::n_after_pentecost(0, MD{1,1}) );
    REQUIRE_THROWS( fi::n_after_pentecost(533, MD{1,1}) );
    REQUIRE_THROWS( fi::n_after_pentecost(1, MD{0,1}) );
    REQUIRE_THROWS( fi::n_after_pentecost(1, MD{1,0}) );
    REQUIRE_THROWS( fi::n_after_pentecost(1, MD{55,1}) );
    REQUIRE_THROWS( fi::n_after_pentecost(1, MD{1, -15}) );

    REQUIRE_NOTHROW( fi::n_after_pentecost(1, MD{1,1}) );
  }

  SECTION( "test for return values" ){
    struct DATA {
      int param1;
      int param2;
      int param3;
      int result;
    };
    auto results = TEST_FUNCTION_RESULTS_CONTAINER<DATA>(datafile, [&](const std::string& line, size_t lineN){
      std::istringstream iss(line);
      int p1{}, p2{}, p3{}, r{} ;
      if (!(iss >> p1) || !(iss >> p2) || !(iss >> p3) || !(iss >> r))
        throw std::runtime_error( "invalid format of test data file: '"
                                  +datafile
                                  +"'\nline: "
                                  +std::to_string(lineN) );
      return DATA{p1, p2, p3, r};
    });
    for (auto [param1, param2, param3, result]: results) {
      INFO("param1 = " << param1 << "; " << "param2 = "
                       << param2 << "; " << "param3 = "
                       << param3 << "; " << "result = " << result);
      param1 = fi::to_year_number_in_fullindiction(param1);
      REQUIRE( fi::n_after_pentecost(param1, param2, param3) == result );
    }
  }

}
