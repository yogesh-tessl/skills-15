-- my-plugin
-- Replace this with your plugin description.
--
-- API quick reference:
--   cos.on(kind, fn)                     subscribe to events ("*" for all)
--   cos.log(msg)                          log to stderr
--   cos.exec(cmd)                         run shell command → stdout, err
--   cos.http.get(url)                     HTTP GET → body, err
--   cos.http.post(url, body)              HTTP POST (JSON) → body, err
--   cos.fs.read(path)                     read file (sandboxed) → content, err
--   cos.fs.write(path, content)           write file (sandboxed) → nil, err
--   cos.ipc.queue_nudge(text)             send nudge to agent
--   cos.ipc.send_confirmation(bool)       answer tool confirmation
--   cos.home()                            ~/.cosine
--   cos.cwd()                             current working directory
--
-- Full event kind list: https://cosine.sh/docs/cli/plugins

-- ─── State ────────────────────────────────────────────────────────────────────
-- Put module-level state here (persists for the CLI session, not across restarts)

-- ─── Helpers ──────────────────────────────────────────────────────────────────

local function json_escape(s)
    if s == nil then return "" end
    s = string.gsub(s, '\\', '\\\\')
    s = string.gsub(s, '"',  '\\"')
    s = string.gsub(s, '\n', '\\n')
    s = string.gsub(s, '\r', '\\r')
    s = string.gsub(s, '\t', '\\t')
    return s
end

-- ─── Event Callbacks ──────────────────────────────────────────────────────────

-- Remove or add cos.on() calls to match the 'events' list in PLUGIN.md

cos.on("stream", function(event)
    -- event.data.type tells you what kind of stream event this is
    if event.data.type == "text_delta" then
        -- event.data.text = the text chunk
    elseif event.data.type == "tool_result" then
        -- event.data.tool_name = which tool ran
        -- event.data.tool_result = the result string
    elseif event.data.type == "turn_complete" then
        -- agent turn finished
    elseif event.data.type == "complete" then
        -- entire run finished
    end
end)

cos.on("checkpoint", function(event)
    -- event.data.id    = checkpoint ID string
    -- event.data.files = array of file paths that were checkpointed
    -- event.data.turn  = turn number (integer)
    cos.log("checkpoint " .. event.data.id .. " created")
end)

-- ─── Init ─────────────────────────────────────────────────────────────────────

cos.log("my-plugin loaded")
