-- Lightweight Pure-Lua 5.4 JSON Decoder (Zero C dependencies, TapTap制造 UrhoX safe)
local json = {}

local function skip_ws(str, i)
    local _, next_i = str:find("^[ \t\r\n]*", i)
    return (next_i or (i - 1)) + 1
end

local parse_value

local function parse_string(str, i)
    i = i + 1 -- skip opening quote
    local out = {}
    local len = #str
    while i <= len do
        local c = str:sub(i, i)
        if c == '"' then
            return table.concat(out), i + 1
        elseif c == '\\' then
            local nxt = str:sub(i + 1, i + 1)
            if nxt == '"' or nxt == '\\' or nxt == '/' then
                out[#out + 1] = nxt
                i = i + 2
            elseif nxt == 'b' then out[#out + 1] = '\b'; i = i + 2
            elseif nxt == 'f' then out[#out + 1] = '\f'; i = i + 2
            elseif nxt == 'n' then out[#out + 1] = '\n'; i = i + 2
            elseif nxt == 'r' then out[#out + 1] = '\r'; i = i + 2
            elseif nxt == 't' then out[#out + 1] = '\t'; i = i + 2
            elseif nxt == 'u' then
                local hex = str:sub(i + 2, i + 5)
                local cp = tonumber(hex, 16) or 0
                out[#out + 1] = utf8.char(cp)
                i = i + 6
            else
                error("Invalid escape sequence at index " .. i)
            end
        else
            local next_special = str:find('["\\]', i)
            if not next_special then
                error("Unterminated JSON string")
            end
            out[#out + 1] = str:sub(i, next_special - 1)
            i = next_special
        end
    end
    error("Unterminated JSON string")
end

local function parse_number(str, i)
    local s, e = str:find("^-?%d+%.?%d*[eE]?[+-]?%d*", i)
    if not s then error("Invalid JSON number at " .. i) end
    local num = tonumber(str:sub(s, e))
    if not num then error("Malformed JSON number at " .. i) end
    return num, e + 1
end

local function parse_array(str, i)
    i = skip_ws(str, i + 1)
    local arr = {}
    if str:sub(i, i) == ']' then return arr, i + 1 end
    while true do
        local val
        val, i = parse_value(str, i)
        arr[#arr + 1] = val
        i = skip_ws(str, i)
        local c = str:sub(i, i)
        if c == ']' then return arr, i + 1 end
        if c ~= ',' then error("Expected ',' or ']' in JSON array at " .. i) end
        i = skip_ws(str, i + 1)
    end
end

local function parse_object(str, i)
    i = skip_ws(str, i + 1)
    local obj = {}
    if str:sub(i, i) == '}' then return obj, i + 1 end
    while true do
        if str:sub(i, i) ~= '"' then error("Expected string key in JSON object at " .. i) end
        local key
        key, i = parse_string(str, i)
        i = skip_ws(str, i)
        if str:sub(i, i) ~= ':' then error("Expected ':' after object key at " .. i) end
        i = skip_ws(str, i + 1)
        local val
        val, i = parse_value(str, i)
        obj[key] = val
        i = skip_ws(str, i)
        local c = str:sub(i, i)
        if c == '}' then return obj, i + 1 end
        if c ~= ',' then error("Expected ',' or '}' in JSON object at " .. i) end
        i = skip_ws(str, i + 1)
    end
end

parse_value = function(str, i)
    i = skip_ws(str, i)
    local c = str:sub(i, i)
    if c == '{' then return parse_object(str, i)
    elseif c == '[' then return parse_array(str, i)
    elseif c == '"' then return parse_string(str, i)
    elseif c == '-' or (c >= '0' and c <= '9') then return parse_number(str, i)
    elseif str:sub(i, i + 3) == 'true' then return true, i + 4
    elseif str:sub(i, i + 4) == 'false' then return false, i + 5
    elseif str:sub(i, i + 3) == 'null' then return nil, i + 4
    else error("Unexpected JSON token '" .. c .. "' at index " .. i) end
end

function json.decode(str)
    local val, _ = parse_value(str, 1)
    return val
end

return json
