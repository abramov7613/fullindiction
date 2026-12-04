#include "my_test_framework.hpp"
#include <sstream>
#include <filesystem>

namespace fs = std::filesystem;

TEST_CASE( "test function 'to_year_number_in_fullindiction'" ){

  std::string datafile = fs::path(fs::path(TEST_ROOT_DIR) / __FILE__)
                              .lexically_normal()
                              .replace_extension("txt")
                              .string();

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
      REQUIRE( fi::to_year_number_in_fullindiction(param) == result );
    }

}
