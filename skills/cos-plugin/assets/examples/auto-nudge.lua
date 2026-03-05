-- auto-nudge
-- Automatically nudges the agent to run tests after it edits 3+ files in one turn.
-- Demonstrates: state accumulation across events, cos.ipc.queue_nudge
--
-- PLUGIN.md snippet:
--   name: auto-nudge
--   events:
--     - stream

local EDIT_THRESHOLD = 3  -- nudge after this many file edits in a single turn
local EDIT_TOOLS = {
    edit = true,
    code_edit = true,
    apply_patch = true,
    notebook_edit = true,
}

local turn_edits = 0
local turn_edited_files = {}

cos.on("stream", function(event)
    if event.data.type == "tool_result" then
        local tool = event.data.tool_name or ""
        if EDIT_TOOLS[tool] then
            turn_edits = turn_edits + 1
            -- track unique files if available
            local result = event.data.tool_result or ""
            turn_edited_files[#turn_edited_files + 1] = tool
        end
    end

    if event.data.type == "turn_complete" then
        if turn_edits >= EDIT_THRESHOLD then
            local msg = string.format(
                "You've edited files %d times this turn. Please run the relevant test suite to verify your changes haven't introduced regressions.",
                turn_edits
            )
            cos.ipc.queue_nudge(msg)
            cos.log(string.format("nudged agent after %d file edits", turn_edits))
        end
        -- reset per-turn counters
        turn_edits = 0
        turn_edited_files = {}
    end
end)

cos.log(string.format("auto-nudge loaded (threshold: %d edits)", EDIT_THRESHOLD))
