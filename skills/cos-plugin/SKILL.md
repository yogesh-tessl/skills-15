---
name: cos-plugin
description: Create, structure, and publish Lua plugins for the Cosine CLI2. Use when a user wants to build a plugin that hooks into the Cosine agent's event bus — to react to stream events, checkpoints, subagent completions, or any other agent activity — and optionally submit actions back (nudges, confirmations). Covers the plugin manifest format (PLUGIN.md), the Lua API (cos.on, cos.ipc, cos.http, cos.fs, cos.exec), all 22 event kinds, and how to publish the plugin as a git repo so others can install it with `cos plugin install <url>`.
---

# Cosine CLI Plugin Skill

Plugins are Lua scripts that run inside the Cosine CLI, subscribing to the agent's event bus. They can observe everything the agent does and push actions back.

## How Plugins Work

- Loaded from `~/.cosine/plugins/<name>/` at CLI startup
- Installed via `cos plugin install https://github.com/user/repo.git`
- Each plugin runs in an isolated Lua 5.2 VM (Shopify/go-lua — pure Go, no CGo)
- Sandboxed: `cos.fs` is restricted to plugin dir; `dofile`/`loadfile`/`os`/`io` are removed
- Events arrive synchronously from the agent's EventBus

## Plugin Structure

Every plugin repository needs exactly two files at the root:

```
my-plugin/
├── PLUGIN.md     ← manifest (YAML frontmatter)
└── plugin.lua    ← entry point
```

### PLUGIN.md

```markdown
---
name: my-plugin
description: What this plugin does
version: 0.1.0
events:
  - stream
  - checkpoint
---
```

- `name`: required, regex `^[a-zA-Z0-9_-]+$`, becomes the install directory name
- `events`: optional — omit to receive ALL 22 event kinds (wildcard)
- See [references/manifest.md](references/manifest.md) for full field reference

### plugin.lua

```lua
cos.on("checkpoint", function(event)
  cos.log("Checkpoint " .. event.data.id .. " created, files: " .. #event.data.files)
end)

cos.on("stream", function(event)
  if event.data.type == "text_delta" then
    cos.log(event.data.text)
  end
end)

-- Wildcard: receive every event kind
cos.on("*", function(event)
  cos.log("[" .. event.kind .. "]")
end)
```

Every callback receives: `event.kind`, `event.origin` (`"agent"`/`"ui"`), `event.timestamp` (ISO 8601), `event.data` (table with event-specific fields).

## Core Lua API

```lua
-- Event subscription
cos.on(kind, fn)              -- kind = event kind string or "*"

-- Logging
cos.log(msg)                  -- writes to stderr with [plugin:name] prefix

-- IPC — submit back to the agent
cos.ipc.queue_nudge(text)             -- queue a user message for next agent turn
cos.ipc.send_confirmation(bool)       -- answer a tool confirmation prompt
cos.ipc.send_plan_confirm(bool)       -- answer a plan mode entry prompt
cos.ipc.send_plan_accept(bool, str)   -- accept/reject a plan with feedback

-- Shell (unrestricted — 30s timeout, only stdout returned)
local out, err = cos.exec("git status")

-- HTTP (unrestricted — 10s timeout, 10MB limit)
local body, err = cos.http.get(url)
local body, err = cos.http.post(url, json_string)

-- Filesystem (sandboxed to plugin directory)
local content, err = cos.fs.read("state.json")   -- nil, err on failure
local nil_val, err = cos.fs.write("state.json", data)  -- nil, err on failure

-- Utilities
local path = cos.home()   -- ~/.cosine
local cwd  = cos.cwd()    -- working directory
```

Full API with return types: [references/lua-api.md](references/lua-api.md)
All 22 event kinds and their data fields: [references/events.md](references/events.md)

## Implementation Workflow

1. **Create** `PLUGIN.md` and `plugin.lua` (copy from `assets/skeleton/`)
2. **Implement** callbacks using `cos.on()`
3. **Test locally**: copy plugin dir to `~/.cosine/plugins/<name>/` and run `cos`
4. **Publish**: push to a public git repo
5. **Install**: `cos plugin install https://github.com/user/repo.git`

## Key Patterns

### Accumulate state across events

```lua
local turn_edits = 0

cos.on("stream", function(event)
  if event.data.type == "tool_result" then
    local tool = event.data.tool_name or ""
    if tool == "edit" or tool == "code_edit" or tool == "apply_patch" then
      turn_edits = turn_edits + 1
    end
  end
  if event.data.type == "turn_complete" then
    cos.log("Turn completed with " .. turn_edits .. " file edits")
    turn_edits = 0
  end
end)
```

### Persist state between sessions

```lua
local function load_state()
  local data, err = cos.fs.read("state.json")
  if not err and data and data ~= "" then
    -- parse manually (no json lib) or use simple key=value format
    return data
  end
  return nil
end

local function save_state(content)
  cos.fs.write("state.json", content)
end
```

### Send a webhook

```lua
cos.on("checkpoint", function(event)
  local body = string.format('{"id":"%s","files":%d}', event.data.id, #event.data.files)
  local resp, err = cos.http.post("https://hooks.example.com/cosine", body)
  if err then cos.log("webhook error: " .. err) end
end)
```

## Security Notes

- `cos.exec()` is **unrestricted shell access** — runs as the current user
- `cos.http.*` makes **unrestricted outbound requests**
- `cos.fs.*` is sandboxed to the plugin's own directory only
- Users must trust plugins they install — same model as npm/pip packages

## Reference Files

- [references/lua-api.md](references/lua-api.md) — Complete API with all return types and error handling
- [references/events.md](references/events.md) — All 22 event kinds, stream sub-types, and data field schemas
- [references/manifest.md](references/manifest.md) — PLUGIN.md format, install/manage commands

## Assets

- `assets/skeleton/` — Copy-paste starter template (PLUGIN.md + plugin.lua)
- `assets/examples/event-logger.lua` — Log all events to JSONL
- `assets/examples/webhook-notifier.lua` — Send webhooks on checkpoints
- `assets/examples/auto-nudge.lua` — Nudge agent to run tests after edits
