-- webhook-notifier
-- Sends an HTTP webhook on checkpoint creation and subagent completion.
--
-- PLUGIN.md snippet:
--   name: webhook-notifier
--   events:
--     - checkpoint
--     - subagent_completed

local WEBHOOK_URL = "https://hooks.example.com/cosine"  -- replace with your URL

local function json_escape(s)
    if s == nil then return "" end
    s = string.gsub(s, '\\', '\\\\')
    s = string.gsub(s, '"',  '\\"')
    s = string.gsub(s, '\n', '\\n')
    return s
end

local function json_string_array(arr)
    if not arr then return "[]" end
    local parts = {}
    for i = 1, #arr do
        parts[i] = '"' .. json_escape(arr[i]) .. '"'
    end
    return "[" .. table.concat(parts, ",") .. "]"
end

cos.on("checkpoint", function(event)
    local body = string.format(
        '{"event":"checkpoint","id":"%s","files":%s,"turn":%d}',
        json_escape(event.data.id or ""),
        json_string_array(event.data.files),
        event.data.turn or 0
    )
    local _, err = cos.http.post(WEBHOOK_URL, body)
    if err then
        cos.log("webhook error (checkpoint): " .. err)
    else
        cos.log("webhook sent for checkpoint " .. (event.data.id or ""))
    end
end)

cos.on("subagent_completed", function(event)
    local status = (event.data.success) and "success" or "failed"
    local body = string.format(
        '{"event":"subagent_completed","agent_id":"%s","status":"%s","task":"%s"}',
        json_escape(event.data.agent_id or ""),
        status,
        json_escape(event.data.task or "")
    )
    local _, err = cos.http.post(WEBHOOK_URL, body)
    if err then
        cos.log("webhook error (subagent): " .. err)
    end
end)

cos.log("webhook-notifier loaded → " .. WEBHOOK_URL)
