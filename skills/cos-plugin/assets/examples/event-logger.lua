-- event-logger
-- Logs every agent event to events.jsonl in the plugin directory.
-- Useful for debugging, auditing, and understanding the event stream.
--
-- PLUGIN.md snippet:
--   name: event-logger
--   # no 'events' filter = receive all 22 kinds

local function json_escape(s)
    if s == nil then return "" end
    s = string.gsub(s, '\\', '\\\\')
    s = string.gsub(s, '"',  '\\"')
    s = string.gsub(s, '\n', '\\n')
    s = string.gsub(s, '\r', '\\r')
    s = string.gsub(s, '\t', '\\t')
    return s
end

local function build_line(event)
    local parts = {
        '"time":"'   .. json_escape(event.timestamp) .. '"',
        '"kind":"'   .. json_escape(event.kind)      .. '"',
        '"origin":"' .. json_escape(event.origin)    .. '"',
    }
    if event.data then
        if event.data.type    then parts[#parts+1] = '"type":"'    .. json_escape(event.data.type)    .. '"' end
        if event.data.text    then parts[#parts+1] = '"text":"'    .. json_escape(event.data.text)    .. '"' end
        if event.data.tool_name then parts[#parts+1] = '"tool":"'  .. json_escape(event.data.tool_name) .. '"' end
        if event.data.id      then parts[#parts+1] = '"id":"'      .. json_escape(event.data.id)      .. '"' end
        if event.data.title   then parts[#parts+1] = '"title":"'   .. json_escape(event.data.title)   .. '"' end
        if event.data.agent_id then parts[#parts+1] = '"agent_id":"' .. json_escape(event.data.agent_id) .. '"' end
    end
    return "{" .. table.concat(parts, ",") .. "}"
end

cos.on("*", function(event)
    local line = build_line(event)

    -- Append line to events.jsonl (read-modify-write; sandboxed to plugin dir)
    local existing = ""
    local content, err = cos.fs.read("events.jsonl")
    if not err then existing = content end
    cos.fs.write("events.jsonl", existing .. line .. "\n")

    -- Mirror stream text to stderr for real-time visibility
    if event.kind == "stream" and event.data and event.data.type == "text_delta" then
        local text = event.data.text or ""
        if text ~= "" then cos.log(text) end
    end
end)

cos.log("event-logger loaded — writing to events.jsonl")
