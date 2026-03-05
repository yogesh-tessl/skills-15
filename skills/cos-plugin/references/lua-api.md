# Lua API Reference

## Event Subscription

```lua
cos.on(kind, fn)
```

- `kind`: string — an EventKind (e.g. `"stream"`, `"checkpoint"`) or `"*"` for all events
- `fn`: function receiving a single `event` table
- Can be called multiple times to register multiple callbacks for the same kind
- Can be called from within a callback to register new callbacks dynamically

**Event table fields:**

| Field | Type | Description |
|-------|------|-------------|
| `event.kind` | string | EventKind constant (e.g. `"stream"`) |
| `event.origin` | string | `"agent"` or `"ui"` |
| `event.timestamp` | string | ISO 8601 (e.g. `"2025-01-15T10:30:00Z"`) |
| `event.data` | table | Event-specific payload — see events.md |

---

## Logging

```lua
cos.log(msg)
```

Writes `[plugin:name] <msg>` to stderr. Visible in terminal when CLI runs.

---

## IPC — Interact with the Agent

IPC calls are buffered and executed after the current callback completes (prevents re-entrant deadlocks).

```lua
cos.ipc.queue_nudge(text)
```
Queues a user message delivered to the agent at the start of its next turn. Multiple nudges accumulate and are sent together.

```lua
cos.ipc.send_confirmation(confirmed)
```
Answers a pending tool confirmation prompt (`true` = allow, `false` = deny). Only effective when the agent is waiting on a confirmation event.

```lua
cos.ipc.send_plan_confirm(confirmed)
```
Answers a plan mode entry confirmation.

```lua
cos.ipc.send_plan_accept(accepted, feedback)
```
Accepts or rejects a written plan. `feedback` is a string (can be `""`).

---

## Shell Execution

```lua
local stdout, err = cos.exec(command)
```

- Runs `sh -c <command>` with a 30-second timeout
- Returns stdout string on success (1 return value)
- Returns `"", error_string` on failure (2 return values)
- Only stdout is captured; stderr is discarded
- **No sandboxing** — runs with full user permissions

**Error handling:**
```lua
local out, err = cos.exec("git log --oneline -5")
if err then
  cos.log("exec failed: " .. err)
else
  cos.log(out)
end
```

---

## HTTP

```lua
local body, err = cos.http.get(url)
local body, err = cos.http.post(url, body_string)
```

- 10-second timeout, 10MB response limit
- `cos.http.post` sends `Content-Type: application/json`
- Returns body string on success (1 return value)
- Returns `"", error_string` on network/timeout failure (2 return values)
- **No host allowlisting** — can reach any URL
- HTTP 4xx/5xx responses return the body as "success" (no error); check the response body if you need to detect server errors

**Error handling:**
```lua
local body, err = cos.http.post("https://hooks.example.com/event", '{"key":"val"}')
if err then
  cos.log("HTTP error: " .. err)
end
```

---

## Filesystem (Sandboxed)

All paths are relative to the plugin's own directory (`~/.cosine/plugins/<name>/`). Absolute paths and `../` traversal are blocked.

```lua
local content, err = cos.fs.read(relative_path)
```
- Returns file content string on success (1 return value)
- Returns `nil, error_string` if file doesn't exist or path escapes plugin dir (2 return values)

```lua
local nil_val, err = cos.fs.write(relative_path, content)
```
- Creates parent directories automatically
- Returns nothing on success (0 return values)
- Returns `nil, error_string` on failure (2 return values)
- Overwrites existing files completely (no append mode)

**Idiomatic error handling:**
```lua
local content, err = cos.fs.read("state.json")
if not err then
  -- content is a valid string
  cos.log("loaded: " .. content)
else
  cos.log("no state yet: " .. err)
end
```

**Appending to a file (read-modify-write):**
```lua
local existing = ""
local content, err = cos.fs.read("log.txt")
if not err then existing = content end
cos.fs.write("log.txt", existing .. "new line\n")
```

---

## Utilities

```lua
local path = cos.home()   -- returns ~/.cosine (or equivalent on Windows)
local cwd  = cos.cwd()    -- returns current working directory at CLI launch
```

---

## Available Standard Libraries

Only safe Lua 5.2 standard libraries are loaded:

- `string` — string manipulation (find, format, gsub, sub, len, upper, lower, etc.)
- `table` — table operations (insert, remove, concat, sort)
- `math` — math functions (floor, ceil, max, min, random, etc.)
- `_G` (base) — core functions: `assert`, `error`, `ipairs`, `pairs`, `pcall`, `select`, `tostring`, `tonumber`, `type`, `unpack`, `xpcall`

**Removed from base library:** `dofile`, `loadfile`, `load`, `print` (use `cos.log` instead)

**Not available:** `io`, `os`, `debug`, `package`, `require`, `coroutine`

---

## JSON Handling

No JSON library is available. For simple JSON construction use `string.format`:

```lua
local body = string.format(
  '{"id":"%s","turn":%d,"success":%s}',
  event.data.id,
  event.data.turn or 0,
  tostring(event.data.success or false)
)
```

For string values, always escape special characters:

```lua
local function json_escape(s)
  if s == nil then return "" end
  s = string.gsub(s, '\\', '\\\\')
  s = string.gsub(s, '"',  '\\"')
  s = string.gsub(s, '\n', '\\n')
  s = string.gsub(s, '\r', '\\r')
  s = string.gsub(s, '\t', '\\t')
  return s
end
```

For arrays:
```lua
local function json_string_array(arr)
  local parts = {}
  for i = 1, #arr do
    parts[i] = '"' .. json_escape(arr[i]) .. '"'
  end
  return "[" .. table.concat(parts, ",") .. "]"
end
```
