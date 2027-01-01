--[[
      MIT License
      Copyright (c) 2026 Vladimir Abramov <abramov7613@yandex.ru>

      Permission is hereby granted, free of charge, to any person
      obtaining a copy of this software and associated documentation
      files (the "Software"), to deal in the Software without
      restriction, including without limitation the rights to use,
      copy, modify, merge, publish, distribute, sublicense, and/or sell
      copies of the Software, and to permit persons to whom the
      Software is furnished to do so, subject to the following
      conditions:

      The above copyright notice and this permission notice shall be
      included in all copies or substantial portions of the Software.

      THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
      EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES
      OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
      NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT
      HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY,
      WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
      FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR
      OTHER DEALINGS IN THE SOFTWARE.
--]]

local INDICTION_LENGTH = 532
local INDICTION_OFFSET = 1940

--#######################################################################--
--##################         FUNCTIONS        ###########################--
--#######################################################################--

local function check_y(y)
  if math.type(y)~='integer' or (y<1 or y>INDICTION_LENGTH) then return false end
  return true
end

local function check_m(m)
  if math.type(m)~='integer' or (m<1 or m>12) then return false end
  return true
end

local function leap(y)
  if not check_y(y) then error"leap error" end
  return (y+INDICTION_OFFSET)%4 == 0
end

local function m_size(m, leap)
  if not check_m(m) or type(leap)~='boolean' then
    error"m_size error"
  end
  if m==2 then
    if leap then return 29 end
    return 28
  end
  if m==1 or m==3 or m==5 or m==7 or m==8 or m==10 or m==12 then
    return 31
  end
  return 30
end

local function check_ymd(y,m,d)
  if not check_y(y) or not check_m(m) then return false end
  if math.type(d)~='integer' or d<1 or d>m_size(m, leap(y)) then return false end
  return true
end

local function easter(year)
  if not check_y(year) then error"easter function error" end
  year = year + INDICTION_OFFSET
  local  m = 3
  local  a = year % 19
  local  b = year % 4
  local  c = year % 7
  local  d = (19*a+15) % 30
  local  e = (2*b+4*c+6*d+6) % 7
  local  p = 22 + d + e
  if p>31 then
    p = d + e - 9;
    m  = 4;
  end
  return m, p
end

--#######################################################################--
--##################        Date Class        ###########################--
--#######################################################################--

local Date = {}

function Date:new(Y, M, D) -- constructor (year, month, day)
  if not check_ymd(Y,M,D) then error"Date:new error" end
  local t = { year=Y, month=M, day=D }
  setmetatable(t, self)
  self.__index = self
  return t
end

function Date:assign(t) -- assign operation where 't' is table as { [y,] m, d }
  if type(t)~='table' then error"Date:assign error" end
  if #t==2 then
    if not check_ymd(self.year, t[1], t[2]) then error"Date:assign error" end
    self.month = t[1]
    self.day = t[2]
  elseif #t==3 then
    if not check_ymd(t[1], t[2], t[3]) then error"Date:assign error" end
    self.year = t[1]
    self.month = t[2]
    self.day = t[3]
  else
    error"Date:assign error - invalid size of t"
  end
  return self
end

function Date:__call(y,m,d)
  return self:assign({y,m,d})
end

function Date:__tostring()
  return self.year .. '.' .. self.month .. '.' .. self.day
end

function Date:__eq(rhs)
  return self.year==rhs.year and self.month==rhs.month and self.day==rhs.day
end

function Date:__lt(rhs)
  if self.year < rhs.year then return true end
  if self.year > rhs.year then return false end
  if self.month < rhs.month then return true end
  if self.month > rhs.month then return false end
  return self.day < rhs.day
end

function Date:__le(rhs)
  return self == rhs or self < rhs
end

function Date:ymd() -- return year, month, day
  return self.year, self.month, self.day
end

function Date:md() -- return month, day
  return self.month, self.day
end

function Date:l() -- return true if current year is leap
  return leap(self.year)
end

function Date:ml() -- return current month length
  return m_size(self.month, self:l())
end

function Date:cjdn() -- return 'chronological julian day number'
  local fdiv = function(a,b)
    local x = 0
    if a<0 then x = b-1 end
    local r = math.modf((a - x) / b)
    return r
  end
  local Y = self.year + INDICTION_OFFSET
  local c0 = fdiv((self.month - 3) , 12)
  local j1 = fdiv(1461 * (Y + c0), 4)
  local j2 = fdiv(153 * self.month - 1836 * c0 - 457, 5)
  local cjdn = j1 + j2 + self.day + 1721117
  return cjdn
end

function Date:wd() -- return current weekday as 0=sun, 1=mon ...
  return (self:cjdn() + 1) % 7
end

function Date:i(c) -- increment self
  c = c or 1
  if c<1 then error"Date:i error" end
  local U = self:ml()
  self.day = self.day + c
  while self.day>U do
    self.day = self.day - U
    self.month = self.month + 1
    if self.month>12 then
      self.month = 1
      self.year = self.year + 1
      if self.year>INDICTION_LENGTH then self.year = 1 end
    end
    U = self:ml()
  end
  return self
end

function Date:d(c) -- decrement self
  c = c or 1
  if c<1 then error"Date:d error" end
  local U = self:ml()
  self.day = self.day - c
  while self.day<1 do
    self.month = self.month - 1
    if self.month<1 then
      self.month = 12
      self.year = self.year - 1
      if self.year<1 then self.year = INDICTION_LENGTH end
    end
    U = self:ml()
    self.day = self.day + U
  end
  return self
end

function Date:itowd(weekday) -- change date to first weekday after current
  assert(weekday >= 0 and weekday <= 6
          and weekday == math.floor(weekday),
          "Date:itowd() error: weekday must be between 0 and 6")
  repeat
    if(weekday == self:wd()) then break; end
    self:i()
  until false
  return self
end

function Date:dtowd(weekday) -- change date to first weekday before current
  assert(weekday >= 0 and weekday <= 6
          and weekday == math.floor(weekday),
          "Date:dtowd() error: weekday must be between 0 and 6")
  repeat
    if(weekday == self:wd()) then break; end
    self:d()
  until false
  return self
end

function Date:days_since_year_start()
  local is_leap = self:l()
  local result = self.day
  for m = 1, self.month-1 do
    result = result + m_size(m, is_leap)
  end
  return result
end

--#######################################################################--
--#########                 'days' table                    #############--
--#######################################################################--

local days = {}
--[[
    Инварианты:
      >  'days' - ассоциативный массив таблиц, строковые ключи уникальны
         и определяют одну или несколько подвижных дат внутри года
      >  Ключи должны соответствовать правилу для имен переменных языка С
      >  Разные ключи могут ссылаться на одни и теже данные
      >  поле 'desc' элемента массива должно содержать строку-описание
      >  поле 'calc' элемента массива должно содержать функцию принимающую
         номер года и в зависимости от ключа возвращающую несколько
         значений (минимум 2) - месяц, день, месяц, день, месяц, день ...
         для некоторых комбинаций возможен результат: 0,0
      >  поле 'index' элемента массива должно содержать числовой индекс по
         порядку добавления нового элемента
--]]

-- ф-ция добавления новой записи в таблицу
local days_add_idx = 1
local function CREATE_DAYS_ENTRY (t)
  if type(t)~='table' or
     t.keys==nil or
     t.desc==nil or
     t.calc==nil or
     type(t.calc)~='function' or
     type(t.keys)~='table'
  then error"CREATE_DAYS_ENTRY function error" end
  for i,v in ipairs(t.keys) do
   local q = {}
   q.desc = t.desc
   q.calc = t.calc
   q.index = days_add_idx
   days_add_idx = days_add_idx + 1
   days[v] = q
  end
end

-- заполнение таблицы
CREATE_DAYS_ENTRY {
  desc = "Светлое Христово Воскресение. ПАСХА",
  keys = { 'EASTER', "PASHA", "PASCHA", "RESURRECTION" },
  calc = function(year) return easter(year) end
}

