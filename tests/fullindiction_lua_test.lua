-- Testing functions from 'fullindiction' module

local dir_separator = package.config:sub(1, 1)
package.path = package.path .. ';..' .. dir_separator .. 'src' .. dir_separator .. '?.lua'
local fi = require "fullindiction"


do -- test function 'is_leap_year'
  local errmsg = "function 'is_leap_year' error"
  assert(fi.is_leap_year(4) == true, errmsg)
  assert(fi.is_leap_year(8) == true, errmsg)
  assert(fi.is_leap_year(12) == true, errmsg)
  assert(fi.is_leap_year(532) == true, errmsg)
  assert(fi.is_leap_year(1) == false, errmsg)
  assert(fi.is_leap_year(2) == false, errmsg)
  assert(fi.is_leap_year(3) == false, errmsg)
  assert(fi.is_leap_year(5) == false, errmsg)
  assert(fi.is_leap_year(531) == false, errmsg)
  assert(type(fi.is_leap_year(1)) == "boolean", errmsg)
  assert(type(fi.is_leap_year(532)) == "boolean", errmsg)
  local invalid_values = {
      0,
      -1,
      533,
      1000,
      1.5,
      "1",
      true,
      {},
      function() end
  }
  for _, value in ipairs(invalid_values) do
      local ok, err = pcall(fi.is_leap_year, value)
      assert(not ok, errmsg .. " : oжидалась ошибка для аргумента: " .. tostring(value))
      assert(err ~= nil, errmsg)
  end
end -- test function 'is_leap_year'


do -- test function 'month_length'
  local errmsg = "function 'month_length' error"
  local normal_year = {
      31, 28, 31, 30, 31, 30,
      31, 31, 30, 31, 30, 31
  }
  for m = 1, 12 do
      assert(
          fi.month_length(m, false) == normal_year[m],
          errmsg .. " : oшибка размера месяца " .. m .. " в невисокосном году"
      )
  end
  local leap_year = {
      31, 29, 31, 30, 31, 30,
      31, 31, 30, 31, 30, 31
  }
  for m = 1, 12 do
      assert(
          fi.month_length(m, true) == leap_year[m],
          errmsg .. " : oшибка размера месяца " .. m .. " в високосном году"
      )
  end
  local invalid_months = {
      0, 13, -1, 100, 1.5, 1.0,
      "1", "12", nil, false, {}
  }
  for _, m in ipairs(invalid_months) do
      local ok = pcall(fi.month_length, m, false)
      assert(not ok, errmsg .. " ф-ция должна отклонять месяц: " .. tostring(m))
  end
  local invalid_leap = {
      0, 1, -1, 1.0, "true", "false", nil, {}, function() end
  }
  for _, leap in ipairs(invalid_leap) do
      local ok = pcall(fi.month_length, 1, leap)
      assert(not ok, errmsg .. " ф-ция должна отклонять leap: " .. tostring(leap))
  end
  assert(fi.month_length(2, true) == 29)
  assert(fi.month_length(2, false) == 28)
end -- test function 'month_length'


do -- test function 'easter_date'
  local errmsg = "function 'easter_date' error"
  local invalid_values = {
      0,
      -1,
      533,
      1000,
      1.5,
      "1",
      true,
      {},
      function() end
  }
  for _, value in ipairs(invalid_values) do
      local ok, err = pcall(fi.easter_date, value)
      assert(not ok, errmsg .. " : oжидалась ошибка для аргумента: " .. tostring(value))
      assert(err ~= nil, errmsg)
  end
  local file, err = io.open('easter_date_test.txt', "r")
  if not file then error(errmsg .. " : Не удалось открыть файл: " .. err) end
  local lineN = 0
  for line in file:lines() do
    lineN = lineN + 1
    if line:match("^%s*#") then goto continue end
    local p, r1, r2 = line:match( "^%s*(%d+)%s+(%d+)%s+(%d+)%s*$" )
    if p and r1 and r2 then
        local result1, result2 = fi.easter_date(tonumber(p))
        assert(
          result1 == tonumber(r1) and result2 == tonumber(r2),
          errmsg .. " : файл easter_date_test.txt, строка " .. lineN
        )
    else
        error(errmsg .. ", easter_date_test.txt: Ошибка формата строки " .. lineN)
    end
    ::continue::
  end
  file:close()
end -- test function 'easter_date'


