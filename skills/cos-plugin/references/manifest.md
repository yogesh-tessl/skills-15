# Plugin Manifest & Management Reference

## PLUGIN.md Format

```markdown
---
name: my-plugin
description: Short description of what this plugin does
version: 0.1.0
events:
  - stream
  - checkpoint
---

Optional long-form documentation shown to users.
```

### Frontmatter Fields

| Field | Required | Type | Description |
|-------|----------|------|-------------|
| `name` | Yes | string | Unique identifier. Regex: `^[a-zA-Z0-9_-]+$`. Becomes the install directory name. |
| `description` | No | string | Human-readable description shown by `cos plugin list` |
| `version` | No | string | Semver (e.g. `"0.1.0"`). Quote it to ensure YAML treats it as a string. |
| `events` | No | list of strings | EventKind values to subscribe to. Omit entirely to receive all 22 event kinds. |

### Valid event values (omit for wildcard)

```
stream           confirmation     external_access
plan_confirm     plan_accept      questionnaire
todo_list_created todo_item_updated todo_item_added
todo_item_deleted todo_in_progress_changed
subagent_started subagent_progress subagent_completed
subagent_query   subagent_response
checkpoint       qa_started       qa_completed
feedback         session_title_updated  permission_retry
```

---

## Install Directory

Plugins are installed to:

```
~/.cosine/plugins/<manifest-name>/
```

The directory name is derived from the `name` field in PLUGIN.md (not the git repo name).

---

## CLI Commands

```bash
# Install from git (full URL)
cos plugin install https://github.com/user/repo.git

# Install from GitHub shorthand
cos plugin install user/repo
cos plugin install github.com/user/repo

# List installed plugins
cos plugin list

# Remove a plugin
cos plugin remove <name>
```

**`cos plugin list` output:**
```
  event-logger (v0.1.0) - Logs all agent events to a JSONL file
    /Users/you/.cosine/plugins/event-logger
```

---

## Publishing a Plugin

A plugin is just a public git repository with `PLUGIN.md` and `plugin.lua` at the root.

```
my-plugin/        ← git repo root
├── PLUGIN.md
├── plugin.lua
├── README.md     ← optional, for GitHub visitors
└── lib/          ← optional extra Lua files (loaded via cos.exec or inlined)
```

Users install it with:
```bash
cos plugin install https://github.com/yourname/my-plugin.git
```

### Recommended naming convention

- Git repo: `cosine-plugin-<name>` (e.g., `cosine-plugin-webhook-notifier`)
- PLUGIN.md `name`: `<name>` without the prefix (e.g., `webhook-notifier`)

---

## Plugin Lifecycle

1. `cos plugin install <url>` — shallow git clone to memory → validate PLUGIN.md + plugin.lua → copy to `~/.cosine/plugins/<name>/`
2. CLI startup — PluginManager scans `~/.cosine/plugins/` and loads each valid plugin
3. `plugin.lua` executes once (top-level code runs immediately; `cos.on()` registers callbacks)
4. Agent starts — PluginManager subscribes to the EventBus
5. Events dispatched to matching callbacks as the agent runs
6. CLI exit — all plugin VMs closed cleanly

---

## Local Testing

To test a plugin without publishing:

```bash
# Copy your plugin directory directly
cp -r ./my-plugin ~/.cosine/plugins/my-plugin

# Then run Cosine CLI normally
cos
```

Or test by overriding just for development:
```bash
ln -s $(pwd)/my-plugin ~/.cosine/plugins/my-plugin
```

Reinstall to pick up changes (the CLI loads plugins at startup, not hot-reload):
```bash
cp -r ./my-plugin ~/.cosine/plugins/my-plugin && cos --prompt "test prompt"
```