CREATE_DAYS_ENTRY {
  desc = "Понедельник Светлой седмицы",
  keys = { 'BRIGHT_MON' },
  calc = function(year) return days:get_as_obj(year, 'PASHA'):i(1):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Вторник Светлой седмицы",
  keys = { 'BRIGHT_TUE' },
  calc = function(year) return days:get_as_obj(year, 'PASHA'):i(2):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Среда Светлой седмицы",
  keys = { 'BRIGHT_WED' },
  calc = function(year) return days:get_as_obj(year, 'PASHA'):i(3):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Четверг Светлой седмицы",
  keys = { 'BRIGHT_THU' },
  calc = function(year) return days:get_as_obj(year, 'PASHA'):i(4):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Пятница Светлой седмицы",
  keys = { 'BRIGHT_FRI' },
  calc = function(year) return days:get_as_obj(year, 'PASHA'):i(5):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Суббота Светлой седмицы",
  keys = { 'BRIGHT_SAT' },
  calc = function(year) return days:get_as_obj(year, 'PASHA'):i(6):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Неделя 2-я по Пасхе, апостола Фомы́. Антипасха",
  keys = { 'SUN2_AFTER_EASTER', 'ANTIPASHA', 'FOMA_SUN', 'ANTIPASCHA' },
  calc = function(year) return days:get_as_obj(year, 'PASHA'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Понедельник 2-й седмицы по Пасхе",
  keys = { 'WEEK2_AFTER_EASTER_MON' },
  calc = function(year) return days:get_as_obj(year, 'ANTIPASHA'):i(1):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Вторник 2-й седмицы по Пасхе. Ра́доница. Поминовение усопших",
  keys = { 'WEEK2_AFTER_EASTER_TUE', 'RADONICA' },
  calc = function(year) return days:get_as_obj(year, 'ANTIPASHA'):i(2):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Среда 2-й седмицы по Пасхе",
  keys = { 'WEEK2_AFTER_EASTER_WED' },
  calc = function(year) return days:get_as_obj(year, 'ANTIPASHA'):i(3):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Четверг 2-й седмицы по Пасхе",
  keys = { 'WEEK2_AFTER_EASTER_THU' },
  calc = function(year) return days:get_as_obj(year, 'ANTIPASHA'):i(4):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Пятница 2-й седмицы по Пасхе",
  keys = { 'WEEK2_AFTER_EASTER_FRI' },
  calc = function(year) return days:get_as_obj(year, 'ANTIPASHA'):i(5):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Суббота 2-й седмицы по Пасхе",
  keys = { 'WEEK2_AFTER_EASTER_SAT' },
  calc = function(year) return days:get_as_obj(year, 'ANTIPASHA'):i(6):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Неделя 3-я по Пасхе, святых жен-мироносиц",
  keys = { 'SUN3_AFTER_EASTER' },
  calc = function(year) return days:get_as_obj(year, 'ANTIPASHA'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Понедельник 3-й седмицы по Пасхе",
  keys = { 'WEEK3_AFTER_EASTER_MON' },
  calc = function(year) return days:get_as_obj(year, 'SUN3_AFTER_EASTER'):i(1):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Вторник 3-й седмицы по Пасхе",
  keys = { 'WEEK3_AFTER_EASTER_TUE' },
  calc = function(year) return days:get_as_obj(year, 'SUN3_AFTER_EASTER'):i(2):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Среда 3-й седмицы по Пасхе",
  keys = { 'WEEK3_AFTER_EASTER_WED' },
  calc = function(year) return days:get_as_obj(year, 'SUN3_AFTER_EASTER'):i(3):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Четверг 3-й седмицы по Пасхе",
  keys = { 'WEEK3_AFTER_EASTER_THU' },
  calc = function(year) return days:get_as_obj(year, 'SUN3_AFTER_EASTER'):i(4):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Пятница 3-й седмицы по Пасхе",
  keys = { 'WEEK3_AFTER_EASTER_FRI' },
  calc = function(year) return days:get_as_obj(year, 'SUN3_AFTER_EASTER'):i(5):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Суббота 3-й седмицы по Пасхе",
  keys = { 'WEEK3_AFTER_EASTER_SAT' },
  calc = function(year) return days:get_as_obj(year, 'SUN3_AFTER_EASTER'):i(6):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Неделя 4-я по Пасхе, о расслабленном",
  keys = { 'SUN4_AFTER_EASTER' },
  calc = function(year) return days:get_as_obj(year, 'SUN3_AFTER_EASTER'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Понедельник 4-й седмицы по Пасхе",
  keys = { 'WEEK4_AFTER_EASTER_MON' },
  calc = function(year) return days:get_as_obj(year, 'SUN4_AFTER_EASTER'):i(1):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Вторник 4-й седмицы по Пасхе",
  keys = { 'WEEK4_AFTER_EASTER_TUE' },
  calc = function(year) return days:get_as_obj(year, 'SUN4_AFTER_EASTER'):i(2):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Среда 4-й седмицы по Пасхе. Преполове́ние Пятидесятницы",
  keys = { 'WEEK4_AFTER_EASTER_WED', 'MID_PENTECOST' },
  calc = function(year) return days:get_as_obj(year, 'SUN4_AFTER_EASTER'):i(3):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Четверг 4-й седмицы по Пасхе",
  keys = { 'WEEK4_AFTER_EASTER_THU' },
  calc = function(year) return days:get_as_obj(year, 'SUN4_AFTER_EASTER'):i(4):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Пятница 4-й седмицы по Пасхе",
  keys = { 'WEEK4_AFTER_EASTER_FRI' },
  calc = function(year) return days:get_as_obj(year, 'SUN4_AFTER_EASTER'):i(5):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Суббота 4-й седмицы по Пасхе",
  keys = { 'WEEK4_AFTER_EASTER_SAT' },
  calc = function(year) return days:get_as_obj(year, 'SUN4_AFTER_EASTER'):i(6):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Неделя 5-я по Пасхе, о самаряны́не",
  keys = { 'SUN5_AFTER_EASTER' },
  calc = function(year) return days:get_as_obj(year, 'SUN4_AFTER_EASTER'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Понедельник 5-й седмицы по Пасхе",
  keys = { 'WEEK5_AFTER_EASTER_MON' },
  calc = function(year) return days:get_as_obj(year, 'SUN5_AFTER_EASTER'):i(1):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Вторник 5-й седмицы по Пасхе",
  keys = { 'WEEK5_AFTER_EASTER_TUE' },
  calc = function(year) return days:get_as_obj(year, 'SUN5_AFTER_EASTER'):i(2):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Среда 5-й седмицы по Пасхе. Отдание праздника Преполовения Пятидесятницы",
  keys = { 'WEEK5_AFTER_EASTER_WED', 'ENDOF_MID_PENTECOST' },
  calc = function(year) return days:get_as_obj(year, 'SUN5_AFTER_EASTER'):i(3):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Четверг 5-й седмицы по Пасхе",
  keys = { 'WEEK5_AFTER_EASTER_THU' },
  calc = function(year) return days:get_as_obj(year, 'SUN5_AFTER_EASTER'):i(4):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Пятница 5-й седмицы по Пасхе",
  keys = { 'WEEK5_AFTER_EASTER_FRI' },
  calc = function(year) return days:get_as_obj(year, 'SUN5_AFTER_EASTER'):i(5):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Суббота 5-й седмицы по Пасхе",
  keys = { 'WEEK5_AFTER_EASTER_SAT' },
  calc = function(year) return days:get_as_obj(year, 'SUN5_AFTER_EASTER'):i(6):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Неделя 6-я по Пасхе, о слепом",
  keys = { 'SUN6_AFTER_EASTER' },
  calc = function(year) return days:get_as_obj(year, 'SUN5_AFTER_EASTER'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Понедельник 6-й седмицы по Пасхе",
  keys = { 'WEEK6_AFTER_EASTER_MON' },
  calc = function(year) return days:get_as_obj(year, 'SUN6_AFTER_EASTER'):i(1):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Вторник 6-й седмицы по Пасхе",
  keys = { 'WEEK6_AFTER_EASTER_TUE' },
  calc = function(year) return days:get_as_obj(year, 'SUN6_AFTER_EASTER'):i(2):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Среда 6-й седмицы по Пасхе. Отдание праздника Пасхи",
  keys = { 'WEEK6_AFTER_EASTER_WED', 'ENDOF_PASHA', 'ENDOF_PASCHA', 'ENDOF_EASTER' },
  calc = function(year) return days:get_as_obj(year, 'SUN6_AFTER_EASTER'):i(3):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Четверг 6-й седмицы по Пасхе. Вознесе́ние Госпо́дне",
  keys = { 'WEEK6_AFTER_EASTER_THU', 'ASCENSION' },
  calc = function(year) return days:get_as_obj(year, 'SUN6_AFTER_EASTER'):i(4):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Пятница 6-й седмицы по Пасхе",
  keys = { 'WEEK6_AFTER_EASTER_FRI' },
  calc = function(year) return days:get_as_obj(year, 'SUN6_AFTER_EASTER'):i(5):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Суббота 6-й седмицы по Пасхе",
  keys = { 'WEEK6_AFTER_EASTER_SAT' },
  calc = function(year) return days:get_as_obj(year, 'SUN6_AFTER_EASTER'):i(6):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Неделя 7-я по Пасхе. Святых отцов Первого Вселенского Собора",
  keys = { 'SUN7_AFTER_EASTER' , 'FATHERS_ECU_COUNCIL_1', 'COUNCIL_1' },
  calc = function(year) return days:get_as_obj(year, 'SUN6_AFTER_EASTER'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Понедельник 7-й седмицы по Пасхе",
  keys = { 'WEEK7_AFTER_EASTER_MON' },
  calc = function(year) return days:get_as_obj(year, 'SUN7_AFTER_EASTER'):i(1):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Вторник 7-й седмицы по Пасхе",
  keys = { 'WEEK7_AFTER_EASTER_TUE' },
  calc = function(year) return days:get_as_obj(year, 'SUN7_AFTER_EASTER'):i(2):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Среда 7-й седмицы по Пасхе",
  keys = { 'WEEK7_AFTER_EASTER_WED' },
  calc = function(year) return days:get_as_obj(year, 'SUN7_AFTER_EASTER'):i(3):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Четверг 7-й седмицы по Пасхе",
  keys = { 'WEEK7_AFTER_EASTER_THU' },
  calc = function(year) return days:get_as_obj(year, 'SUN7_AFTER_EASTER'):i(4):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Пятница 7-й седмицы по Пасхе. Отдание праздника Вознесения Господня",
  keys = { 'WEEK7_AFTER_EASTER_FRI', 'ENDOF_ASCENSION' },
  calc = function(year) return days:get_as_obj(year, 'SUN7_AFTER_EASTER'):i(5):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Попразднство Вознесения Господня",
  keys = { 'AFTERFEAST_ASCENSION' },
  calc = function(year)
    local result = {}
    local add = function(...)
      for i, v in ipairs{...} do
        result[#result+1] = v
      end
    end
    local d = days:get_as_obj(year, 'ASCENSION'):i(1)
    local endof_ascension = days:get_as_obj(year, 'ENDOF_ASCENSION')
    while d < endof_ascension do
      add(d:md())
      d:i()
    end
    return table.unpack(result)
  end
}

CREATE_DAYS_ENTRY {
  desc = "Суббота 7-й седмицы по Пасхе. Троицкая родительская суббота",
  keys = { 'WEEK7_AFTER_EASTER_SAT', 'TRINITY_SAT' },
  calc = function(year) return days:get_as_obj(year, 'SUN7_AFTER_EASTER'):i(6):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Неделя 8-я по Пасхе. День Святой Тро́ицы. Пятидеся́тница",
  keys = { 'PENTECOST_SUN', 'PENTECOST', 'TRINITY_SUN' },
  calc = function(year) return days:get_as_obj(year, 'SUN7_AFTER_EASTER'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Понедельник Пятидесятницы. День Святаго Духа",
  keys = { 'PENTECOST_MON', 'HOLY_SPIRIT_DAY' },
  calc = function(year) return days:get_as_obj(year, 'PENTECOST_SUN'):i(1):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Вторник Пятидесятницы",
  keys = { 'PENTECOST_TUE' },
  calc = function(year) return days:get_as_obj(year, 'PENTECOST_SUN'):i(2):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Среда Пятидесятницы",
  keys = { 'PENTECOST_WED' },
  calc = function(year) return days:get_as_obj(year, 'PENTECOST_SUN'):i(3):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Четверг Пятидесятницы",
  keys = { 'PENTECOST_THU' },
  calc = function(year) return days:get_as_obj(year, 'PENTECOST_SUN'):i(4):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Пятница Пятидесятницы",
  keys = { 'PENTECOST_FRI' },
  calc = function(year) return days:get_as_obj(year, 'PENTECOST_SUN'):i(5):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Суббота Пятидесятницы. Отдание праздника Пятидесятницы",
  keys = { 'PENTECOST_SAT', 'ENDOF_PENTECOST' },
  calc = function(year) return days:get_as_obj(year, 'PENTECOST_SUN'):i(6):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Попразднство Пятидесятницы",
  keys = { 'AFTERFEAST_PENTECOST' },
  calc = function(year)
    local result = {}
    local add = function(...)
      for i, v in ipairs{...} do
        result[#result+1] = v
      end
    end
    local d = days:get_as_obj(year, 'PENTECOST'):i(1)
    local endof_pentecost = days:get_as_obj(year, 'ENDOF_PENTECOST')
    while d < endof_pentecost do
      add(d:md())
      d:i()
    end
    return table.unpack(result)
  end
}

CREATE_DAYS_ENTRY {
  desc = "Неделя 1-я по Пятидесятнице, Всех святых",
  keys = { 'SUN1_AFTER_PENTECOST', 'ALL_SAINTS' },
  calc = function(year) return days:get_as_obj(year, 'PENTECOST_SUN'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Неделя 2-я по Пятидесятнице. Всех святых, в земле Русской просиявших",
  keys = { 'SUN2_AFTER_PENTECOST', 'ALL_RUS_SAINTS' },
  calc = function(year) return days:get_as_obj(year, 'SUN1_AFTER_PENTECOST'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Неделя 3-я по Пятидесятнице",
  keys = { 'SUN3_AFTER_PENTECOST' },
  calc = function(year) return days:get_as_obj(year, 'SUN2_AFTER_PENTECOST'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Неделя 4-я по Пятидесятнице",
  keys = { 'SUN4_AFTER_PENTECOST' },
  calc = function(year) return days:get_as_obj(year, 'SUN3_AFTER_PENTECOST'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Неделя о мытаре́ и фарисе́е",
  keys = { 'PUBLICAN_PHARISEE_SUN' },
  calc = function(year) return days:get_as_obj(year, 'PASHA'):d(70):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Неделя о блудном сыне",
  keys = { 'PRODIGAL_SON_SUN' },
  calc = function(year) return days:get_as_obj(year, 'PUBLICAN_PHARISEE_SUN'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Неделя мясопу́стная, о Страшном Суде",
  keys = { 'DREAD_JUDGEMENT_SUN', 'JUDG_SUN' },
  calc = function(year) return days:get_as_obj(year, 'PRODIGAL_SON_SUN'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Понедельник сырный",
  keys = { 'CHEESE_MON' },
  calc = function(year) return days:get_as_obj(year, 'DREAD_JUDGEMENT_SUN'):i(1):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Вторник сырный",
  keys = { 'CHEESE_TUE' },
  calc = function(year) return days:get_as_obj(year, 'DREAD_JUDGEMENT_SUN'):i(2):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Среда сырная",
  keys = { 'CHEESE_WED' },
  calc = function(year) return days:get_as_obj(year, 'DREAD_JUDGEMENT_SUN'):i(3):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Четверг сырный",
  keys = { 'CHEESE_THU' },
  calc = function(year) return days:get_as_obj(year, 'DREAD_JUDGEMENT_SUN'):i(4):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Пятница сырная",
  keys = { 'CHEESE_FRI' },
  calc = function(year) return days:get_as_obj(year, 'DREAD_JUDGEMENT_SUN'):i(5):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Суббота сырная",
  keys = { 'CHEESE_SAT' },
  calc = function(year) return days:get_as_obj(year, 'DREAD_JUDGEMENT_SUN'):i(6):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Неделя сыропустная. Воспоминание Адамова изгнания. Прощеное воскресенье",
  keys = { 'CHEESE_SUN', 'FORGIVENESS_SUN', 'FORGIVENESS' },
  calc = function(year) return days:get_as_obj(year, 'DREAD_JUDGEMENT_SUN'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Понедельник 1-й седмицы. Начало Великого поста",
  keys = { 'LENT_WEEK1_MON', 'LENT_BEGIN', 'LENT_MON1' },
  calc = function(year) return days:get_as_obj(year, 'CHEESE_SUN'):i(1):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Сре́тение Господа Бога и Спаса нашего Иисуса Христа",
  keys = { 'GOD_MEETING' },
  calc = function(year)
    local result = Date:new(year,2,2)
    local lent_begin = days:get_as_obj(year, 'LENT_WEEK1_MON')
    while result >= lent_begin do result:d() end
    return result:md()
  end
}

CREATE_DAYS_ENTRY {
  desc = "Суббота мясопу́стная. Вселенская родительская суббота",
  keys = { 'MEMORIAL_SAT' },
  calc = function(year)
    local result = days:get_as_obj(year, 'DREAD_JUDGEMENT_SUN'):d()
    local god_meeting = days:get_as_obj(year, 'GOD_MEETING')
    if result == god_meeting then result:d(7) end
    return result:md()
  end
}

CREATE_DAYS_ENTRY {
  desc = "Вторник 1-й седмицы великого поста",
  keys = { 'LENT_WEEK1_TUE', 'LENT_TUE1' },
  calc = function(year) return days:get_as_obj(year, 'CHEESE_SUN'):i(2):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Среда 1-й седмицы великого поста",
  keys = { 'LENT_WEEK1_WED', 'LENT_WED1' },
  calc = function(year) return days:get_as_obj(year, 'CHEESE_SUN'):i(3):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Четверг 1-й седмицы великого поста",
  keys = { 'LENT_WEEK1_THU', 'LENT_THU1' },
  calc = function(year) return days:get_as_obj(year, 'CHEESE_SUN'):i(4):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Пятница 1-й седмицы великого поста",
  keys = { 'LENT_WEEK1_FRI', 'LENT_FRI1' },
  calc = function(year) return days:get_as_obj(year, 'CHEESE_SUN'):i(5):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Суббота 1-й седмицы великого поста. Вмч. Феодора Тирона",
  keys = { 'LENT_WEEK1_SAT', 'LENT_SAT1', 'THEODOR_SAT', 'FEODOR_SAT' },
  calc = function(year) return days:get_as_obj(year, 'CHEESE_SUN'):i(6):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Неделя 1-я Великого поста. Торжество Православия",
  keys = { 'LENT_SUN1', 'ORTHODOXY_TRIUMPH' },
  calc = function(year) return days:get_as_obj(year, 'CHEESE_SUN'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Понедельник 2-й седмицы великого поста",
  keys = { 'LENT_WEEK2_MON' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN1'):i(1):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Вторник 2-й седмицы великого поста",
  keys = { 'LENT_WEEK2_TUE' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN1'):i(2):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Среда 2-й седмицы великого поста",
  keys = { 'LENT_WEEK2_WED' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN1'):i(3):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Четверг 2-й седмицы великого поста",
  keys = { 'LENT_WEEK2_THU' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN1'):i(4):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Пятница 2-й седмицы великого поста",
  keys = { 'LENT_WEEK2_FRI' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN1'):i(5):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Суббота 2-й седмицы великого поста",
  keys = { 'LENT_WEEK2_SAT' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN1'):i(6):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Неделя 2-я Великого поста. Свт. Григория Паламы, архиеп. Фессалонитского",
  keys = { 'LENT_SUN2', 'GREGORY_PALAMA' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN1'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Понедельник 3-й седмицы великого поста",
  keys = { 'LENT_WEEK3_MON' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN2'):i(1):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Вторник 3-й седмицы великого поста",
  keys = { 'LENT_WEEK3_TUE' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN2'):i(2):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Среда 3-й седмицы великого поста",
  keys = { 'LENT_WEEK3_WED' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN2'):i(3):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Четверг 3-й седмицы великого поста",
  keys = { 'LENT_WEEK3_THU' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN2'):i(4):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Пятница 3-й седмицы великого поста",
  keys = { 'LENT_WEEK3_FRI' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN2'):i(5):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Суббота 3-й седмицы великого поста",
  keys = { 'LENT_WEEK3_SAT' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN2'):i(6):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Неделя 3-я Великого поста, Крестопоклонная",
  keys = { 'LENT_SUN3', 'CROSS_WORSHIP' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN2'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Понедельник 4-й седмицы вел. поста, Крестопоклонной",
  keys = { 'LENT_WEEK4_MON' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN3'):i(1):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Вторник 4-й седмицы вел. поста, Крестопоклонной",
  keys = { 'LENT_WEEK4_TUE' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN3'):i(2):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Среда 4-й седмицы вел. поста, Крестопоклонной",
  keys = { 'LENT_WEEK4_WED' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN3'):i(3):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Четверг 4-й седмицы вел. поста, Крестопоклонной",
  keys = { 'LENT_WEEK4_THU' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN3'):i(4):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Пятница 4-й седмицы вел. поста, Крестопоклонной",
  keys = { 'LENT_WEEK4_FRI' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN3'):i(5):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Суббота 4-й седмицы вел. поста, Крестопоклонной",
  keys = { 'LENT_WEEK4_SAT' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN3'):i(6):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Неделя 4-я Великого поста. Прп. Иоанна Лествичника",
  keys = { 'LENT_SUN4', 'IOAN_LADDER', 'IOANN_LADDER' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN3'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Понедельник 5-й седмицы великого поста",
  keys = { 'LENT_WEEK5_MON' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN4'):i(1):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Вторник 5-й седмицы великого поста",
  keys = { 'LENT_WEEK5_TUE' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN4'):i(2):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Среда 5-й седмицы великого поста",
  keys = { 'LENT_WEEK5_WED' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN4'):i(3):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Четверг 5-й седмицы великого поста",
  keys = { 'LENT_WEEK5_THU' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN4'):i(4):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Великий канон, Стояние Марии Египетской",
  keys = { 'GREAT_CANON' },
  calc = function(year)
    local result = days:get_as_obj(year, 'LENT_WEEK5_THU')
    if result.month==3 and (result.day==25 or result.day==26) then result:d(2) end
    return result:md()
  end
}

CREATE_DAYS_ENTRY {
  desc = "Пятница 5-й седмицы великого поста",
  keys = { 'LENT_WEEK5_FRI' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN4'):i(5):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Суббота 5-й седмицы великого поста. Суббота Ака́фиста. Похвала́ Пресвятой Богородицы",
  keys = { 'LENT_WEEK5_SAT', 'AKAFIST_SAT', 'AKATHIST_SAT', 'THEOTOKOS_LAUDATION' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN4'):i(6):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Неделя 5-я Великого поста. Прп. Марии Египетской",
  keys = { 'LENT_SUN5', 'MARY_OF_EGYPT' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN4'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Понедельник 6-й седмицы великого поста, ва́ий",
  keys = { 'LENT_WEEK6_MON', 'PALM_MON' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN5'):i(1):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Вторник 6-й седмицы великого поста, ва́ий",
  keys = { 'LENT_WEEK6_TUE', 'PALM_TUE' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN5'):i(2):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Среда 6-й седмицы великого поста, ва́ий",
  keys = { 'LENT_WEEK6_WED', 'PALM_WED' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN5'):i(3):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Четверг 6-й седмицы великого поста, ва́ий",
  keys = { 'LENT_WEEK6_THU', 'PALM_THU' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN5'):i(4):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Пятница 6-й седмицы великого поста, ва́ий",
  keys = { 'LENT_WEEK6_FRI', 'PALM_FRI' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN5'):i(5):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Суббота 6-й седмицы великого поста, ва́ий. Лазарева суббота",
  keys = { 'LENT_WEEK6_SAT', 'LAZAR_SAT', 'LAZARUS_SAT', 'PALM_SAT' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN5'):i(6):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Неделя ва́ий (цветоно́сная, Вербное воскресенье). Вход Господень в Иерусалим",
  keys = { 'LENT_SUN6', 'PALM_SUN', 'JERUSALEM_ENTRANCE' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN5'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Страстна́я седмица. Великий Понедельник",
  keys = { 'LENT_WEEK7_MON', 'GREAT_MON' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN6'):i(1):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Страстна́я седмица. Великий Вторник",
  keys = { 'LENT_WEEK7_TUE', 'GREAT_TUE' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN6'):i(2):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Страстна́я седмица. Великая Среда",
  keys = { 'LENT_WEEK7_WED', 'GREAT_WED' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN6'):i(3):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Страстна́я седмица. Великий Четверг. Воспоминание Тайной Ве́чери",
  keys = { 'LENT_WEEK7_THU', 'GREAT_THU' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN6'):i(4):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Страстна́я седмица. Великая Пятница",
  keys = { 'LENT_WEEK7_FRI', 'GREAT_FRI' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN6'):i(5):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Страстна́я седмица. Великая Суббота",
  keys = { 'LENT_WEEK7_SAT', 'GREAT_SAT', 'LENT_END' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN6'):i(6):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Суббота пред Воздвижением",
  keys = { 'SAT_BEFORE_EXALTATION' },
  calc = function(year) return Date:new(year,9,13):dtowd(6):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Неделя пред Воздвижением",
  keys = { 'SUN_BEFORE_EXALTATION' },
  calc = function(year) return Date:new(year,9,13):dtowd(0):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Суббота по Воздвижении",
  keys = { 'SAT_AFTER_EXALTATION' },
  calc = function(year) return Date:new(year,9,15):itowd(6):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Неделя по Воздвижении",
  keys = { 'SUN_AFTER_EXALTATION' },
  calc = function(year) return Date:new(year,9,15):itowd(0):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Память святых отцов VII Вселенского Собора",
  keys = { 'FATHERS_ECU_COUNCIL_7', 'COUNCIL_7' },
  calc = function(year)
    local result = Date:new(year,10,11)
    local i = result:wd()
    if i==1 or i==2 or i==3 then result:d(i)
    elseif i==4 or i==5 or i==6 then result:i(7-i) end
    return result:md()
  end
}

CREATE_DAYS_ENTRY {
  desc = "Димитриевская родительская суббота",
  keys = { 'DIMITRI_SAT' },
  calc = function(year)
    local result = Date:new(year,10,25)
    repeat
      if(result:wd() == 6 and result.day ~= 22) then break; end
      result:d()
    until false
    return result:md()
  end
}

CREATE_DAYS_ENTRY {
  desc = "Суббота пред Рождеством Христовым",
  keys = { 'SAT_BEFORE_CHRISTMAS' },
  calc = function(year) return Date:new(year,12,24):dtowd(6):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Неделя пред Рождеством Христовым, святых отец",
  keys = { 'SUN_BEFORE_CHRISTMAS' },
  calc = function(year) return Date:new(year,12,24):dtowd(0):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Неделя святых пра́отец",
  keys = { 'HOLY_FOREFATHERS_SUN' },
  calc = function(year) return days:get_as_obj(year, 'SUN_BEFORE_CHRISTMAS'):d(1):dtowd(0):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Суббота по Рождестве Христовом",
  keys = { 'SAT_AFTER_CHRISTMAS' },
  calc = function(year)
    local result = Date:new(year,12,25)
    local i = result:wd()
    if i==1 then result:assign{12,30}     -- типикон стр.380
    elseif i==2 then result:assign{12,29}
    elseif i==3 then result:assign{12,28}
    elseif i==4 then result:assign{12,27}
    elseif i==5 then result:assign{12,26}
    else result:assign{12,31} end
    if ( result:wd() == 6 ) then return result:md() end
    return 0,0
  end
}

CREATE_DAYS_ENTRY {
  desc = "Чтения субботы по Рождестве Христовом",-- когда не выпадает на субботу
  keys = { 'SAT_AFTER_CHRISTMAS_READINGS' },
  calc = function(year)
    local result = Date:new(year,12,25)
    local i = result:wd()
    if i==1 then result:assign{12,30}
    elseif i==2 then result:assign{12,29}
    elseif i==3 then result:assign{12,28}
    elseif i==4 then result:assign{12,27}
    elseif i==5 then result:assign{12,26}
    else result:assign{12,31} end
    if ( result:wd() ~= 6 ) then return result:md() end
    return 0,0
  end
}

CREATE_DAYS_ENTRY {
  desc = "Неделя по Рождестве Христовом",
  keys = { 'SUN_AFTER_CHRISTMAS' },
  calc = function(year)
    local result = Date:new(year,12,25)
    local i = result:wd()
    if i==1 then result:assign{12,31}      -- типикон стр.380
    elseif i==2 then result:assign{12,30}
    elseif i==3 then result:assign{12,29}
    elseif i==4 then result:assign{12,28}
    elseif i==5 then result:assign{12,27}
    else result:assign{12,26} end
    if ( result:wd() == 0 ) then return result:md() end
    return 0,0
  end
}

CREATE_DAYS_ENTRY {
  desc = "Чтения недели по Рождестве Христовом",-- когда не выпадает на воскресенье
  keys = { 'SUN_AFTER_CHRISTMAS_READINGS' },
  calc = function(year)
    local result = Date:new(year,12,25)
    local i = result:wd()
    if i==1 then result:assign{12,31}
    elseif i==2 then result:assign{12,30}
    elseif i==3 then result:assign{12,29}
    elseif i==4 then result:assign{12,28}
    elseif i==5 then result:assign{12,27}
    else result:assign{12,26} end
    if ( result:wd() ~= 0 ) then return result:md() end
    return 0,0
  end
}

CREATE_DAYS_ENTRY {
  desc = "Правв. Иосифа Обручника, Давида царя и Иакова, брата Господня",
  keys = { 'SAINTS_JOSEPH_DAVID_JAMES' },
  calc = function(year)
    local m, d = days.SUN_AFTER_CHRISTMAS.calc(year)
    if m==0 then m, d = days.SUN_AFTER_CHRISTMAS_READINGS.calc(year) end
    return m, d
  end
}

CREATE_DAYS_ENTRY {
  desc = "Суббота перед Богоявлением",
  keys = { 'SAT_BEFORE_BAPTISM', 'SAT_BEFORE_THEOPHANY' },
  calc = function(year)
    local result = {}
    local add = function(...)
      for i, v in ipairs{...} do
        result[#result+1] = v
      end
    end
    local i = Date:new(year,12,25):wd() -- типикон стр.380
    if i > -1 and i < 2 then add(12, 31-i) end
    i = year-1
    if i==0 then i = INDICTION_LENGTH end
    i = Date:new(i,12,25):wd()
    if i>1 and i<7 then add(1, 7-i) end
    if #result == 0 then add(0, 0) end
    return table.unpack(result)
  end
}

CREATE_DAYS_ENTRY {
  desc = "Неделя перед Богоявлением",
  keys = { 'SUN_BEFORE_BAPTISM', 'SUN_BEFORE_THEOPHANY' },
  calc = function(year)
    local result = Date:new(year, 1, 1)
    local i = year-1
    if i==0 then i = INDICTION_LENGTH end
    i = Date:new(i,12,25):wd()
    if i==3 then result:assign{1,5}
    elseif i==4 then result:assign{1,4}
    elseif i==5 then result:assign{1,3}
    elseif i==6 then result:assign{1,2} end
    if (result:wd() == 0) then return result:md() end
    return 0,0
  end
}

CREATE_DAYS_ENTRY {
  desc = "Чтения недели пред Богоявлением",-- когда не выпадает на воскресенье
  keys = { 'SUN_BEFORE_BAPTISM_READINGS', 'SUN_BEFORE_THEOPHANY_READINGS' },
  calc = function(year)
    local result = Date:new(year, 1, 1)
    local i = year-1
    if i==0 then i = INDICTION_LENGTH end
    i = Date:new(i,12,25):wd()
    if i==3 then result:assign{1,5}
    elseif i==4 then result:assign{1,4}
    elseif i==5 then result:assign{1,3}
    elseif i==6 then result:assign{1,2} end
    if (result:wd() ~= 0) then return result:md() end
    return 0,0
  end
}

CREATE_DAYS_ENTRY {
  desc = "Суббота по Богоявлении",
  keys = { 'SAT_AFTER_BAPTISM', 'SAT_AFTER_THEOPHANY' },
  calc = function(year) return Date:new(year,1,7):itowd(6):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Неделя по Богоявлении",
  keys = { 'SUN_AFTER_BAPTISM', 'SUN_AFTER_THEOPHANY' },
  calc = function(year) return Date:new(year,1,7):itowd(0):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Собор новомучеников и исповедников Церкви Русской",
  keys = { 'NEW_MARTYRS_OF_RUSSIA', 'RUS_MARTYRS' },
  calc = function(year)
    local result = Date:new(year,1,25)
    local i = result:wd()
    if i==1 or i==2 or i==3 then result:d(i)
    elseif i==4 or i==5 or i==6 then result:i(7-i) end
    return result:md()
  end
}

CREATE_DAYS_ENTRY {
  desc = "Собор 3-x свят. Василия Великого, Григория Богослова и Иоанна Златоустого",
  keys = { 'CONVENTION_OF_3_HIERARCHS', 'HIERARCHS_3' },
  calc = function(year)
    local result = Date:new(year,1,30)
    local d1 = days:get_as_obj(year, 'CHEESE_WED')
    local d2 = days:get_as_obj(year, 'CHEESE_FRI')
    local d3 = days:get_as_obj(year, 'MEMORIAL_SAT')
    if result==d1 or result==d2 or result==d3 then result:d() end
    return result:md()
  end
}

CREATE_DAYS_ENTRY {
  desc = "Предпразднство Сре́тения Господня",
  keys = { 'FOREFEAST_GOD_MEETING' },
  calc = function(year)
    local result = Date:new(year, 2, 1)
    if result == days:get_as_obj(year, 'GOD_MEETING') then return 0,0 end
    if result == days:get_as_obj(year, 'MEMORIAL_SAT') then result:d() end
    return result:md()
  end
}

CREATE_DAYS_ENTRY {
  desc = "Отдание праздника Сретения Господня",
  keys = { 'ENDOF_GOD_MEETING' },
  calc = function(year) -- типикон, стр.501
    local dd = days:get_as_obj(year, 'GOD_MEETING')
    local forgiveness = days:get_as_obj(year, 'CHEESE_SUN')
    if dd == forgiveness  then return 0,0 end
    local result = Date:new(year, 2, 9)
    local t1 = days:get_as_obj(year, 'PRODIGAL_SON_SUN')
    local t2 = days:get_as_obj(year, 'PRODIGAL_SON_SUN'):i(2)
    if(dd>=t1 and dd<=t2) then result = days:get_as_obj(year, 'PRODIGAL_SON_SUN'):i(5); end
    t1:i(3)
    t2 = Date:new(t1:ymd()):i(3)
    if(dd>=t1 and dd<=t2) then result = days:get_as_obj(year, 'CHEESE_TUE') end
    t1 = days:get_as_obj(year, 'DREAD_JUDGEMENT_SUN')
    t2 = days:get_as_obj(year, 'CHEESE_MON')
    if(dd>=t1 and dd<=t2) then result = days:get_as_obj(year, 'CHEESE_THU') end
    t1 = days:get_as_obj(year, 'CHEESE_TUE')
    t2 = days:get_as_obj(year, 'CHEESE_WED')
    if(dd>=t1 and dd<=t2) then result = days:get_as_obj(year, 'CHEESE_SAT') end
    t1 = days:get_as_obj(year, 'CHEESE_THU')
    t2 = days:get_as_obj(year, 'CHEESE_SAT')
    if(dd>=t1 and dd<=t2) then result = forgiveness end
    if(result == days:get_as_obj(year, 'MEMORIAL_SAT')) then result:d() end
    return result:md()
  end
}

CREATE_DAYS_ENTRY {
  desc = "Попразднство Сретения Господня",
  keys = { 'AFTERFEAST_GOD_MEETING' },
  calc = function(year)
    local end_m, end_d = days.ENDOF_GOD_MEETING.calc(year)
    if end_m==0 then return 0,0 end
    local result = {}
    local add = function(...)
      for i, v in ipairs{...} do
        result[#result+1] = v
      end
    end
    local d = days:get_as_obj(year, 'GOD_MEETING'):i(1)
    local endof_god_meeting = Date:new(year, end_m, end_d)
    while d < endof_god_meeting do
      add(d:md())
      d:i()
    end
    if #result==0 then add(0,0) end
    return table.unpack(result)
  end
}

CREATE_DAYS_ENTRY {
  desc = "Первое и второе Обре́тение главы Иоанна Предтечи",
  keys = { 'JOHN_BAPTIST_HEAD_DISCOVERY_1_2', 'IOAN_HEAD_FINDING_12', 'IOANN_HEAD_FINDING_12' },
  calc = function(year)
    local result = Date:new(year,2,24)
    local d1 = days:get_as_obj(year, 'CHEESE_WED')
    local d2 = days:get_as_obj(year, 'CHEESE_FRI')
    local d3 = days:get_as_obj(year, 'MEMORIAL_SAT')
    local d4 = days:get_as_obj(year, 'LENT_BEGIN')
    local d5 = days:get_as_obj(year, 'LENT_SAT1')
    if result==d1 or result==d2 or result==d3 or result==d4 then result:d() end
    if result>d4 and result<d5 then result = d5 end
    return result:md()
  end
}

CREATE_DAYS_ENTRY {
  desc = "Третье обре́тение главы Предтечи и Крестителя Господня Иоанна",
  keys = { 'JOHN_BAPTIST_HEAD_DISCOVERY_3', 'IOAN_HEAD_FINDING_3', 'IOANN_HEAD_FINDING_3' },
  calc = function(year)
    local result = Date:new(year,5,25)
    local trinity_sat = days:get_as_obj(year, 'TRINITY_SAT')
    local holy_spirit_day = days:get_as_obj(year, 'HOLY_SPIRIT_DAY')
    local all_saints = days:get_as_obj(year, 'ALL_SAINTS')
    local pentecost = days:get_as_obj(year, 'PENTECOST')
    if( result==all_saints or result==trinity_sat ) then result.day = 23
    elseif( result==holy_spirit_day ) then result.day = 26
    elseif( result==pentecost ) then result.day = 22 end
    return result:md()
  end
}

CREATE_DAYS_ENTRY {
  desc = "Святых сорока́ мучеников, в Севастийском е́зере мучившихся",
  keys = { 'HOLY_FORTY_MARTYRS_OF_SEBASTE', 'MARTYRS_40_SEBASTE', 'MARTYRS_40' },
  calc = function(year)
    local result = Date:new(year,3,9)
    local akafist_sat = days:get_as_obj(year, 'AKAFIST_SAT')
    local lent_week4_wed = days:get_as_obj(year, 'LENT_WEEK4_WED')
    local lent_week5_thu = days:get_as_obj(year, 'LENT_WEEK5_THU')
    local forgiveness = days:get_as_obj(year, 'FORGIVENESS')
    local lent_sat1 = days:get_as_obj(year, 'LENT_SAT1')
    if result == lent_week4_wed then result:d()
    elseif result == lent_week5_thu then result:d(2)
    elseif result == akafist_sat then result:i()
    elseif result > forgiveness and result < lent_sat1 then result = lent_sat1 end
    return result:md()
  end
}

CREATE_DAYS_ENTRY {
  desc = "Предпразднство Благовещения Пресвятой Богородицы",
  keys = { 'FOREFEAST_GOD_MOTHER_ANNUNCIATION', 'FOREFEAST_ANNUNCIATION' },
  calc = function(year)
    local result = Date:new(year,3,25)
    if result < days:get_as_obj(year, 'GREAT_MON') then
      result.day = 24
      if result == days:get_as_obj(year, 'LAZAR_SAT') then result.day = 22
      elseif result == days:get_as_obj(year, 'LENT_WEEK5_THU') or
             result == days:get_as_obj(year, 'LENT_WEEK5_TUE') then result.day = 23 end
      return result:md()
    end
    return 0,0
  end
}

CREATE_DAYS_ENTRY {
  desc = "Отдание праздника Благовещения Пресвятой Богородицы",
  keys = { 'ENDOF_GOD_MOTHER_ANNUNCIATION', 'ENDOF_ANNUNCIATION' },
  calc = function(year)
    local result = Date:new(year,3,26)
    if result < days:get_as_obj(year, 'LAZAR_SAT') then return result:md()
    else return 0,0 end
  end
}

CREATE_DAYS_ENTRY {
  desc = "Вмч. Гео́ргия Победоно́сца",
  keys = { 'HOLY_GREAT_MARTYR_GEORGE', 'MARTYR_GEORG' },
  calc = function(year)
    local result = Date:new(year,4,23)
    local great_thu = days:get_as_obj(year, 'GREAT_THU')
    local bright_mon = days:get_as_obj(year, 'BRIGHT_MON')
    if result > great_thu and result < bright_mon then result = bright_mon end
    return result:md()
  end
}

CREATE_DAYS_ENTRY {
  desc = "Память святых отцов шести Вселенских Соборов",
  keys = { 'FATHERS_ECU_COUNCIL_1_6', 'COUNCIL_1_6' },
  calc = function(year)
    local result = Date:new(year,7,16)
    local i = result:wd()
    if i==1 or i==2 or i==3 then result:dtowd(0)
    elseif i==4 or i==5 or i==6 then result:itowd(0) end
    return result:md()
  end
}

CREATE_DAYS_ENTRY {
  desc = "Двунадесятый переходящий праздник",
  keys = { 'MOVEABLE_FEAST', 'MOVE_FEAST' },
  calc = function(year)
    local palm_sun = days:get_as_obj(year, 'PALM_SUN')
    local ascension = days:get_as_obj(year, 'ASCENSION')
    local pentecost = days:get_as_obj(year, 'PENTECOST')
    local result =
    {
      palm_sun.month, palm_sun.day,
      ascension.month, ascension.day,
      pentecost.month, pentecost.day
    }
    return table.unpack(result)
  end
}

CREATE_DAYS_ENTRY {
  desc = "Двунадесятый непереходящий праздник",
  keys = { 'IMMOVEABLE_FEAST', 'IMMOVE_FEAST' },
  calc = function(year)
    local god_meeting = days:get_as_obj(year, 'GOD_MEETING')
    local result =
    {
      1, 6,
      god_meeting.month, god_meeting.day,
      3, 25,
      8, 6,
      8, 15,
      9, 8,
      9, 14,
      11, 21,
      12,25
    }
    return table.unpack(result)
  end
}

CREATE_DAYS_ENTRY {
  desc = "Великий праздник",
  keys = { 'GREAT_FEAST' },
  calc = function(year)
    local result =
    {
      1, 1,
      6, 24,
      6, 29,
      8, 29,
      10, 1
    }
    return table.unpack(result)
  end
}

CREATE_DAYS_ENTRY {
  desc = "Великий пост",
  keys = { 'GREAT_LENT' },
  calc = function(year)
    local result = {}
    local add = function(...)
      for i, v in ipairs{...} do
        result[#result+1] = v
      end
    end
    local date = days:get_as_obj(year, 'LENT_BEGIN')
    local pasha = days:get_as_obj(year, 'PASHA')
    while date < pasha do
      add(date:md())
      date:i()
    end
    return table.unpack(result)
  end
}

CREATE_DAYS_ENTRY {
  desc = "Петров пост",
  keys = { 'APOSTOL_LENT' },
  calc = function(year)
    local result = {}
    local add = function(...)
      for i, v in ipairs{...} do
        result[#result+1] = v
      end
    end
    local date = days:get_as_obj(year, 'ALL_SAINTS'):i()
    local sentinel = Date:new(year,6,29)
    while date < sentinel do
      add(date:md())
      date:i()
    end
    return table.unpack(result)
  end
}

CREATE_DAYS_ENTRY {
  desc = "Рождественский пост",
  keys = { 'CHRISTMAS_LENT' },
  calc = function(year)
    local result = {}
    local add = function(...)
      for i, v in ipairs{...} do
        result[#result+1] = v
      end
    end
    local date = Date:new(year,11,15)
    local sentinel = Date:new(year,12,25)
    while date < sentinel do
      add(date:md())
      date:i()
    end
    return table.unpack(result)
  end
}

CREATE_DAYS_ENTRY {
  desc = "Успенский пост",
  keys = { 'ASSUMPTION_LENT' },
  calc = function(year)
    local result = {}
    local add = function(...)
      for i, v in ipairs{...} do
        result[#result+1] = v
      end
    end
    local date = Date:new(year,8,1)
    local sentinel = Date:new(year,8,15)
    while date < sentinel do
      add(date:md())
      date:i()
    end
    return table.unpack(result)
  end
}

CREATE_DAYS_ENTRY {
  desc = "Сплошная седмица - Светлая",
  keys = { 'SOLID_WEEK_BRIGHT' },
  calc = function(year)
    local result = {}
    local add = function(...)
      for i, v in ipairs{...} do
        result[#result+1] = v
      end
    end
    local date = days:get_as_obj(year, 'PASHA')
    local sentinel = days:get_as_obj(year, 'ANTIPASHA')
    while date < sentinel do
      add(date:md())
      date:i()
    end
    return table.unpack(result)
  end
}

CREATE_DAYS_ENTRY {
  desc = "Сплошная седмица - Святки",
  keys = { 'SOLID_WEEK_CHRISTMAS' },
  calc = function(year)
    local result = {}
    local add = function(...)
      for i, v in ipairs{...} do
        result[#result+1] = v
      end
    end
    add(1,1)
    add(1,2)
    add(1,3)
    add(1,4)
    add(12,25)
    add(12,26)
    add(12,27)
    add(12,28)
    add(12,29)
    add(12,30)
    add(12,31)
    return table.unpack(result)
  end
}

CREATE_DAYS_ENTRY {
  desc = "Сплошная седмица - Троицкая",
  keys = { 'SOLID_WEEK_PENTECOST' },
  calc = function(year)
    local result = {}
    local add = function(...)
      for i, v in ipairs{...} do
        result[#result+1] = v
      end
    end
    local date = days:get_as_obj(year, 'PENTECOST')
    local sentinel = days:get_as_obj(year, 'ALL_SAINTS')
    while date < sentinel do
      add(date:md())
      date:i()
    end
    return table.unpack(result)
  end
}

CREATE_DAYS_ENTRY {
  desc = "Сплошная седмица - Сырная (Масленица)",
  keys = { 'SOLID_WEEK_CHEESE' },
  calc = function(year)
    local result = {}
    local add = function(...)
      for i, v in ipairs{...} do
        result[#result+1] = v
      end
    end
    local date = days:get_as_obj(year, 'CHEESE_MON')
    local sentinel = days:get_as_obj(year, 'LENT_BEGIN')
    while date < sentinel do
      add(date:md())
      date:i()
    end
    return table.unpack(result)
  end
}

CREATE_DAYS_ENTRY {
  desc = "Сплошная седмица - Мытаря и фарисея",
  keys = { 'SOLID_WEEK_PUBLICAN_PHARISEE' },
  calc = function(year)
    local result = {}
    local add = function(...)
      for i, v in ipairs{...} do
        result[#result+1] = v
      end
    end
    local date = days:get_as_obj(year, 'PUBLICAN_PHARISEE_SUN')
    local sentinel = days:get_as_obj(year, 'PUBLICAN_PHARISEE_SUN'):i(7)
    while date < sentinel do
      add(date:md())
      date:i()
    end
    return table.unpack(result)
  end
}

CREATE_DAYS_ENTRY {
  desc = "иконы Божией Матери «Акафистная Дионисиатская (Мироточивая)»",
  keys = { 'MARIAN_ICON_AKATHISTDIONYSIATA' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN4'):i(6):md() end
}

CREATE_DAYS_ENTRY {
  desc = "иконы Божией Матери «Аз есмь с вами, и никтоже на вы (Леуши́нская)»",
  keys = { 'MARIAN_ICON_AZYESMSAMILEUSHINSKAYA' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN4'):i(6):md() end
}

CREATE_DAYS_ENTRY {
  desc = "иконы Божией Матери «Девпетуровская-Тамбовская»",
  keys = { 'MARIAN_ICON_DEVPETUROVSKAYATAMBOVSKAYA' },
  calc = function(year)
    local result = Date:new(year,2,28)
    if result:l() then result:i() end
    return result:md()
  end
}

CREATE_DAYS_ENTRY {
  desc = "иконы Божией Матери «Дубенская (Красногорская)»",
  keys = { 'MARIAN_ICON_DUBENSKAYAKRASNOGORSKAYA' },
  calc = function(year) return days:get_as_obj(year, 'SUN4_AFTER_EASTER'):i(3):md() end
}

CREATE_DAYS_ENTRY {
  desc = "иконы Божией Матери «Моздокская (Иверская)»",
  keys = { 'MARIAN_ICON_MOZDOKSKAYAIVERSKAYA' },
  calc = function(year) return days:get_as_obj(year, 'SUN4_AFTER_EASTER'):i(3):md() end
}

CREATE_DAYS_ENTRY {
  desc = "иконы Божией Матери «Дектоурская (Доктоурская)»",
  keys = { 'MARIAN_ICON_DOKTOURSKAYA', 'MARIAN_ICON_DEKTOURSKAYA' },
  calc = function(year) return days:get_as_obj(year, 'PENTECOST_SUN'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "иконы Божией Матери «Избавление От Бед Страждущих»",
  keys = { 'MARIAN_ICON_IZBAVLENIEOTBED', 'MARIAN_ICON_DELIVERANCEFROMAFFLICTIONS' },
  calc = function(year) return days:get_as_obj(year, 'PENTECOST_SUN'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "иконы Божией Матери «Нерушимая Стена»",
  keys = { 'MARIAN_ICON_UNBREAKABLEWALL' },
  calc = function(year) return days:get_as_obj(year, 'PENTECOST_SUN'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "иконы Божией Матери «Умягчение Злых Сердец»",
  keys = { 'MARIAN_ICON_SOFTENINGOFEVILHEARTS' },
  calc = function(year) return days:get_as_obj(year, 'PENTECOST_SUN'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "иконы Божией Матери «Живоносный Источник»",
  keys = { 'MARIAN_ICON_LIFEGIVINGSPRING' },
  calc = function(year) return days:get_as_obj(year, 'PASHA'):i(5):md() end
}

CREATE_DAYS_ENTRY {
  desc = "иконы Божией Матери «Межеричская (Жизнеподательница)»",
  keys = { 'MARIAN_ICON_ZHIZNEPODATELNITSA', 'MARIAN_ICON_MEZHIRICHSKAYA' },
  calc = function(year) return days:get_as_obj(year, 'SUN6_AFTER_EASTER'):i(2):md() end
}

CREATE_DAYS_ENTRY {
  desc = "иконы Божией Матери «Зна́мение Курская-Коренная»",
  keys = { 'MARIAN_ICON_KURSKROOTSIGN' },
  calc = function(year) return days:get_as_obj(year, 'SUN1_AFTER_PENTECOST'):i(5):md() end
}

CREATE_DAYS_ENTRY {
  desc = "иконы Божией Матери «Табынская»",
  keys = { 'MARIAN_ICON_TABYNSKAYA' },
  calc = function(year) return days:get_as_obj(year, 'SUN1_AFTER_PENTECOST'):i(5):md() end
}

CREATE_DAYS_ENTRY {
  desc = "иконы Божией Матери «Иверская»",
  keys = { 'MARIAN_ICON_IVERSKAYA' },
  calc = function(year) return days:get_as_obj(year, 'PASHA'):i(2):md() end
}

CREATE_DAYS_ENTRY {
  desc = "иконы Божией Матери «Одигитрия Шуйская»",
  keys = { 'MARIAN_ICON_HODEGETRIASHUYSKAYA' },
  calc = function(year) return days:get_as_obj(year, 'PASHA'):i(2):md() end
}

CREATE_DAYS_ENTRY {
  desc = "иконы Божией Матери «Кипрская (Стромынская)»",
  keys = { 'MARIAN_ICON_CYPRUSSTROMYNSKAYA' },
  calc = function(year) return days:get_as_obj(year, 'CHEESE_SUN'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "иконы Божией Матери «Кипрская»",
  keys = { 'MARIAN_ICON_CYPRUS' },
  calc = function(year) return days:get_as_obj(year, 'PENTECOST_SUN'):i(1):md() end
}

CREATE_DAYS_ENTRY {
  desc = "иконы Божией Матери «Тупичевская»",
  keys = { 'MARIAN_ICON_TUPICHEVSKAYA' },
  calc = function(year) return days:get_as_obj(year, 'PENTECOST_SUN'):i(1):md() end
}

CREATE_DAYS_ENTRY {
  desc = "иконы Божией Матери «Казанская Коробейниковская»",
  keys = { 'MARIAN_ICON_KAZANKOROBEINIKOVSKAYA' },
  calc = function(year) return Date:new(year,6,18):itowd(0):md() end
}

CREATE_DAYS_ENTRY {
  desc = "иконы Божией Матери «Прибавление Ума»",
  keys = { 'MARIAN_ICON_ADDITIONOFMIND' },
  calc = function(year) return Date:new(year,8,16):itowd(0):md() end
}

CREATE_DAYS_ENTRY {
  desc = "иконы Божией Матери «Марьиногорская»",
  keys = { 'MARIAN_ICON_MARYINOGORSKAYA' },
  calc = function(year) return days:get_as_obj(year, 'SUN1_AFTER_PENTECOST'):i(4):md() end
}

CREATE_DAYS_ENTRY {
  desc = "иконы Божией Матери «Споручница грешных Корецкая»",
  keys = { 'MARIAN_ICON_SURETYOFSINNERSKORETSKAYA' },
  calc = function(year) return days:get_as_obj(year, 'PENTECOST_SUN'):i(4):md() end
}

CREATE_DAYS_ENTRY {
  desc = "иконы Божией Матери «Умиление Псковско-Печерская»",
  keys = { 'MARIAN_ICON_TENDERNESSPSKOVPECHERSKAYA' },
  calc = function(year) return days:get_as_obj(year, 'SUN6_AFTER_EASTER'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "иконы Божией Матери «Челнская»",
  keys = { 'MARIAN_ICON_CHELNSKAYA' },
  calc = function(year) return days:get_as_obj(year, 'SUN6_AFTER_EASTER'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "иконы Божией Матери «Касперовская»",
  keys = { 'MARIAN_ICON_KASPEROVSKAYA' },
  calc = function(year) return days:get_as_obj(year, 'PASHA'):i(3):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Прп. Варлаа́ма Ху́тынского",
  keys = { 'PREP_VARLAAM_HUT' },
  calc = function(year) return days:get_as_obj(year, 'SUN1_AFTER_PENTECOST'):i(5):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Перенесение мощей блгвв. кн. Петра, в иночестве Давида, и кн. Февронии, в иночестве Евфросинии, Муромских чудотворцев",
  keys = { 'BLAG_KN_PETR_FEVRONIYA' },
  calc = function(year) return Date:new(year,9,6):dtowd(0):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Прп. Пахомия Кенского",
  keys = { 'PREP_PAHOMIY_KENSK' },
  calc = function(year) return days:get_as_obj(year, 'SAT_AFTER_THEOPHANY'):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Прп. Шио Мгвимского (Груз.)",
  keys = { 'PREP_SHIO_MGVIM' },
  calc = function(year) return days:get_as_obj(year, 'CHEESE_THU'):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Мчч. Христодула и Анастасии Патрских, убиенных в Ахаии",
  keys = { 'MUCH_HRISTODUL_ANASTASIA_PATR' },
  calc = function(year) return days:get_as_obj(year, 'PASHA'):i(2):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Прав. Иосифа Аримафейского и Никодима",
  keys = { 'PRAV_IOSIF_NIKODIM' },
  calc = function(year) return days:get_as_obj(year, 'ANTIPASHA'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Блгв. Тамары, царицы Грузинской",
  keys = { 'BLAG_TAMARA' },
  calc = function(year) return days:get_as_obj(year, 'ANTIPASHA'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Перенесение мощей мч. Авраамия Болгарского",
  keys = { 'MUCH_AVRAAMIY_BOLG' },
  calc = function(year) return days:get_as_obj(year, 'SUN3_AFTER_EASTER'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Прав. Тавифы",
  keys = { 'PRAV_TAVIFA' },
  calc = function(year) return days:get_as_obj(year, 'SUN3_AFTER_EASTER'):i(7):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Мучеников, в долине Ферейдан (Иран) от персов пострадавших (Груз.)",
  keys = { 'MUCH_FEREIDAN' },
  calc = function(year) return days:get_as_obj(year, 'ASCENSION'):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Прп. Додо Гареджийского (Груз.)",
  keys = { 'PREP_DODO_GARED' },
  calc = function(year) return days:get_as_obj(year, 'SUN7_AFTER_EASTER'):i(3):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Прп. Давида Гареджийского (Груз.)",
  keys = { 'PREP_DAVID_GARED' },
  calc = function(year) return days:get_as_obj(year, 'SUN7_AFTER_EASTER'):i(4):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Свт. Арсения, еп. Тверского",
  keys = { 'SVT_ARSENIY_TVER' },
  calc = function(year) return Date:new(year,6,30):itowd(0):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Прпп. Тихона, Василия и Никона Соколовских",
  keys = { 'PREP_TIHON_VASILIY_NIKON' },
  calc = function(year) return days:get_as_obj(year, 'SVT_ARSENIY_TVER'):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Прмчч. Неофита, Ионы, Неофита, Ионы и Парфения Липсийских",
  keys = { 'PREP_MUCH_LIPS' },
  calc = function(year) return Date:new(year,6,27):itowd(0):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Собор Валаамских святых",
  keys = { 'SOBOR_VALAAM' },
  calc = function(year) return Date:new(year,8,7):itowd(0):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Собор всех Бессребреников",
  keys = { 'SOBOR_BESSREBR' },
  calc = function(year)
    local result = Date:new(year,11,1)
    local i = result:wd()
    if i==1 or i==2 or i==3 then result:d(i)
    elseif i==4 or i==5 or i==6 then result:i(7-i) end
    return result:md()
  end
}

CREATE_DAYS_ENTRY {
  desc = "Собор Тверских святых",
  keys = { 'SOBOR_TVER' },
  calc = function(year) return days:get_as_obj(year, 'SVT_ARSENIY_TVER'):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Собор Кузбасских святых",
  keys = { 'SOBOR_KUZBAS' },
  calc = function(year) return Date:new(year,8,31):dtowd(0):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Преподобномучеников отцов Давидо-Гареджийских (Груз.)",
  keys = { 'SOBOR_DAVID_GARED' },
  calc = function(year) return days:get_as_obj(year, 'BRIGHT_TUE'):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Собор Алтайских святых",
  keys = { 'SOBOR_ALTAY' },
  calc = function(year) return Date:new(year,9,7):itowd(0):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Собор всех преподобных и Богоносных отцов, во Святой Горе Афонской просиявших",
  keys = { 'SOBOR_PREP_AFON' },
  calc = function(year) return days:get_as_obj(year, 'SUN2_AFTER_PENTECOST'):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Собор Белорусских святых",
  keys = { 'SOBOR_BELRUS' },
  calc = function(year) return days:get_as_obj(year, 'SUN3_AFTER_PENTECOST'):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Собор Вологодских святых",
  keys = { 'SOBOR_VOLOGD' },
  calc = function(year) return days:get_as_obj(year, 'SUN3_AFTER_PENTECOST'):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Собор Новгородских святых",
  keys = { 'SOBOR_NOVGOROD' },
  calc = function(year) return days:get_as_obj(year, 'SUN3_AFTER_PENTECOST'):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Собор Псковских святых",
  keys = { 'SOBOR_PSKOV' },
  calc = function(year) return days:get_as_obj(year, 'SUN3_AFTER_PENTECOST'):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Собор святых Санкт-Петербургской митрополии",
  keys = { 'SOBOR_PITER' },
  calc = function(year) return days:get_as_obj(year, 'SUN3_AFTER_PENTECOST'):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Собор святых Удмуртской земли",
  keys = { 'SOBOR_UDMURT' },
  calc = function(year) return days:get_as_obj(year, 'SUN3_AFTER_PENTECOST'):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Собор всех святых, в земле Волгоградской просиявших",
  keys = { 'SOBOR_VOLGOGRAD' },
  calc = function(year) return days:get_as_obj(year, 'SUN3_AFTER_PENTECOST'):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Собор святых, в земле Испанской и Португальской просиявших",
  keys = { 'SOBOR_SPAIN' },
  calc = function(year) return Date:new(year,9,28):dtowd(0):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Собор святых Кубанской митрополии",
  keys = { 'SOBOR_KUBAN' },
  calc = function(year) return Date:new(year,9,16):itowd(0):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Собор святых Челябинской митрополии",
  keys = { 'SOBOR_CHELYABINSK' },
  calc = function(year)
    local result = Date:new(year,9,27):itowd(0)
    local pokrov = Date:new(year,10,1)
    if result==pokrov then result:d():dtowd(0) end
    return result:md()
  end
}

CREATE_DAYS_ENTRY {
  desc = "Собор Московских святых",
  keys = { 'SOBOR_MOSCOW' },
  calc = function(year) return Date:new(year,8,25):dtowd(0):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Собор святых Нижегородской митрополии",
  keys = { 'SOBOR_NIJEGORODSK' },
  calc = function(year) return Date:new(year,8,26):itowd(0):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Собор Саратовских святых",
  keys = { 'SOBOR_SARATOV' },
  calc = function(year)
    local result = Date:new(year,8,31)
    local i = result:wd()
    if i==1 or i==2 or i==3 then result:d(i)
    elseif i==4 or i==5 or i==6 then result:i(7-i) end
    return result:md()
  end
}

CREATE_DAYS_ENTRY {
  desc = "Собор новомучеников, в Бутове пострадавших",
  keys = { 'SOBOR_BUTOV' },
  calc = function(year) return days:get_as_obj(year, 'WEEK4_AFTER_EASTER_SAT'):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Собор новомучеников и исповедников Казахстанских",
  keys = { 'SOBOR_KAZAHSTAN' },
  calc = function(year) return Date:new(year,9,3):itowd(0):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Собор новомучеников и исповедников земли Карельской",
  keys = { 'SOBOR_KAREL' },
  calc = function(year) return Date:new(year,10,18):itowd(0):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Собор святых Пермской митрополии",
  keys = { 'SOBOR_PERM' },
  calc = function(year) return Date:new(year,1,29):itowd(0):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Собор преподобных отцов Псково-Печерских",
  keys = { 'SOBOR_PREP_PSKOVOPECH' },
  calc = function(year) return days:get_as_obj(year, 'SUN4_AFTER_PENTECOST'):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Собор преподобных отцов, на Богошественной Горе Синай подвизавшихся",
  keys = { 'SOBOR_PREP_SINAY' },
  calc = function(year) return days:get_as_obj(year, 'BRIGHT_WED'):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Собор мучеников Холмских и Подляшских",
  keys = { 'SOBOR_MUCH_HOLMSK' },
  calc = function(year) return Date:new(year,5,19):itowd(0):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Собор всех преподобных отцов, в подвиге просиявших",
  keys = { 'SOBOR_ALL_PREP' },
  calc = function(year) return days:get_as_obj(year, 'CHEESE_SAT'):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Собор всех преподобных отцов Киево-Печерских",
  keys = { 'SOBOR_PREP_KIEVOPECH' },
  calc = function(year) return days:get_as_obj(year, 'LENT_SUN2'):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Собор Смоленских святых",
  keys = { 'SOBOR_SMOLENSK' },
  calc = function(year) return Date:new(year,7,27):dtowd(0):md() end
}

CREATE_DAYS_ENTRY {
  desc = "Собор Аланских святых",
  keys = { 'SOBOR_ALAN' },
  calc = function(year)
    local result = Date:new(year,11,10)
    local i = result:wd()
    if i==1 or i==2 or i==3 then result:d(i)
    elseif i==4 or i==5 or i==6 then result:i(7-i) end
    return result:md()
  end
}

CREATE_DAYS_ENTRY {
  desc = "Собор святых, в земле Германской просиявших",
  keys = { 'SOBOR_GERMAN' },
  calc = function(year)
    local result = Date:new(year,9,20)
    local i = result:wd()
    if i==1 or i==2 or i==3 then result:d(i)
    elseif i==4 or i==5 or i==6 then result:i(7-i) end
    return result:md()
  end
}

-- извлечение из таблицы значений методом 'calc'
function days:get(year, key)
  if type(key)~='string' or self[key]==nil then
    error"days:get function error"
  end
  return self[key]["calc"](year)
end

-- извлечение из таблицы значений в виде объектов класса Date
function days:get_as_obj(year, key)
  local result = {}
  local t = { self:get(year, key) }
  for i = 1, #t, 2 do
    if t[i] and t[i+1] and t[i] > 0 and t[i+1] > 0 then
      result[#result + 1] = Date:new(year, t[i], t[i+1])
    end
  end
  return table.unpack(result)
end

-- итератор по ключам таблицы days
function days:iterator_by_firstkeys()
  local a = {}
  for k,v in pairs(self) do
    if type(v) == 'table' and rawget(v, 'calc') ~= nil then
      a[#a + 1] = k
    end
  end
  table.sort(a, function(x, y) return self[x].index < self[y].index end)
  local i = 0
  return function()
    i = i + 1
    if i == 1 then return a[i], self[a[i]] end
    if not a[i] then return nil,nil end
    while self[a[i]].desc == self[a[i-1]].desc do i = i + 1 end
    return a[i], self[a[i]]
  end
end

-- итератор по алиасам ключей таблицы days
function days:iterator_by_aliaskeys()
  local t = {}
  for n in self:iterator_by_firstkeys() do t[n] = true end
  local a = {}
  for k,v in pairs(self) do
    if not t[k] and type(v) == 'table' and rawget(v, 'calc') ~= nil then
      a[#a + 1] = k
    end
  end
  table.sort(a, function(x, y) return self[x].index < self[y].index end)
  local i = 0
  return function()
    i = i + 1
    return a[i], self[a[i]]
  end
end

-- индексированиe для быстрого поиска дат
days.ymd = setmetatable({}, {
  __index = (function()
    local initialized = false
    return function(tbl, key)
      if not initialized then
        local days_first_keys_str = {}
        for k,v in days:iterator_by_firstkeys() do
          days_first_keys_str[#days_first_keys_str+1] = k
        end
        for y = 1, INDICTION_LENGTH do
          for p = 1, #days_first_keys_str do
            local dates = { days[days_first_keys_str[p]].calc(y) }
            if dates[1]==0 then goto continue end
            for i=1, #dates, 2 do
              local m = dates[i]
              local d = dates[i+1]
              local k = string.format("%.3d%.2d%.2d", y, m, d)
              local t1 = {}
              if rawget(tbl, k) ~= nil then t1 = rawget(tbl, k) end
              t1[#t1 + 1] = days_first_keys_str[p]
              rawset(tbl, k, t1)
            end
            ::continue::
          end
        end
        initialized = true
      end
      return rawget(tbl, key)
    end
  end)()
})

--
local alias_to_key_cache = {}
local alias_to_key_initialized = false
function days:alias_to_key(param)
  if not alias_to_key_initialized then
    local key_by_desc = {}
    for k,v in self:iterator_by_firstkeys() do
      alias_to_key_cache[k] = k
      key_by_desc[v.desc] = k
    end
    for k,v in self:iterator_by_aliaskeys() do
      alias_to_key_cache[k] = key_by_desc[v.desc]
    end
    alias_to_key_initialized = true
  end
  return alias_to_key_cache[param]
end

--#######################################################################--
--#####                'liturgy_day_evangelie' table                #####--
--#######################################################################--

local liturgy_day_evangelie = {}
--[[
    Инварианты:
      >  'liturgy_day_evangelie' - ассоциативный массив таблиц, строковые ключи
         уникальны и определяют одну запись из приложения богослужебного евангелия
      >  Ключи должны быть 2-х видов: 1) соответствовать ключам таблицы 'days' или
         2) соответствовать шаблону '(%d%d)(%d)' где первое вхождение это
         номер по пятидесятнице, второе - день недели (0 - вс, 1 - пн, 2 - вт ...)
      >  поле 'book_index' элемента массива должно содержать порядковый номер
         евангелия (1 - от матфея, 2 - от марка ...)
      >  поле 'zachalo' элемента массива должно содержать номер зачала из
         богослужебного евангелия
      >  поле 'comment' элемента массива должно содержать нумерацию стихов для
         соответствующего зачала в виде строки
--]]

-- ф-ция добавления новой записи в таблицу
local function CREATE_LITURGY_DAY_EVANGELIE_ENTRY (t)
  if type(t) ~= 'table' or
     type(t.book_index) ~= 'number' or
     type(t.zachalo) ~= 'number' or
     type(t.comment) ~= 'string'
  then error"CREATE_LITURGY_DAY_EVANGELIE_ENTRY function error" end
  local q = {
    book_index = t.book_index,
    zachalo = t.zachalo,
    comment = t.comment
  }
  if type(t.days_key) == 'string' then
    liturgy_day_evangelie[t.days_key] = q
  elseif type(t.n_after_pentecost) == 'number' and type(t.weekday) == 'number' then
    liturgy_day_evangelie[string.format("%.2d%d", t.n_after_pentecost, t.weekday)] = q
  else
    error"CREATE_LITURGY_DAY_EVANGELIE_ENTRY function error"
  end
end

-- заполнение таблицы
CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'EASTER',
  book_index = 4,
  zachalo = 1,
  comment = 'Ин., 1 зач., I, 1-17.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'BRIGHT_MON',
  book_index = 4,
  zachalo = 2,
  comment = 'Ин., 2 зач., I, 18-28.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'BRIGHT_TUE',
  book_index = 3,
  zachalo = 113,
  comment = 'Лк., 113 зач., XXIV, 12-35.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'BRIGHT_WED',
  book_index = 4,
  zachalo = 4,
  comment = 'Ин., 4 зач., I, 35-51.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'BRIGHT_THU',
  book_index = 4,
  zachalo = 8,
  comment = 'Ин., 8 зач., III, 1-15.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'BRIGHT_FRI',
  book_index = 4,
  zachalo = 7,
  comment = 'Ин., 7 зач., II, 12-22.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'BRIGHT_SAT',
  book_index = 4,
  zachalo = 11,
  comment = 'Ин., 11 зач., III, 22-33.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'SUN2_AFTER_EASTER',
  book_index = 4,
  zachalo = 65,
  comment = 'Ин., 65 зач., XX, 19-31.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK2_AFTER_EASTER_MON',
  book_index = 4,
  zachalo = 6,
  comment = 'Ин., 6 зач., II, 1-11.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK2_AFTER_EASTER_TUE',
  book_index = 4,
  zachalo = 10,
  comment = 'Ин., 10 зач., III, 16-21.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK2_AFTER_EASTER_WED',
  book_index = 4,
  zachalo = 15,
  comment = 'Ин., 15 зач., V, 17-24.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK2_AFTER_EASTER_THU',
  book_index = 4,
  zachalo = 16,
  comment = 'Ин., 16 зач., V, 24-30.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK2_AFTER_EASTER_FRI',
  book_index = 4,
  zachalo = 17,
  comment = 'Ин., 17 зач., V, 30 - VI, 2.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK2_AFTER_EASTER_SAT',
  book_index = 4,
  zachalo = 19,
  comment = 'Ин., 19 зач., VI, 14-27.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'SUN3_AFTER_EASTER',
  book_index = 2,
  zachalo = 69,
  comment = 'Мк., 69 зач., XV, 43 - XVI, 8.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK3_AFTER_EASTER_MON',
  book_index = 4,
  zachalo = 13,
  comment = 'Ин., 13 зач., IV, 46-54.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK3_AFTER_EASTER_TUE',
  book_index = 4,
  zachalo = 20,
  comment = 'Ин., 20 зач., VI, 27-33.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK3_AFTER_EASTER_WED',
  book_index = 4,
  zachalo = 21,
  comment = 'Ин., 21 зач., VI, 35-39.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK3_AFTER_EASTER_THU',
  book_index = 4,
  zachalo = 22,
  comment = 'Ин., 22 зач., VI, 40-44.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK3_AFTER_EASTER_FRI',
  book_index = 4,
  zachalo = 23,
  comment = 'Ин., 23 зач., VI, 48-54.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK3_AFTER_EASTER_SAT',
  book_index = 4,
  zachalo = 52,
  comment = 'Ин., 52 зач., XV, 17 - XVI, 2.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'SUN4_AFTER_EASTER',
  book_index = 4,
  zachalo = 14,
  comment = 'Ин., 14 зач., V, 1-15.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK4_AFTER_EASTER_MON',
  book_index = 4,
  zachalo = 24,
  comment = 'Ин., 24 зач., VI, 56-69.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK4_AFTER_EASTER_TUE',
  book_index = 4,
  zachalo = 25,
  comment = 'Ин., 25 зач., VII, 1-13.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK4_AFTER_EASTER_WED',
  book_index = 4,
  zachalo = 26,
  comment = 'Ин., 26 зач., VII, 14-30.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK4_AFTER_EASTER_THU',
  book_index = 4,
  zachalo = 29,
  comment = 'Ин., 29 зач., VIII, 12-20.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK4_AFTER_EASTER_FRI',
  book_index = 4,
  zachalo = 30,
  comment = 'Ин., 30 зач., VIII, 21-30.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK4_AFTER_EASTER_SAT',
  book_index = 4,
  zachalo = 31,
  comment = 'Ин., 31 зач., VIII, 31-42.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'SUN5_AFTER_EASTER',
  book_index = 4,
  zachalo = 12,
  comment = 'Ин., 12 зач., IV, 5-42.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK5_AFTER_EASTER_MON',
  book_index = 4,
  zachalo = 32,
  comment = 'Ин., 32 зач., VIII, 42-51.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK5_AFTER_EASTER_TUE',
  book_index = 4,
  zachalo = 33,
  comment = 'Ин., 33 зач., VIII, 51-59.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK5_AFTER_EASTER_WED',
  book_index = 4,
  zachalo = 18,
  comment = 'Ин., 18 зач., VI, 5-14.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK5_AFTER_EASTER_THU',
  book_index = 4,
  zachalo = 35,
  comment = 'Ин., 35 зач., IX, 39 - X, 9.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK5_AFTER_EASTER_FRI',
  book_index = 4,
  zachalo = 37,
  comment = 'Ин., 37 зач., X, 17-28.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK5_AFTER_EASTER_SAT',
  book_index = 4,
  zachalo = 38,
  comment = 'Ин., 38 зач., X, 27-38.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'SUN6_AFTER_EASTER',
  book_index = 4,
  zachalo = 34,
  comment = 'Ин., 34 зач., IX, 1-38.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK6_AFTER_EASTER_MON',
  book_index = 4,
  zachalo = 40,
  comment = 'Ин., 40 зач., XI, 47-57.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK6_AFTER_EASTER_TUE',
  book_index = 4,
  zachalo = 42,
  comment = 'Ин., 42 зач., XII, 19-36.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK6_AFTER_EASTER_WED',
  book_index = 4,
  zachalo = 43,
  comment = 'Ин., 43 зач., XII, 36-47.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK6_AFTER_EASTER_THU',
  book_index = 3,
  zachalo = 114,
  comment = 'Лк., 114 зач., XXIV, 36-53.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK6_AFTER_EASTER_FRI',
  book_index = 4,
  zachalo = 47,
  comment = 'Ин., 47 зач., XIV, 1-11.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK6_AFTER_EASTER_SAT',
  book_index = 4,
  zachalo = 48,
  comment = 'Ин., 48 зач., XIV, 10-21.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'SUN7_AFTER_EASTER',
  book_index = 4,
  zachalo = 56,
  comment = 'Ин., 56 зач., XVII, 1-13.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK7_AFTER_EASTER_MON',
  book_index = 4,
  zachalo = 49,
  comment = 'Ин., 49 зач., XIV, 27 - XV, 7.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK7_AFTER_EASTER_TUE',
  book_index = 4,
  zachalo = 53,
  comment = 'Ин., 53 зач., XVI, 2-13.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK7_AFTER_EASTER_WED',
  book_index = 4,
  zachalo = 54,
  comment = 'Ин., 54 зач., XVI, 15-23.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK7_AFTER_EASTER_THU',
  book_index = 4,
  zachalo = 55,
  comment = 'Ин., 55 зач., XVI, 23-33.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK7_AFTER_EASTER_FRI',
  book_index = 4,
  zachalo = 57,
  comment = 'Ин., 57 зач., XVII, 18-26.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'WEEK7_AFTER_EASTER_SAT',
  book_index = 4,
  zachalo = 67,
  comment = 'Ин., 67 зач., XXI, 15-25.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'LENT_WEEK1_SAT',
  book_index = 2,
  zachalo = 10,
  comment = 'Мк., 10 зач., II, 23 - III, 5.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'LENT_SUN1',
  book_index = 4,
  zachalo = 5,
  comment = 'Ин., 5 зач., I, 43-51.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'LENT_WEEK2_SAT',
  book_index = 2,
  zachalo = 6,
  comment = 'Мк., 6 зач., I, 35-44.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'LENT_SUN2',
  book_index = 2,
  zachalo = 7,
  comment = 'Мк., 7 зач., II, 1-12.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'LENT_WEEK3_SAT',
  book_index = 2,
  zachalo = 8,
  comment = 'Мк., 8 зач., II, 14-17.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'LENT_SUN3',
  book_index = 2,
  zachalo = 37,
  comment = 'Мк., 37 зач., VIII, 34 - IX, 1.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'LENT_WEEK4_SAT',
  book_index = 2,
  zachalo = 31,
  comment = 'Мк., 31 зач., VII, 31-37.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'LENT_SUN4',
  book_index = 2,
  zachalo = 40,
  comment = 'Мк., 40 зач., IX, 17-31.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'LENT_WEEK5_SAT',
  book_index = 2,
  zachalo = 35,
  comment = 'Мк., 35 зач., VIII, 27-31.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'LENT_SUN5',
  book_index = 2,
  zachalo = 47,
  comment = 'Мк., 47 зач., X, 32-45.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'LENT_WEEK6_SAT',
  book_index = 4,
  zachalo = 39,
  comment = 'Ин., 39 зач., XI, 1-45.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'LENT_SUN6',
  book_index = 4,
  zachalo = 41,
  comment = 'Ин., 41 зач., XII, 1-18.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'LENT_WEEK7_MON',
  book_index = 1,
  zachalo = 98,
  comment = 'Мф., 98 зач., XXIV, 3-35.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'LENT_WEEK7_TUE',
  book_index = 1,
  zachalo = 102,
  comment = 'Мф., 102 зач., XXIV, 36 - XXVI, 2.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'LENT_WEEK7_WED',
  book_index = 1,
  zachalo = 108,
  comment = 'Мф., 108 зач., XXVI, 6-16.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'LENT_WEEK7_THU',
  book_index = 1,
  zachalo = 107,
  comment = 'Мф., 107 зач., XXVI, 1-20. Ин., 44 зач., XIII, 3-17. Мф., 108 зач.(от полу́), XXVI, 21-39. Лк., 109 зач., XXII, 43-45. Мф., 108 зач., XXVI, 40 - XXVII, 2.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  days_key = 'LENT_WEEK7_SAT',
  book_index = 1,
  zachalo = 115,
  comment = 'Мф., 115 зач., XXVIII, 1-20.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 0,
  weekday = 0,
  book_index = 4,
  zachalo = 27,
  comment = 'Ин., 27 зач., VII, 37-52; VIII, 12.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 1,
  weekday = 0,
  book_index = 1,
  zachalo = 38,
  comment = 'Мф., 38 зач., X, 32-33, 37-38; XIX, 27-30.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 1,
  weekday = 1,
  book_index = 1,
  zachalo = 75,
  comment = 'Мф., 75 зач., XVIII, 10-20.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 1,
  weekday = 2,
  book_index = 1,
  zachalo = 10,
  comment = 'Мф., 10 зач., IV, 25 - V, 12.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 1,
  weekday = 3,
  book_index = 1,
  zachalo = 12,
  comment = 'Мф., 12 зач., V, 20-26.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 1,
  weekday = 4,
  book_index = 1,
  zachalo = 13,
  comment = 'Мф., 13 зач., V, 27-32.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 1,
  weekday = 5,
  book_index = 1,
  zachalo = 14,
  comment = 'Мф., 14 зач., V, 33-41.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 1,
  weekday = 6,
  book_index = 1,
  zachalo = 15,
  comment = 'Мф., 15 зач., V, 42-48.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 2,
  weekday = 0,
  book_index = 1,
  zachalo = 9,
  comment = 'Мф., 9 зач., IV, 18-23.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 2,
  weekday = 1,
  book_index = 1,
  zachalo = 19,
  comment = 'Мф., 19 зач., VI, 31-34; VII, 9-11.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 2,
  weekday = 2,
  book_index = 1,
  zachalo = 22,
  comment = 'Мф., 22 зач., VII, 15-21.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 2,
  weekday = 3,
  book_index = 1,
  zachalo = 23,
  comment = 'Мф., 23 зач., VII, 21-23.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 2,
  weekday = 4,
  book_index = 1,
  zachalo = 27,
  comment = 'Мф., 27 зач., VIII, 23-27.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 2,
  weekday = 5,
  book_index = 1,
  zachalo = 31,
  comment = 'Мф., 31 зач., IX, 14-17.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 2,
  weekday = 6,
  book_index = 1,
  zachalo = 20,
  comment = 'Мф., 20 зач., VII, 1-8.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 3,
  weekday = 0,
  book_index = 1,
  zachalo = 18,
  comment = 'Мф., 18 зач., VI, 22-33.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 3,
  weekday = 1,
  book_index = 1,
  zachalo = 34,
  comment = 'Мф., 34 зач., IX, 36 - X, 8.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 3,
  weekday = 2,
  book_index = 1,
  zachalo = 35,
  comment = 'Мф., 35 зач., X, 9-15.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 3,
  weekday = 3,
  book_index = 1,
  zachalo = 36,
  comment = 'Мф., 36 зач., X, 16-22.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 3,
  weekday = 4,
  book_index = 1,
  zachalo = 37,
  comment = 'Мф., 37 зач., X, 23-31.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 3,
  weekday = 5,
  book_index = 1,
  zachalo = 38,
  comment = 'Мф., 38 зач., X, 32-36; XI, 1.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 3,
  weekday = 6,
  book_index = 1,
  zachalo = 24,
  comment = 'Мф., 24 зач., VII, 24 - VIII, 4.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 4,
  weekday = 0,
  book_index = 1,
  zachalo = 25,
  comment = 'Мф., 25 зач., VIII, 5-13.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 4,
  weekday = 1,
  book_index = 1,
  zachalo = 40,
  comment = 'Мф., 40 зач., XI, 2-15.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 4,
  weekday = 2,
  book_index = 1,
  zachalo = 41,
  comment = 'Мф., 41 зач., XI, 16-20.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 4,
  weekday = 3,
  book_index = 1,
  zachalo = 42,
  comment = 'Мф., 42 зач., XI, 20-26.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 4,
  weekday = 4,
  book_index = 1,
  zachalo = 43,
  comment = 'Мф., 43 зач., XI, 27-30.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 4,
  weekday = 5,
  book_index = 1,
  zachalo = 44,
  comment = 'Мф., 44 зач., XII, 1-8.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 4,
  weekday = 6,
  book_index = 1,
  zachalo = 26,
  comment = 'Мф., 26 зач., VIII, 14-23.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 5,
  weekday = 0,
  book_index = 1,
  zachalo = 28,
  comment = 'Мф., 28 зач., VIII, 28 - IX, 1.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 5,
  weekday = 1,
  book_index = 1,
  zachalo = 45,
  comment = 'Мф., 45 зач., XII, 9-13.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 5,
  weekday = 2,
  book_index = 1,
  zachalo = 46,
  comment = 'Мф., 46 зач., XII, 14-16, 22-30.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 5,
  weekday = 3,
  book_index = 1,
  zachalo = 48,
  comment = 'Мф., 48 зач., XII, 38-45.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 5,
  weekday = 4,
  book_index = 1,
  zachalo = 49,
  comment = 'Мф., 49 зач., XII, 46 - XIII, 3.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 5,
  weekday = 5,
  book_index = 1,
  zachalo = 50,
  comment = 'Мф., 50 зач., XIII, 3-9.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 5,
  weekday = 6,
  book_index = 1,
  zachalo = 30,
  comment = 'Мф., 30 зач., IX, 9-13.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 6,
  weekday = 0,
  book_index = 1,
  zachalo = 29,
  comment = 'Мф., 29 зач., IX, 1-8.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 6,
  weekday = 1,
  book_index = 1,
  zachalo = 51,
  comment = 'Мф., 51 зач., XIII, 10-23.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 6,
  weekday = 2,
  book_index = 1,
  zachalo = 52,
  comment = 'Мф., 52 зач., XIII, 24-30.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 6,
  weekday = 3,
  book_index = 1,
  zachalo = 53,
  comment = 'Мф., 53 зач., XIII, 31-36.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 6,
  weekday = 4,
  book_index = 1,
  zachalo = 54,
  comment = 'Мф., 54 зач., XIII, 36-43.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 6,
  weekday = 5,
  book_index = 1,
  zachalo = 55,
  comment = 'Мф., 55 зач., XIII, 44-54.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 6,
  weekday = 6,
  book_index = 1,
  zachalo = 32,
  comment = 'Мф., 32 зач., IX, 18-26.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 7,
  weekday = 0,
  book_index = 1,
  zachalo = 33,
  comment = 'Мф., 33 зач., IX, 27-35.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 7,
  weekday = 1,
  book_index = 1,
  zachalo = 56,
  comment = 'Мф., 56 зач., XIII, 54-58.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 7,
  weekday = 2,
  book_index = 1,
  zachalo = 57,
  comment = 'Мф., 57 зач., XIV, 1-13.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 7,
  weekday = 3,
  book_index = 1,
  zachalo = 60,
  comment = 'Мф., 60 зач., XIV, 35 - XV, 11.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 7,
  weekday = 4,
  book_index = 1,
  zachalo = 61,
  comment = 'Мф., 61 зач., XV, 12-21.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 7,
  weekday = 5,
  book_index = 1,
  zachalo = 63,
  comment = 'Мф., 63 зач., XV, 29-31.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 7,
  weekday = 6,
  book_index = 1,
  zachalo = 39,
  comment = 'Мф., 39 зач., X, 37 - XI, 1.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 8,
  weekday = 0,
  book_index = 1,
  zachalo = 58,
  comment = 'Мф., 58 зач., XIV, 14-22.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 8,
  weekday = 1,
  book_index = 1,
  zachalo = 65,
  comment = 'Мф., 65 зач., XVI, 1-6.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 8,
  weekday = 2,
  book_index = 1,
  zachalo = 66,
  comment = 'Мф., 66 зач., XVI, 6-12.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 8,
  weekday = 3,
  book_index = 1,
  zachalo = 68,
  comment = 'Мф., 68 зач., XVI, 20-24.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 8,
  weekday = 4,
  book_index = 1,
  zachalo = 69,
  comment = 'Мф., 69 зач., XVI, 24-28.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 8,
  weekday = 5,
  book_index = 1,
  zachalo = 71,
  comment = 'Мф., 71 зач., XVII, 10-18.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 8,
  weekday = 6,
  book_index = 1,
  zachalo = 47,
  comment = 'Мф., 47 зач., XII, 30-37.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 9,
  weekday = 0,
  book_index = 1,
  zachalo = 59,
  comment = 'Мф., 59 зач., XIV, 22-34.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 9,
  weekday = 1,
  book_index = 1,
  zachalo = 74,
  comment = 'Мф., 74 зач., XVIII, 1-11.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 9,
  weekday = 2,
  book_index = 1,
  zachalo = 76,
  comment = 'Мф., 76 зач., XVIII, 18-22; XIX, 1-2, 13-15.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 9,
  weekday = 3,
  book_index = 1,
  zachalo = 80,
  comment = 'Мф., 80 зач., XX, 1-16.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 9,
  weekday = 4,
  book_index = 1,
  zachalo = 81,
  comment = 'Мф., 81 зач., XX, 17-28.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 9,
  weekday = 5,
  book_index = 1,
  zachalo = 83,
  comment = 'Мф., 83 зач., XXI, 1-11, 15-17.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 9,
  weekday = 6,
  book_index = 1,
  zachalo = 64,
  comment = 'Мф., 64 зач., XV, 32-39.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 10,
  weekday = 0,
  book_index = 1,
  zachalo = 72,
  comment = 'Мф., 72 зач., XVII, 14-23.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 10,
  weekday = 1,
  book_index = 1,
  zachalo = 84,
  comment = 'Мф., 84 зач., XXI, 18-22.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 10,
  weekday = 2,
  book_index = 1,
  zachalo = 85,
  comment = 'Мф., 85 зач., XXI, 23-27.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 10,
  weekday = 3,
  book_index = 1,
  zachalo = 86,
  comment = 'Мф., 86 зач., XXI, 28-32.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 10,
  weekday = 4,
  book_index = 1,
  zachalo = 88,
  comment = 'Мф., 88 зач., XXI, 43-46.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 10,
  weekday = 5,
  book_index = 1,
  zachalo = 91,
  comment = 'Мф., 91 зач., XXII, 23-33.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 10,
  weekday = 6,
  book_index = 1,
  zachalo = 73,
  comment = 'Мф., 73 зач., XVII, 24 - XVIII, 4.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 11,
  weekday = 0,
  book_index = 1,
  zachalo = 77,
  comment = 'Мф., 77 зач., XVIII, 23-35.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 11,
  weekday = 1,
  book_index = 1,
  zachalo = 94,
  comment = 'Мф., 94 зач., XXIII, 13-22.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 11,
  weekday = 2,
  book_index = 1,
  zachalo = 95,
  comment = 'Мф., 95 зач., XXIII, 23-28.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 11,
  weekday = 3,
  book_index = 1,
  zachalo = 96,
  comment = 'Мф., 96 зач., XXIII, 29-39.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 11,
  weekday = 4,
  book_index = 1,
  zachalo = 99,
  comment = 'Мф., 99 зач., XXIV, 13-28.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 11,
  weekday = 5,
  book_index = 1,
  zachalo = 100,
  comment = 'Мф., 100 зач., XXIV, 27-33, 42-51.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 11,
  weekday = 6,
  book_index = 1,
  zachalo = 78,
  comment = 'Мф., 78 зач., XIX, 3-12.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 12,
  weekday = 0,
  book_index = 1,
  zachalo = 79,
  comment = 'Мф., 79 зач., XIX, 16-26.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 12,
  weekday = 1,
  book_index = 2,
  zachalo = 2,
  comment = 'Мк., 2 зач., I, 9-15.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 12,
  weekday = 2,
  book_index = 2,
  zachalo = 3,
  comment = 'Мк., 3 зач., I, 16-22.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 12,
  weekday = 3,
  book_index = 2,
  zachalo = 4,
  comment = 'Мк., 4 зач., I, 23-28.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 12,
  weekday = 4,
  book_index = 2,
  zachalo = 5,
  comment = 'Мк., 5 зач., I, 29-35.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 12,
  weekday = 5,
  book_index = 2,
  zachalo = 9,
  comment = 'Мк., 9 зач., II, 18-22.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 12,
  weekday = 6,
  book_index = 1,
  zachalo = 82,
  comment = 'Мф., 82 зач., XX, 29-34.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 13,
  weekday = 0,
  book_index = 1,
  zachalo = 87,
  comment = 'Мф., 87 зач., XXI, 33-42.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 13,
  weekday = 1,
  book_index = 2,
  zachalo = 11,
  comment = 'Мк., 11 зач., III, 6-12.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 13,
  weekday = 2,
  book_index = 2,
  zachalo = 12,
  comment = 'Мк., 12 зач., III, 13-19.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 13,
  weekday = 3,
  book_index = 2,
  zachalo = 13,
  comment = 'Мк., 13 зач., III, 20-27.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 13,
  weekday = 4,
  book_index = 2,
  zachalo = 14,
  comment = 'Мк., 14 зач., III, 28-35.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 13,
  weekday = 5,
  book_index = 2,
  zachalo = 15,
  comment = 'Мк., 15 зач., IV, 1-9.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 13,
  weekday = 6,
  book_index = 1,
  zachalo = 90,
  comment = 'Мф., 90 зач., XXII, 15-22.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 14,
  weekday = 0,
  book_index = 1,
  zachalo = 89,
  comment = 'Мф., 89 зач., XXII, 1-14.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 14,
  weekday = 1,
  book_index = 2,
  zachalo = 16,
  comment = 'Мк., 16 зач., IV, 10-23.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 14,
  weekday = 2,
  book_index = 2,
  zachalo = 17,
  comment = 'Мк., 17 зач., IV, 24-34.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 14,
  weekday = 3,
  book_index = 2,
  zachalo = 18,
  comment = 'Мк., 18 зач., IV, 35-41.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 14,
  weekday = 4,
  book_index = 2,
  zachalo = 19,
  comment = 'Мк., 19 зач., V, 1-20.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 14,
  weekday = 5,
  book_index = 2,
  zachalo = 20,
  comment = 'Мк., 20 зач., V, 22-24, 35 - VI, 1.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 14,
  weekday = 6,
  book_index = 1,
  zachalo = 93,
  comment = 'Мф., 93 зач., XXIII, 1-12.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 15,
  weekday = 0,
  book_index = 1,
  zachalo = 92,
  comment = 'Мф., 92 зач., XXII, 35-46.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 15,
  weekday = 1,
  book_index = 2,
  zachalo = 21,
  comment = 'Мк., 21 зач., V, 24-34.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 15,
  weekday = 2,
  book_index = 2,
  zachalo = 22,
  comment = 'Мк., 22 зач., VI, 1-7.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 15,
  weekday = 3,
  book_index = 2,
  zachalo = 23,
  comment = 'Мк., 23 зач., VI, 7-13.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 15,
  weekday = 4,
  book_index = 2,
  zachalo = 25,
  comment = 'Мк., 25 зач., VI, 30-45.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 15,
  weekday = 5,
  book_index = 2,
  zachalo = 26,
  comment = 'Мк., 26 зач., VI, 45-53.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 15,
  weekday = 6,
  book_index = 1,
  zachalo = 97,
  comment = 'Мф., 97 зач., XXIV, 1-13.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 16,
  weekday = 0,
  book_index = 1,
  zachalo = 105,
  comment = 'Мф., 105 зач., XXV, 14-30.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 16,
  weekday = 1,
  book_index = 2,
  zachalo = 27,
  comment = 'Мк., 27 зач., VI, 54 - VII, 8.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 16,
  weekday = 2,
  book_index = 2,
  zachalo = 28,
  comment = 'Мк., 28 зач., VII, 5-16.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 16,
  weekday = 3,
  book_index = 2,
  zachalo = 29,
  comment = 'Мк., 29 зач., VII, 14-24.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 16,
  weekday = 4,
  book_index = 2,
  zachalo = 30,
  comment = 'Мк., 30 зач., VII, 24-30.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 16,
  weekday = 5,
  book_index = 2,
  zachalo = 32,
  comment = 'Мк., 32 зач., VIII, 1-10.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 16,
  weekday = 6,
  book_index = 1,
  zachalo = 101,
  comment = 'Мф., 101 зач., XXIV, 34-44.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 17,
  weekday = 0,
  book_index = 1,
  zachalo = 62,
  comment = 'Мф., 62 зач., XV, 21-28.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 17,
  weekday = 1,
  book_index = 2,
  zachalo = 48,
  comment = 'Мк., 48 зач., X, 46-52.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 17,
  weekday = 2,
  book_index = 2,
  zachalo = 50,
  comment = 'Мк., 50 зач., XI, 11-23.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 17,
  weekday = 3,
  book_index = 2,
  zachalo = 51,
  comment = 'Мк., 51 зач., XI, 23-26.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 17,
  weekday = 4,
  book_index = 2,
  zachalo = 52,
  comment = 'Мк., 52 зач., XI, 27-33.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 17,
  weekday = 5,
  book_index = 2,
  zachalo = 53,
  comment = 'Мк., 53 зач., XII, 1-12.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 17,
  weekday = 6,
  book_index = 1,
  zachalo = 104,
  comment = 'Мф., 104 зач., XXV, 1-13.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 18,
  weekday = 0,
  book_index = 3,
  zachalo = 17,
  comment = 'Лк., 17 зач., V, 1-11.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 18,
  weekday = 1,
  book_index = 3,
  zachalo = 10,
  comment = 'Лк., 10 зач., III, 19-22.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 18,
  weekday = 2,
  book_index = 3,
  zachalo = 11,
  comment = 'Лк., 11 зач., III, 23 - IV, 1.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 18,
  weekday = 3,
  book_index = 3,
  zachalo = 12,
  comment = 'Лк., 12 зач., IV, 1-15.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 18,
  weekday = 4,
  book_index = 3,
  zachalo = 13,
  comment = 'Лк., 13 зач., IV, 16-22.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 18,
  weekday = 5,
  book_index = 3,
  zachalo = 14,
  comment = 'Лк., 14 зач., IV, 22-30.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 18,
  weekday = 6,
  book_index = 3,
  zachalo = 15,
  comment = 'Лк., 15 зач., IV, 31-36.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 19,
  weekday = 0,
  book_index = 3,
  zachalo = 26,
  comment = 'Лк., 26 зач., VI, 31-36.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 19,
  weekday = 1,
  book_index = 3,
  zachalo = 16,
  comment = 'Лк., 16 зач., IV, 37-44.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 19,
  weekday = 2,
  book_index = 3,
  zachalo = 18,
  comment = 'Лк., 18 зач., V, 12-16.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 19,
  weekday = 3,
  book_index = 3,
  zachalo = 21,
  comment = 'Лк., 21 зач., V, 33-39.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 19,
  weekday = 4,
  book_index = 3,
  zachalo = 23,
  comment = 'Лк., 23 зач., VI, 12-19.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 19,
  weekday = 5,
  book_index = 3,
  zachalo = 24,
  comment = 'Лк., 24 зач., VI, 17-23.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 19,
  weekday = 6,
  book_index = 3,
  zachalo = 19,
  comment = 'Лк., 19 зач., V, 17-26.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 20,
  weekday = 0,
  book_index = 3,
  zachalo = 30,
  comment = 'Лк., 30 зач., VII, 11-16.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 20,
  weekday = 1,
  book_index = 3,
  zachalo = 25,
  comment = 'Лк., 25 зач., VI, 24-30.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 20,
  weekday = 2,
  book_index = 3,
  zachalo = 27,
  comment = 'Лк., 27 зач., VI, 37-45.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 20,
  weekday = 3,
  book_index = 3,
  zachalo = 28,
  comment = 'Лк., 28 зач., VI, 46 - VII, 1.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 20,
  weekday = 4,
  book_index = 3,
  zachalo = 31,
  comment = 'Лк., 31 зач., VII, 17-30.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 20,
  weekday = 5,
  book_index = 3,
  zachalo = 32,
  comment = 'Лк., 32 зач., VII, 31-35.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 20,
  weekday = 6,
  book_index = 3,
  zachalo = 20,
  comment = 'Лк., 20 зач., V, 27-32.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 21,
  weekday = 0,
  book_index = 3,
  zachalo = 35,
  comment = 'Лк., 35 зач., VIII, 5-15.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 21,
  weekday = 1,
  book_index = 3,
  zachalo = 33,
  comment = 'Лк., 33 зач., VII, 36-50.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 21,
  weekday = 2,
  book_index = 3,
  zachalo = 34,
  comment = 'Лк., 34 зач., VIII, 1-3.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 21,
  weekday = 3,
  book_index = 3,
  zachalo = 37,
  comment = 'Лк., 37 зач., VIII, 22-25.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 21,
  weekday = 4,
  book_index = 3,
  zachalo = 41,
  comment = 'Лк., 41 зач., IX, 7-11.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 21,
  weekday = 5,
  book_index = 3,
  zachalo = 42,
  comment = 'Лк., 42 зач., IX, 12-18.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 21,
  weekday = 6,
  book_index = 3,
  zachalo = 22,
  comment = 'Лк., 22 зач., VI, 1-10.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 22,
  weekday = 0,
  book_index = 3,
  zachalo = 83,
  comment = 'Лк., 83 зач., XVI, 19-31.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 22,
  weekday = 1,
  book_index = 3,
  zachalo = 43,
  comment = 'Лк., 43 зач., IX, 18-22.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 22,
  weekday = 2,
  book_index = 3,
  zachalo = 44,
  comment = 'Лк., 44 зач., IX, 23-27.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 22,
  weekday = 3,
  book_index = 3,
  zachalo = 47,
  comment = 'Лк., 47 зач., IX, 43-50.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 22,
  weekday = 4,
  book_index = 3,
  zachalo = 48,
  comment = 'Лк., 48 зач., IX, 49-56.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 22,
  weekday = 5,
  book_index = 3,
  zachalo = 50,
  comment = 'Лк., 50 зач., X, 1-15.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 22,
  weekday = 6,
  book_index = 3,
  zachalo = 29,
  comment = 'Лк., 29 зач., VII, 1-10.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 23,
  weekday = 0,
  book_index = 3,
  zachalo = 38,
  comment = 'Лк., 38 зач., VIII, 26-39.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 23,
  weekday = 1,
  book_index = 3,
  zachalo = 52,
  comment = 'Лк., 52 зач., X, 22-24.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 23,
  weekday = 2,
  book_index = 3,
  zachalo = 55,
  comment = 'Лк., 55 зач., XI, 1-10.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 23,
  weekday = 3,
  book_index = 3,
  zachalo = 56,
  comment = 'Лк., 56 зач., XI, 9-13.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 23,
  weekday = 4,
  book_index = 3,
  zachalo = 57,
  comment = 'Лк., 57 зач., XI, 14-23.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 23,
  weekday = 5,
  book_index = 3,
  zachalo = 58,
  comment = 'Лк., 58 зач., XI, 23-26.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 23,
  weekday = 6,
  book_index = 3,
  zachalo = 36,
  comment = 'Лк., 36 зач., VIII, 16-21.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 24,
  weekday = 0,
  book_index = 3,
  zachalo = 39,
  comment = 'Лк., 39 зач., VIII, 41-56.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 24,
  weekday = 1,
  book_index = 3,
  zachalo = 59,
  comment = 'Лк., 59 зач., XI, 29-33.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 24,
  weekday = 2,
  book_index = 3,
  zachalo = 60,
  comment = 'Лк., 60 зач., XI, 34-41.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 24,
  weekday = 3,
  book_index = 3,
  zachalo = 61,
  comment = 'Лк., 61 зач., XI, 42-46.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 24,
  weekday = 4,
  book_index = 3,
  zachalo = 62,
  comment = 'Лк., 62 зач., XI, 47 - XII, 1.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 24,
  weekday = 5,
  book_index = 3,
  zachalo = 63,
  comment = 'Лк., 63 зач., XII, 2-12.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 24,
  weekday = 6,
  book_index = 3,
  zachalo = 40,
  comment = 'Лк., 40 зач., IX, 1-6.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 25,
  weekday = 0,
  book_index = 3,
  zachalo = 53,
  comment = 'Лк., 53 зач., X, 25-37.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 25,
  weekday = 1,
  book_index = 3,
  zachalo = 65,
  comment = 'Лк., 65 зач., XII, 13-15, 22-31.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 25,
  weekday = 2,
  book_index = 3,
  zachalo = 68,
  comment = 'Лк., 68 зач., XII, 42-48.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 25,
  weekday = 3,
  book_index = 3,
  zachalo = 69,
  comment = 'Лк., 69 зач., XII, 48-59.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 25,
  weekday = 4,
  book_index = 3,
  zachalo = 70,
  comment = 'Лк., 70 зач., XIII, 1-9.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 25,
  weekday = 5,
  book_index = 3,
  zachalo = 73,
  comment = 'Лк., 73 зач., XIII, 31-35.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 25,
  weekday = 6,
  book_index = 3,
  zachalo = 46,
  comment = 'Лк., 46 зач., IX, 37-43.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 26,
  weekday = 0,
  book_index = 3,
  zachalo = 66,
  comment = 'Лк., 66 зач., XII, 16-21.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 26,
  weekday = 1,
  book_index = 3,
  zachalo = 75,
  comment = 'Лк., 75 зач., XIV, 12-15.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 26,
  weekday = 2,
  book_index = 3,
  zachalo = 77,
  comment = 'Лк., 77 зач., XIV, 25-35.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 26,
  weekday = 3,
  book_index = 3,
  zachalo = 78,
  comment = 'Лк., 78 зач., XV, 1-10.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 26,
  weekday = 4,
  book_index = 3,
  zachalo = 80,
  comment = 'Лк., 80 зач., XVI, 1-9.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 26,
  weekday = 5,
  book_index = 3,
  zachalo = 82,
  comment = 'Лк., 82 зач., XVI, 15-18; XVII, 1-4.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 26,
  weekday = 6,
  book_index = 3,
  zachalo = 49,
  comment = 'Лк., 49 зач., IX, 57-62.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 27,
  weekday = 0,
  book_index = 3,
  zachalo = 71,
  comment = 'Лк., 71 зач., XIII, 10-17.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 27,
  weekday = 1,
  book_index = 3,
  zachalo = 86,
  comment = 'Лк., 86 зач., XVII, 20-25.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 27,
  weekday = 2,
  book_index = 3,
  zachalo = 87,
  comment = 'Лк., 87 зач., XVII, 26-37.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 27,
  weekday = 3,
  book_index = 3,
  zachalo = 90,
  comment = 'Лк., 90 зач., XVIII, 15-17, 26-30.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 27,
  weekday = 4,
  book_index = 3,
  zachalo = 92,
  comment = 'Лк., 92 зач., XVIII, 31-34.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 27,
  weekday = 5,
  book_index = 3,
  zachalo = 95,
  comment = 'Лк., 95 зач., XIX, 12-28.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 27,
  weekday = 6,
  book_index = 3,
  zachalo = 51,
  comment = 'Лк., 51 зач. (от полу́ ), X, 19-21.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 28,
  weekday = 0,
  book_index = 3,
  zachalo = 76,
  comment = 'Лк., 76 зач., XIV, 16-24.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 28,
  weekday = 1,
  book_index = 3,
  zachalo = 97,
  comment = 'Лк., 97 зач., XIX, 37-44.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 28,
  weekday = 2,
  book_index = 3,
  zachalo = 98,
  comment = 'Лк., 98 зач., XIX, 45-48.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 28,
  weekday = 3,
  book_index = 3,
  zachalo = 99,
  comment = 'Лк., 99 зач., XX, 1-8.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 28,
  weekday = 4,
  book_index = 3,
  zachalo = 100,
  comment = 'Лк., 100 зач., XX, 9-18.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 28,
  weekday = 5,
  book_index = 3,
  zachalo = 101,
  comment = 'Лк., 101 зач., XX, 19-26.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 28,
  weekday = 6,
  book_index = 3,
  zachalo = 67,
  comment = 'Лк., 67 зач., XII, 32-40.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 29,
  weekday = 0,
  book_index = 3,
  zachalo = 85,
  comment = 'Лк., 85 зач., XVII, 12-19.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 29,
  weekday = 1,
  book_index = 3,
  zachalo = 102,
  comment = 'Лк., 102 зач., XX, 27-44.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 29,
  weekday = 2,
  book_index = 3,
  zachalo = 106,
  comment = 'Лк., 106 зач., XXI, 12-19.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 29,
  weekday = 3,
  book_index = 3,
  zachalo = 104,
  comment = 'Лк., 104 зач., XXI, 5-7, 10-11, 20-24.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 29,
  weekday = 4,
  book_index = 3,
  zachalo = 107,
  comment = 'Лк., 107 зач., XXI, 28-33.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 29,
  weekday = 5,
  book_index = 3,
  zachalo = 108,
  comment = 'Лк., 108 зач., XXI, 37 - XXII, 8.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 29,
  weekday = 6,
  book_index = 3,
  zachalo = 72,
  comment = 'Лк., 72 зач., XIII, 18-29.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 30,
  weekday = 0,
  book_index = 3,
  zachalo = 91,
  comment = 'Лк., 91 зач., XVIII, 18-27.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 30,
  weekday = 1,
  book_index = 2,
  zachalo = 33,
  comment = 'Мк., 33 зач., VIII, 11-21.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 30,
  weekday = 2,
  book_index = 2,
  zachalo = 34,
  comment = 'Мк., 34 зач., VIII, 22-26.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 30,
  weekday = 3,
  book_index = 2,
  zachalo = 36,
  comment = 'Мк., 36 зач., VIII, 30-34.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 30,
  weekday = 4,
  book_index = 2,
  zachalo = 39,
  comment = 'Мк., 39 зач., IX, 10-16.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 30,
  weekday = 5,
  book_index = 2,
  zachalo = 41,
  comment = 'Мк., 41 зач., IX, 33-41.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 30,
  weekday = 6,
  book_index = 3,
  zachalo = 74,
  comment = 'Лк., 74 зач., XIV, 1-11.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 31,
  weekday = 0,
  book_index = 3,
  zachalo = 93,
  comment = 'Лк., 93 зач., XVIII, 35-43.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 31,
  weekday = 1,
  book_index = 2,
  zachalo = 42,
  comment = 'Мк., 42 зач., IX, 42 - X, 1.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 31,
  weekday = 2,
  book_index = 2,
  zachalo = 43,
  comment = 'Мк., 43 зач., X, 2-12.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 31,
  weekday = 3,
  book_index = 2,
  zachalo = 44,
  comment = 'Мк., 44 зач., X, 11-16.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 31,
  weekday = 4,
  book_index = 2,
  zachalo = 45,
  comment = 'Мк., 45 зач., X, 17-27.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 31,
  weekday = 5,
  book_index = 2,
  zachalo = 46,
  comment = 'Мк., 46 зач., X, 23-32.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 31,
  weekday = 6,
  book_index = 3,
  zachalo = 81,
  comment = 'Лк., 81 зач., XVI, 10-15.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 32,
  weekday = 0,
  book_index = 3,
  zachalo = 94,
  comment = 'Лк., 94 зач., XIX, 1-10.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 32,
  weekday = 1,
  book_index = 2,
  zachalo = 48,
  comment = 'Мк., 48 зач., X, 46-52.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 32,
  weekday = 2,
  book_index = 2,
  zachalo = 50,
  comment = 'Мк., 50 зач., XI, 11-23.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 32,
  weekday = 3,
  book_index = 2,
  zachalo = 51,
  comment = 'Мк., 51 зач., XI, 23-26.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 32,
  weekday = 4,
  book_index = 2,
  zachalo = 52,
  comment = 'Мк., 52 зач., XI, 27-33.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 32,
  weekday = 5,
  book_index = 2,
  zachalo = 53,
  comment = 'Мк., 53 зач., XII, 1-12.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 32,
  weekday = 6,
  book_index = 3,
  zachalo = 84,
  comment = 'Лк., 84 зач., XVII, 3-10.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 33,
  weekday = 0,
  book_index = 3,
  zachalo = 89,
  comment = 'Лк., 89 зач., XVIII, 10-14.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 33,
  weekday = 1,
  book_index = 2,
  zachalo = 54,
  comment = 'Мк., 54 зач., XII, 13-17.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 33,
  weekday = 2,
  book_index = 2,
  zachalo = 55,
  comment = 'Мк., 55 зач., XII, 18-27.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 33,
  weekday = 3,
  book_index = 2,
  zachalo = 56,
  comment = 'Мк., 56 зач., XII, 28-37.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 33,
  weekday = 4,
  book_index = 2,
  zachalo = 57,
  comment = 'Мк., 57 зач., XII, 38-44.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 33,
  weekday = 5,
  book_index = 2,
  zachalo = 58,
  comment = 'Мк., 58 зач., XIII, 1-8.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 33,
  weekday = 6,
  book_index = 3,
  zachalo = 88,
  comment = 'Лк., 88 зач., XVIII, 2-8.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 34,
  weekday = 0,
  book_index = 3,
  zachalo = 79,
  comment = 'Лк., 79 зач., XV, 11-32.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 34,
  weekday = 1,
  book_index = 2,
  zachalo = 59,
  comment = 'Мк., 59 зач., XIII, 9-13.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 34,
  weekday = 2,
  book_index = 2,
  zachalo = 60,
  comment = 'Мк., 60 зач., XIII, 14-23.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 34,
  weekday = 3,
  book_index = 2,
  zachalo = 61,
  comment = 'Мк., 61 зач., XIII, 24-31.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 34,
  weekday = 4,
  book_index = 2,
  zachalo = 62,
  comment = 'Мк., 62 зач., XIII, 31 - XIV, 2.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 34,
  weekday = 5,
  book_index = 2,
  zachalo = 63,
  comment = 'Мк., 63 зач., XIV, 3-9.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 34,
  weekday = 6,
  book_index = 3,
  zachalo = 103,
  comment = 'Лк., 103 зач., XX, 45 - XXI, 4.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 35,
  weekday = 0,
  book_index = 1,
  zachalo = 106,
  comment = 'Мф., 106 зач., XXV, 31-46.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 35,
  weekday = 1,
  book_index = 2,
  zachalo = 49,
  comment = 'Мк., 49 зач., XI, 1-11.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 35,
  weekday = 2,
  book_index = 2,
  zachalo = 64,
  comment = 'Мк., 64 зач., XIV, 10-42.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 35,
  weekday = 3,
  book_index = 2,
  zachalo = 65,
  comment = 'Мк., 65 зач., XIV, 43 - XV, 1.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 35,
  weekday = 4,
  book_index = 2,
  zachalo = 66,
  comment = 'Мк., 66 зач., XV, 1-15.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 35,
  weekday = 5,
  book_index = 2,
  zachalo = 68,
  comment = 'Мк., 68 зач., XV, 22, 25, 33-41.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 35,
  weekday = 6,
  book_index = 3,
  zachalo = 105,
  comment = 'Лк., 105 зач., XXI, 8-9, 25-27, 33-36.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 36,
  weekday = 0,
  book_index = 1,
  zachalo = 17,
  comment = 'Мф., 17 зач., VI, 14-21.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 36,
  weekday = 1,
  book_index = 3,
  zachalo = 96,
  comment = 'Лк., 96 зач., XIX, 29-40; XXII, 7-39.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 36,
  weekday = 2,
  book_index = 3,
  zachalo = 109,
  comment = 'Лк., 109 зач., XXII, 39-42, 45 - XXIII, 1.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 36,
  weekday = 4,
  book_index = 3,
  zachalo = 110,
  comment = 'Лк., 110 зач., XXIII, 1-34, 44-56.'
}

CREATE_LITURGY_DAY_EVANGELIE_ENTRY {
  n_after_pentecost = 36,
  weekday = 6,
  book_index = 1,
  zachalo = 16,
  comment = 'Мф., 16 зач., VI, 1-13.'
}

-- извлечение из таблицы значений
function liturgy_day_evangelie:get(...)
  local argc = select("#", ...)
  if argc == 2 and math.type(select(1, ...)) == 'integer' and math.type(select(2, ...)) == 'integer' then
    local n_after_pentecost = select(1, ...)
    local weekday = select(2, ...)
    if weekday < 0 or weekday > 6 or n_after_pentecost < 0 then
      error"function 'liturgy_day_evangelie:get' error"
    end
    local t = self[ string.format("%.2d%d", n_after_pentecost, weekday) ]
    if t then return t.book_index, t.zachalo, t.comment end
    return nil
  else
    for i = 1, argc do
      local arg = select(i, ...)
      if type(arg) == 'string' then
        local t = self[ days:alias_to_key(arg) ]
        if t then return t.book_index, t.zachalo, t.comment end
      end
    end
  end
  return nil
end

--#######################################################################--
--######################   user API functions   #########################--
--#######################################################################--

-- преобразует число года юлианского календаря в порядковый номер
-- года внутри великого индиктиона
local function to_year_number_in_fullindiction(year)
  if math.type(year)~='integer' then
    error"to_year_number_in_fullindiction: invalid year value"
  end
  return (year - INDICTION_OFFSET - 1) % 532 + 1
end

-- вычисляет дату по 2-ум признакам: порядковый номер года внутри великого
-- индиктиона, и строковый ключ из таблицы 'days'. Возвращает несколько
-- значений (минимум 2) в формате: месяц, день, месяц, день, месяц, день ...
-- для некоторых комбинаций возможен результат: 0,0
local function find_date(year, property)
  if not check_y(year) then
    error"find_date: invalid year value"
  end
  if type(property)~='string' or days[property]==nil then
    error"find_date: invalid property value"
  end
  return days[property]["calc"](year)
end

-- тоже что и 'find_date' но для нескольких признаков объединенных
-- в массив-таблицу 'properties'
local function find_all_dates(year, properties)
  if type(properties)~='table' or #properties < 1 then
    error"find_all_dates: invalid properties value"
  end
  local buf = {}
  for i,property in ipairs(properties) do
    local dd = { find_date(year, property) }
    table.move(dd, 1, #dd, #buf + 1, buf)
  end
  local result = {}
  for i,v in ipairs(buf) do
    if v and v > 0 then result[#result + 1] = v end
  end
  return table.unpack(result)
end

-- проверяет дату на соответствие признаку из набора ключей
-- таблицы 'days'. На входе дата где 'year' - порядковый номер года
-- внутри великого индиктиона и строковый ключ; возвращает true/false.
local function is_date_of(year, month, day, property)
  local t = { find_date(year, property) }
  for i=1, #t, 2 do
    if t[i] == month and t[i+1] == day then
      return true
    end
  end
  return false
end

-- возвращает nil или несколько значений в виде строковых ключей из
-- таблицы 'days', соответствующих указанной дате, где 'year' это
-- порядковый номер года внутри великого индиктиона
local function find_properties(year, month, day)
  if not check_ymd(year, month, day) then
    error"find_properties: invalid 'year, month, day' values"
  end
  local t = days.ymd[ string.format("%.3d%.2d%.2d", year, month, day) ]
  if t then return table.unpack(t) end
  return nil
end

-- возвращает строку-комментарий из таблицы 'days', соответствующий
-- указанному ключу; на входе - строка или массив строк-ключей из
-- таблицы 'days'; на выходе - строка utf8.
local function description(parameter)
  local t = {}
  local result = ""
  if type(parameter)=='table' then
    t = parameter
  elseif type(parameter)=='string' then
    t[1] = parameter
  else
    error"description: invalid parameter"
  end
  for i,property in ipairs(t) do
    if days[property] ~= nil then
      result = result .. days[property]['desc'] .. '. '
    end
  end
  return result
end

-- вычисляет длительность апостолького поста в днях, на входе
-- порядковый номер года внутри великого индиктиона
local function apostol_fast_length(year)
  if not check_y(year) then
    error"apostol_fast_length: invalid year value"
  end
  local l = leap(year)
  local x1 = 0
  local x2 = 180
  if l then x2 = 181 end
  local easter_m, easter_d = easter(year)
  for i = 1, (easter_m - 1) do  x1 = x1 + m_size(i, l) end
  x1 = x1 + easter_d
  return (x2 - x1 - 57)
end

-- вычисляет номер по пятидесятнице для указанной даты, где 'year' это
-- порядковый номер года внутри великого индиктиона; результат для
-- воскресных дней: номер недели, для будней: номер седмицы.
local function n_after_pentecost(year, month, day)
  local d = Date:new(year, month, day)
  local pentecost = days:get_as_obj(year, 'PENTECOST')
  if d == pentecost then return 0 end
  if d < pentecost then
    local prev_year = (year == 1) and INDICTION_LENGTH or (year - 1)
    pentecost = days:get_as_obj(prev_year, 'PENTECOST')
    local days = d:cjdn() - pentecost:cjdn()
    if year == 1 then -- Переход через границу 532
      days = days + 194313 -- дней в полном 532-летнем цикле: 532 * 365 + 532 / 4
    end
    return math.ceil(days / 7)
  end
  local days = d:cjdn() - pentecost:cjdn()
  return math.ceil(days / 7)
end

-- вычисляет размер отступки/преступки для апостольских/евангельских
-- чтений (в седмицах) на литургии; на входе - порядковый номер года внутри
-- великого индиктиона; на выходе - кол-во седмиц, отрицательное для отступкu,
-- положительное для преступки, или ноль; возвращает 2 значения: первое для
-- зимней, второе - для осенней (отступкu/преступки)
local function readings_indent(year)
  if not check_y(year) then
    error"readings_indent: invalid year value"
  end
  local sun_after_exaltation = days:get_as_obj(year, 'SUN_AFTER_EXALTATION')
  local sun_after_baptism = days:get_as_obj(year, 'SUN_AFTER_BAPTISM')
  local publican_pharisee_sun = days:get_as_obj(year, 'PUBLICAN_PHARISEE_SUN')
  local baptism_weekday = Date:new(year, 1, 6):wd()
  local result_autumn = 17 - n_after_pentecost( sun_after_exaltation:ymd() )
  local result_winter = 0 -- алгоритм взят из "А.Кашкин - стр.126"
  if not (sun_after_baptism==publican_pharisee_sun and baptism_weekday~=0 and baptism_weekday~=1) then
    if sun_after_baptism==publican_pharisee_sun and (baptism_weekday==0 or baptism_weekday==1) then
      result_winter = result_winter - 1
    end
    if sun_after_baptism ~= publican_pharisee_sun then
      if baptism_weekday==0 or baptism_weekday==1 then result_winter = result_winter - 1 end
      local d = days:get_as_obj(year, 'SUN_AFTER_BAPTISM')
      while d ~= publican_pharisee_sun do
        result_winter = result_winter - 1
        d:i(7)
      end
    end
  end
  return result_winter, result_autumn
end

--
local function find_day_evangelie(year, month, day, ignore_indents)
  if ignore_indents == nil then
    ignore_indents = false
  else
    if ignore_indents ~= false then ignore_indents = true end
  end
  local weekdays_count_in_period = function(days, start_weekday, target_weekday)
    local offset = (target_weekday - start_weekday) % 7
    return math.floor(days / 7) + (days % 7 > offset and 1 or 0)
  end
  local date = Date:new(year, month, day)
  local date_wd = date:wd()
  local forgiveness_sun = days:get_as_obj(year, 'FORGIVENESS_SUN')
  local pentecost_sun = days:get_as_obj(year, 'PENTECOST_SUN')
  if ignore_indents then
    if date > forgiveness_sun and date < pentecost_sun then
      return liturgy_day_evangelie:get( find_properties(year, month, day) )
    end
    return liturgy_day_evangelie:get( n_after_pentecost(year, month, day), date_wd )
  end
  local publican_pharisee_sun = days:get_as_obj(year, 'PUBLICAN_PHARISEE_SUN')
  local end_of_stable_period = days:get_as_obj(year, 'SUN_AFTER_EXALTATION'):d(14)
  if date < publican_pharisee_sun then
    local indent = readings_indent(year)
    local prev_year = (year == 1) and INDICTION_LENGTH or (year - 1)
    local winter_indent_start_date = Date:new(prev_year, 12, 31) -- false value
    if indent ~= 0 then
      local baptism_wd = Date:new(year, 1, 6):wd()
      if baptism_wd == 0 or baptism_wd == 1 then
        winter_indent_start_date = Date:new(year, 1, 7)
      else
        winter_indent_start_date = days:get_as_obj(year, 'SUN_AFTER_BAPTISM'):i(1)
      end
    end
    if indent == 0 or date < winter_indent_start_date then
      local __, a_indent = readings_indent(prev_year)
      local k = - a_indent
      return liturgy_day_evangelie:get( n_after_pentecost(year, month, day) - k, date_wd )
    else -- w_indent ~= 0 and date >= winter_indent_start_date and date < publican_pharisee_sun
      local days_count = date:days_since_year_start() - winter_indent_start_date:days_since_year_start()
      local addition_week_n = weekdays_count_in_period(days_count, winter_indent_start_date:wd(), 0) + 1
      if date_wd == 0 then
        local numbers = { 30, 31, 17, 32 }
        if indent == -4 then
          numbers = { 30, 31, 32 }
        elseif indent == -3 then
          numbers = { 31, 32 }
        elseif indent == -2 then
          numbers = { 32 }
        end
        return liturgy_day_evangelie:get( numbers[addition_week_n], date_wd )
      else
        local numbers = { 30, 31, 17, 32, 33 } -- номера добавочных седмиц
        if indent == -4 then                   -- соответствуют оф. календарю МПРПЦ
          numbers = { 30, 31, 32, 33 }
        elseif indent == -3 then
          numbers = { 31, 32, 33 }
        elseif indent == -2 then
          numbers = { 32, 33 }
        elseif indent == -1 then
          numbers = { 33 }
        end
        return liturgy_day_evangelie:get( numbers[addition_week_n], date_wd )
      end
    end
  elseif date >= publican_pharisee_sun and date <= end_of_stable_period then
    local prodigal_son_sun = days:get_as_obj(year, 'PRODIGAL_SON_SUN')
    local dread_judgement_sun = days:get_as_obj(year, 'DREAD_JUDGEMENT_SUN')
    if date == publican_pharisee_sun then
      return liturgy_day_evangelie:get( 33, date_wd )
    elseif date > publican_pharisee_sun and date <= prodigal_son_sun then
      return liturgy_day_evangelie:get( 34, date_wd )
    elseif date > prodigal_son_sun and date <= dread_judgement_sun then
      return liturgy_day_evangelie:get( 35, date_wd )
    elseif date > dread_judgement_sun and date <= forgiveness_sun then
      return liturgy_day_evangelie:get( 36, date_wd )
    elseif date > forgiveness_sun and date < pentecost_sun then
      return liturgy_day_evangelie:get( find_properties(year, month, day) )
    else -- 'date >= pentecost_sun and date <= end_of_stable_period'
      return liturgy_day_evangelie:get( n_after_pentecost(year, month, day), date_wd )
    end
  else -- 'date > end_of_stable_period'
    local sun_after_exaltation = days:get_as_obj(year, 'SUN_AFTER_EXALTATION')
    local __, indent = readings_indent(year)
    if indent == 0 or (indent > 0 and date <= sun_after_exaltation) then
      return liturgy_day_evangelie:get( n_after_pentecost(year, month, day), date_wd )
    end
    if indent < 0 and date <= sun_after_exaltation then
      local numbers = { 10, 11 } -- номера добавочных седмиц соответствуют оф. кал. МПРПЦ
      local sun_after_exaltation_d7 = days:get_as_obj(year, 'SUN_AFTER_EXALTATION'):d(7)
      if date <= sun_after_exaltation_d7 then
        if indent == -2 then
          return liturgy_day_evangelie:get( numbers[1], date_wd )
        else
          return liturgy_day_evangelie:get( n_after_pentecost(year, month, day), date_wd )
        end
      end
      if date > sun_after_exaltation_d7 and date <= sun_after_exaltation then
        return liturgy_day_evangelie:get( numbers[2], date_wd )
      end
    end
    local k = - indent
    return liturgy_day_evangelie:get( n_after_pentecost(year, month, day) - k, date_wd )
  end
  return nil
end

--
local function find_day_apostol(year, month, day, ignore_indents)
  -- TODO
  return nil
end

-- таблица экспорта из модуля
return {
-- Constants
  INDICTION_LENGTH                       = INDICTION_LENGTH,
-- Functions
  is_leap_year                           = leap,
  month_length                           = m_size,
  easter_date                            = easter,
  find_date                              = find_date,
  is_date_of                             = is_date_of,
  find_all_dates                         = find_all_dates,
  find_properties                        = find_properties,
  description                            = description,
  apostol_fast_length                    = apostol_fast_length,
  n_after_pentecost                      = n_after_pentecost,
  readings_indent                        = readings_indent,
  find_day_evangelie                     = find_day_evangelie,
  find_day_apostol                       = find_day_apostol,
  to_year_number_in_fullindiction        = to_year_number_in_fullindiction,
-- Tables
  days                                   = days,
}