do -- test function 'to_year_number_in_fullindiction'
  local errmsg = "function 'to_year_number_in_fullindiction' error"
  local invalid_values = {
      1.5,
      "1",
      'x',
      true,
      {},
      function() end
  }
  for _, value in ipairs(invalid_values) do
      local ok, err = pcall(fi.to_year_number_in_fullindiction, value)
      assert(not ok, errmsg .. " : oжидалась ошибка для аргумента: " .. tostring(value))
      assert(err ~= nil, errmsg)
  end
  local file, err = io.open('to_year_number_in_fullindiction.txt', "r")
  if not file then error(errmsg .. " : Не удалось открыть файл: " .. err) end
  local lineN = 0
  for line in file:lines() do
    lineN = lineN + 1
    if line:match("^%s*#") then goto continue end
    local p, r = line:match( "^%s*(%d+)%s+(%d+)%s*$" )
    if p and r then
        assert(
          fi.to_year_number_in_fullindiction(tonumber(p)) == tonumber(r),
          errmsg .. ", файл to_year_number_in_fullindiction.txt, строка " .. lineN
        )
    else
        error(errmsg .. ": Ошибка формата строки " .. lineN)
    end
    ::continue::
  end
  file:close()
end -- test function 'to_year_number_in_fullindiction'


