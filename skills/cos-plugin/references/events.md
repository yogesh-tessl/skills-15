# Event Reference

All callbacks receive: `event.kind`, `event.origin`, `event.timestamp`, `event.data`.

## All 22 Event Kinds

| Event Kind | Origin | Description | Key `event.data` Fields |
|-----------|--------|-------------|------------------------|
| `stream` | agent | All agent streaming events | `type` (see Stream Types below), plus type-specific fields |
| `confirmation` | ui | Tool confirmation answer | `confirmed` (bool) |
| `external_access` | ui | External resource access confirmation | `confirmed`, `allow_for_session`, `paths` |
| `plan_confirm` | ui | Plan mode entry confirmation | `confirmed` (bool) |
| `plan_accept` | ui | Plan acceptance/rejection | `accepted` (bool), `feedback` (string) |
| `questionnaire` | ui | Questionnaire responses | `results` (array of `{question_text, answer}`) |
| `todo_list_created` | agent | Todo list created | `items` (array of `{id, content, active_form, state, order}`) |
| `todo_item_updated` | agent | Todo item changed | `id`, `content`, `active_form`, `state`, `order` |
| `todo_item_added` | agent | New todo item added | `id`, `content`, `active_form`, `state`, `order` |
| `todo_item_deleted` | agent | Todo item removed | `id` |
| `todo_in_progress_changed` | agent | Active item changed | `active_form`, `current_index`, `total_count` |
| `subagent_started` | agent | Subagent spawned | `agent_id`, `task`, `status`, `subagent_type` |
| `subagent_progress` | agent | Subagent progress update | `agent_id`, `task`, `status`, `current_tool` |
| `subagent_completed` | agent | Subagent finished | `agent_id`, `task`, `success`, `output`, `tokens_used` |
| `subagent_query` | agent | Query sent to a subagent | `agent_id`, `message` |
| `subagent_response` | agent | Response from a subagent | `agent_id`, `response` |
| `checkpoint` | agent | Git checkpoint created | `id`, `files` (array of strings), `turn` (int) |
| `qa_started` | agent | QA verification dispatched | `agent_id`, `source_agent_id`, `summary` |
| `qa_completed` | agent | QA verification finished | `agent_id`, `success` (bool), `output`, `error` |
| `feedback` | ui | User thumbs up/down | `sentiment` (`"positive"`/`"negative"`), `session_id` |
| `session_title_updated` | agent | Session title changed | `title` |
| `permission_retry` | ui | Permission error retry answer | `confirmed` (bool) |

---

## Stream Event Sub-types

The `stream` event wraps many sub-types. Check `event.data.type`:

| `event.data.type` | Description | Key Additional Fields |
|-------------------|-------------|----------------------|
| `text_delta` | New text from the agent | `text` |
| `reasoning_start` | Model begins thinking | — |
| `reasoning_delta` | Thinking content chunk | `text` |
| `reasoning_complete` | Thinking block done | — |
| `tool_call_start` | Tool call begins | `tool_name`, `tool_call_id` |
| `tool_call_delta` | Tool arguments streaming | `tool_name`, `tool_args` (partial) |
| `tool_call_complete` | Tool call ready to execute | `tool_name`, `tool_call_id`, `tool_args` |
| `tool_execution_start` | Tool about to execute | `tool_name`, `tool_call_id` |
| `tool_result` | Tool finished | `tool_name`, `tool_call_id`, `tool_result` |
| `tool_confirmation_needed` | Confirmation required before tool runs | `tool_name`, `tool_call_id`, `tool_args` |
| `turn_complete` | Agent turn done | — |
| `complete` | Entire run complete | — |
| `error` | Error occurred | `error` |
| `message_start` | Assistant message starts | — |
| `nudge_inserted` | Queued nudges inserted | — |
| `system_message` | Status message | `text` |
| `compaction_started` | Context compaction begins | — |
| `compaction_progress` | Compaction phase update | `text` |
| `compaction_complete` | Compaction done | — |
| `context_window_updated` | Window rebuilt | — |
| `terminal_label` | Terminal session starts | `text` |
| `terminal_append` | Terminal output available | `text` |
| `terminal_summary` | Terminal session done | `text` |
| `plan_mode_enter_requested` | Agent wants to enter plan mode | — |
| `plan_mode_entered` | Agent entered plan mode | — |
| `plan_mode_exit_requested` | Agent wants to exit plan mode | — |
| `plan_mode_exited` | Agent exited plan mode | — |
| `plan_updated` | Plan content changed | — |
| `todo_list_created` | Todo list created | `items` |
| `todo_item_updated` | Todo item changed | `item` |
| `todo_in_progress_changed` | Active todo changed | `active_form`, `current_index`, `total_count` |
| `subagent_started` | Subagent spawned | `agent_id`, `task`, `status` |
| `subagent_progress` | Subagent progress | `agent_id`, `status`, `current_tool` |
| `subagent_completed` | Subagent done | `agent_id`, `success`, `output` |
| `checkpoint_created` | Checkpoint committed | `id`, `files`, `turn` |
| `session_title_updated` | Title changed | `title` |
| `api_request_started` | LLM API call starting | — |
| `rate_limit_retrying` | Rate limited, retrying | — |
| `rate_limit_resolved` | Rate limit resolved | — |
| `memory_recall` | Memory retrieval | — |

---

## PLUGIN.md Event Filter Examples

```yaml
# Receive only checkpoint and subagent events
events:
  - checkpoint
  - subagent_completed
  - subagent_started

# Receive all stream events (text, tools, errors)
events:
  - stream

# Receive todo tracking events
events:
  - todo_list_created
  - todo_item_updated
  - todo_item_added
  - todo_in_progress_changed

# Omit 'events' entirely to receive all 22 kinds (wildcard)
```

---

## Common Patterns by Use Case

**Watching agent text output:**
```lua
cos.on("stream", function(event)
  if event.data.type == "text_delta" then
    -- event.data.text contains the text chunk
  end
end)
```

**Watching tool execution:**
```lua
cos.on("stream", function(event)
  if event.data.type == "tool_result" then
    local tool = event.data.tool_name or ""
    local result = event.data.tool_result or ""
  end
end)
```

**Counting edits per turn:**
```lua
local edits = 0
cos.on("stream", function(event)
  if event.data.type == "tool_result" then
    local t = event.data.tool_name or ""
    if t == "edit" or t == "code_edit" or t == "apply_patch" then
      edits = edits + 1
    end
  end
  if event.data.type == "turn_complete" then
    if edits > 0 then cos.log(edits .. " files edited this turn") end
    edits = 0
  end
end)
```

**Acting on checkpoint:**
```lua
cos.on("checkpoint", function(event)
  -- event.data.id = "cp-abc123"
  -- event.data.files = {"main.go", "main_test.go"}
  -- event.data.turn = 3
  local n = #event.data.files
  cos.log("Checkpoint " .. event.data.id .. " has " .. n .. " files")
end)
```

**Tracking subagent completion:**
```lua
cos.on("subagent_completed", function(event)
  local status = event.data.success and "OK" or "FAILED"
  cos.log("[subagent:" .. (event.data.agent_id or "?") .. "] " .. status)
end)
```
