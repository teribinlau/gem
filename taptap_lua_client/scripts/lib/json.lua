-- Lightweight Pure-Lua 5.4 JSON Decoder + Encoder (Zero C dependencies, TapTap制造 UrhoX & TDS safe)
local json = {}

local function skip_ws(str, i)
    local _, next_i = str:find("^[ \t\r\n]*", i)
    return (next_i or (i - 1)) + 1
end

local parse_value

local function parse_string(str, i)
    i = i + 1
    local out = {}
    local len = #str
    while i <= len do
        local c = str:sub(i, i)
        if c == '"' then
            return table.concat(out), i + 1
        elseif c == '\\' then
            local nxt = str:sub(i + 1, i + 1)
            if nxt == '"' or nxt == '\\' or nxt == '/' then
                out[#out + 1] = nxt; i = i + 2
            elseif nxt == 'b' then out[#out + 1] = '\b'; i = i + 2
            elseif nxt == 'f' then out[#out + 1] = '\f'; i = i + 2
            elseif nxt == 'n' then out[#out + 1] = '\n'; i = i + 2
            elseif nxt == 'r' then out[#out + 1] = '\r'; i = i + 2
            elseif nxt == 't' then out[#out + 1] = '\t'; i = i + 2
            elseif nxt == 'u' then
                local hex = str:sub(i + 2, i + 5)
                out[#out + 1] = utf8.char(tonumber(hex, 16) or 0)
                i = i + 6
            else
                error("Invalid escape sequence at index " .. i)
            end
        else
            local next_special = str:find('["\\]', i)
            if not next_special then error("Unterminated JSON string") end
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

local function escape_str(s)
    return '"' .. s
        :gsub('\\', '\\\\')
        :gsub('"', '\\"')
        :gsub('\b', '\\b')
        :gsub('\f', '\\f')
        :gsub('\n', '\\n')
        :gsub('\r', '\\r')
        :gsub('\t', '\\t') .. '"'
end

local function is_array(t)
    local count = 0
    local max_i = 0
    for k, _ in pairs(t) do
        if type(k) ~= "number" or k < 1 or math.floor(k) ~= k then
            return false
        end
        count = count + 1
        if k > max_i then max_i = k end
    end
    return count > 0 and count == max_i
end

local function encode_value(v)
    local tv = type(v)
    if v == nil then
        return "null"
    elseif tv == "boolean" then
        return v and "true" or "false"
    elseif tv == "number" then
        if v ~= v or v == math.huge or v == -math.huge then return "0" end
        if math.type(v) == "integer" then return tostring(v) end
        return string.format("%.14g", v)
    elseif tv == "string" then
        return escape_str(v)
    elseif tv == "table" then
        if is_array(v) then
            local parts = {}
            for i = 1, #v do
                parts[i] = encode_value(v[i])
            end
            return "[" .. table.concat(parts, ",") .. "]"
        else
            local keys = {}
            for k in pairs(v) do keys[#keys + 1] = tostring(k) end
            table.sort(keys)
            local parts = {}
            for _, k in ipairs(keys) do
                parts[#parts + 1] = escape_str(k) .. ":" .. encode_value(v[k])
            end
            return "{" .. table.concat(parts, ",") .. "}"
        end
    end
    error("Unsupported JSON encode type: " .. tv)
end

function json.encode(val)
    return encode_value(val)
end

return json