do -- test function 'find_date'
  local errmsg = "function 'find_date' error"
  local invalid_year_values = {
      0,
      -1,
      533,
      1000,
      1.5,
      "1",
      true,
      {},
      function() end
  }
  for _, year in ipairs(invalid_year_values) do
      local ok, err = pcall(fi.find_date, year, 'PASHA')
      assert(not ok, errmsg .. " : oжидалась ошибка для аргумента: " .. tostring(year))
      assert(err ~= nil, errmsg)
  end
  local file, err = io.open('find_date_test.txt', "r")
  if not file then error(errmsg .. ": Не удалось открыть файл: " .. err) end
  local lineN = 0
  local days_first_keys_str = {}
  for k,v in fi.days:iterator_by_firstkeys() do
    days_first_keys_str[#days_first_keys_str+1] = k
  end
  for line in file:lines() do
    lineN = lineN + 1
    if line:match("^%s*#") then goto continue end
    local p1, p2, r1, r2 = line:match( "^%s*(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%s*$" )
    if p1 and p2 and r1 and r2 then
        local p2_str = days_first_keys_str[tonumber(p2)+1]
        assert(type(p2_str) == 'string', errmsg)
        local result1, result2 = fi.find_date(tonumber(p1), p2_str)
        assert(
          result1 == tonumber(r1) and result2 == tonumber(r2),
          errmsg .. ", файл find_date_test.txt, строка " .. lineN
        )
    else
        error(errmsg .. ", find_date_test.txt: Ошибка формата строки " .. lineN)
    end
    ::continue::
  end
  file:close()
end -- test function 'find_date'


do -- test function 'apostol_fast_length'
  local errmsg = "function 'apostol_fast_length' error"
  local invalid_values = {
      0,
      -1,
      533,
      1000,
      1.5,
      "1",
      true,
      {},
      function() end
  }
  for _, value in ipairs(invalid_values) do
      local ok, err = pcall(fi.apostol_fast_length, value)
      assert(not ok, errmsg .. ": oжидалась ошибка для аргумента: " .. tostring(value))
      assert(err ~= nil, errmsg)
  end
  local file, err = io.open('apostol_fast_length.txt', "r")
  if not file then error(errmsg .. ": Не удалось открыть файл: " .. err) end
  local lineN = 0
  for line in file:lines() do
    lineN = lineN + 1
    if line:match("^%s*#") then goto continue end
    local p, r = line:match( "^%s*(%d+)%s+(%d+)%s*$" )
    if p and r then
        assert(
          fi.apostol_fast_length(tonumber(p)) == tonumber(r),
          errmsg .. ", файл apostol_fast_length.txt, строка " .. lineN
        )
    else
        error(errmsg .. ", apostol_fast_length.txt: Ошибка формата строки " .. lineN)
    end
    ::continue::
  end
  file:close()
end -- test function 'apostol_fast_length'


do -- test function 'n_after_pentecost'
  local errmsg = "function 'n_after_pentecost' error"
  local function assert_error(func, message)
    local ok = pcall(func)
    if ok then
        error(message or "expected error, but no error occurred", 2)
    end
  end
  assert_error(function() fi.n_after_pentecost(0, 1, 1) end)
  assert_error(function() fi.n_after_pentecost(533, 1, 1) end)
  assert_error(function() fi.n_after_pentecost(-1, 1, 1) end)
  assert_error(function() fi.n_after_pentecost(1.5, 1, 1) end)
  assert_error(function() fi.n_after_pentecost(1, 0, 1) end)
  assert_error(function() fi.n_after_pentecost(1, 13, 1) end)
  assert_error(function() fi.n_after_pentecost(1, 1, 0) end)
  assert_error(function() fi.n_after_pentecost(1, 1, 32) end)
  assert_error(function() fi.n_after_pentecost(1, 2, 29) end)
  local file, err = io.open('n_after_pentecost.txt', "r")
  if not file then error(errmsg .. " : Не удалось открыть файл: " .. err) end
  local lineN = 0
  for line in file:lines() do
    lineN = lineN + 1
    if line:match("^%s*#") then goto continue end
    local p1,p2,p3,r = line:match( "^%s*(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%s*$" )
    if p1 and p2 and p3 and r then
        assert(
          fi.n_after_pentecost(tonumber(p1), tonumber(p2), tonumber(p3)) == tonumber(r),
          errmsg .. " : файл n_after_pentecost.txt, строка " .. lineN
        )
    else
        error(errmsg .. ", n_after_pentecost.txt: Ошибка формата строки " .. lineN)
    end
    ::continue::
  end
  file:close()
end -- test function 'n_after_pentecost'


do -- test function 'readings_indent'
  local errmsg = "function 'readings_indent' error"
  local invalid_values = {
      0,
      -1,
      533,
      1000,
      1.5,
      "1",
      true,
      {},
      function() end
  }
  for _, value in ipairs(invalid_values) do
      local ok, err = pcall(fi.readings_indent, value)
      assert(not ok, errmsg .. ": oжидалась ошибка для аргумента: " .. tostring(value))
      assert(err ~= nil, errmsg)
  end
  local file, err = io.open('readings_indent.txt', "r")
  if not file then error(errmsg .. ": Не удалось открыть файл: " .. err) end
  local lineN = 0
  for line in file:lines() do
    lineN = lineN + 1
    if line:match("^%s*#") then goto continue end
    local p, r1, r2 = line:match( "^%s*(%d+)%s+(-?%d+)%s+(-?%d+)%s*$" )
    if p and r1 and r2 then
        local result1, result2 = fi.readings_indent(tonumber(p))
        assert(
          result1 == tonumber(r1) and result2 == tonumber(r2),
          errmsg .. ", файл readings_indent.txt, строка " .. lineN
        )
    else
        error(errmsg .. ", readings_indent.txt: Ошибка формата строки " .. lineN)
    end
    ::continue::
  end
  file:close()
end -- test function 'readings_indent'

do -- test function 'find_day_evangelie'
  local errmsg = "function 'find_day_evangelie' error"
  local function assert_error(func, message)
    local ok = pcall(func)
    if ok then
        error(message or "expected error, but no error occurred", 2)
    end
  end
  assert_error(function() fi.find_day_evangelie(0, 1, 1) end)
  assert_error(function() fi.find_day_evangelie(533, 1, 1) end)
  assert_error(function() fi.find_day_evangelie(-1, 1, 1) end)
  assert_error(function() fi.find_day_evangelie(1.5, 1, 1) end)
  assert_error(function() fi.find_day_evangelie(1, 0, 1) end)
  assert_error(function() fi.find_day_evangelie(1, 13, 1) end)
  assert_error(function() fi.find_day_evangelie(1, 1, 0) end)
  assert_error(function() fi.find_day_evangelie(1, 1, 32) end)
  assert_error(function() fi.find_day_evangelie(1, 2, 29) end)
  local file, err = io.open('find_day_evangelie.txt', "r")
  if not file then error(errmsg .. " : Не удалось открыть файл: " .. err) end
  local lineN = 0
  for line in file:lines() do
    lineN = lineN + 1
    if line:match("^%s*#") then goto continue end
    local p1,p2,p3,r1,r2,r3 = line:match( "^%s*(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%s+'([^']+)'%s*$" )
    if p1 and p2 and p3 and r1 and r2 and r3 then
        local result1, result2, result3 = fi.find_day_evangelie(tonumber(p1), tonumber(p2), tonumber(p3))
        assert(
          result1 and result2 and result3,
          errmsg .. ", return nil value, файл find_day_evangelie.txt, строка " .. lineN
        )
        assert(
          result1 == tonumber(r1) and result2 == tonumber(r2) and result3 == r3,
          errmsg .. ", файл find_day_evangelie.txt, строка " .. lineN .. '\n' ..
          result1 .. ' ' .. result2 .. ' ' .. result3
        )
    else
        error(errmsg .. ", find_day_evangelie.txt: Ошибка формата строки " .. lineN)
    end
    ::continue::
  end
  file:close()
end -- test function 'find_day_evangelie'

