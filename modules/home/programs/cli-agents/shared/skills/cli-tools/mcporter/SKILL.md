---
name: mcporter
description: Use the mcporter CLI to discover, inspect, call, authenticate, bridge, and generate CLIs or TypeScript clients for Model Context Protocol servers. Use when working with MCP servers from Cursor, Claude Code/Desktop, Codex, Windsurf, OpenCode, VS Code, hosted MCP URLs, or stdio MCP packages, or when deciding which MCPs to add.
license: MIT
allowed-tools: Bash(npx mcporter:*), Bash(mcporter:*)
---

<!-- Sources:
- https://mcporter.sh/
- https://mcporter.sh/install.html
- https://mcporter.sh/config.html
- https://mcporter.sh/cli-reference.html
- https://mcporter.sh/adhoc.html
- https://mcporter.sh/agent-skills.html
- https://github.com/modelcontextprotocol/servers
- https://github.com/punkpeye/awesome-mcp-servers
-->

# mcporter CLI

Portability layer between agents, scripts, and MCP servers: imports editor MCP configs, inspects schemas, calls tools, bridges several MCPs as one server, generates standalone CLIs / typed TypeScript clients.

Prefer `npx mcporter ...` unless `mcporter` already installed.
Docs: https://mcporter.sh/cli-reference.html, https://mcporter.sh/config.html, https://mcporter.sh/adhoc.html

## When to Use

- User asks to list, inspect, call, authenticate, debug, or configure MCP servers.
- Need servers already configured in Cursor, Claude Code/Desktop, Codex, Windsurf, OpenCode, or VS Code.
- Trying a hosted MCP URL or stdio MCP command without editing config first.
- Need small MCP-backed CLI or typed client for scripts, tests, or reusable agent skills.
- User asks which MCPs are useful or worth adding.

## Core Workflow

### 1. Discover configured servers

```bash
npx mcporter list
npx mcporter config list
npx mcporter config doctor
```

Merges home config, project config, and supported-editor imports. Parsing output: use `--json`.

### 2. Inspect before calling

```bash
npx mcporter list linear --brief
npx mcporter list linear --schema
npx mcporter list linear.create_comment --schema
npx mcporter config get linear
```

Read signatures first. Do not guess required argument names.

### 3. Call a tool

Use the clearest call form for the arguments:

```bash
npx mcporter call linear.create_comment issueId:ENG-123 body:'Looks good'
npx mcporter call 'linear.create_comment(issueId: "ENG-123", body: "Looks good")'
npx mcporter call server.tool query:'Nix flakes module options'
```

Useful flags:

```bash
npx mcporter call server.tool --output json
npx mcporter call server.tool --timeout 60000
npx mcporter call server.tool --save-images .agents/tmp/mcp-images
```

### 4. Read resources

```bash
npx mcporter resource docs
npx mcporter resource docs file:///path/to/spec.md
npx mcporter resource docs file:///path/to/spec.md --output markdown
```

### 5. Try ad-hoc servers

Hosted HTTP MCP:

```bash
npx mcporter list https://mcp.context7.com/mcp
npx mcporter call 'https://mcp.example.com/mcp.toolName({ input: "value" })'
```

Stdio MCP:

```bash
npx mcporter list --stdio 'npx -y @playwright/mcp@latest' --name playwright
npx mcporter call --stdio 'npx -y @playwright/mcp@latest' --name playwright playwright.toolName
```

Persist a working server:

```bash
npx mcporter config add docs https://mcp.context7.com/mcp --scope home
npx mcporter config add playwright --transport stdio --command 'npx -y @playwright/mcp@latest' --scope home
```

`--allow-http`: only for intentional local/plain-HTTP testing.

### 6. Authenticate hosted MCPs

```bash
npx mcporter auth linear
npx mcporter config login linear
npx mcporter auth https://mcp.example.com/mcp --no-browser
```

- OAuth tokens and cached schemas: under `~/.mcporter/` or XDG mcporter paths.
- Treat printed auth URLs and tokens as sensitive.
- Prefer env placeholders such as `${LINEAR_API_KEY}` or `$env:API_TOKEN` over committed secrets.

Linear: prefer official hosted MCP with OAuth over committing an API token header:

```bash
npx mcporter config add linear https://mcp.linear.app/mcp --scope project
npx mcporter auth linear
npx mcporter list linear --schema
npx mcporter call linear.list_issues limit:1
```

Schema discovery returns `401`: run `npx mcporter auth linear`; keep process alive until browser callback completes. Browser does not open: visit printed URL manually.

Minimal project config:

```json
{
  "mcpServers": {
    "linear": {
      "url": "https://mcp.linear.app/mcp"
    }
  }
}
```

With `mcporter 0.10.2`, place `--scope` after server name and target: `mcporter config add --scope project linear ...` can be parsed as a server named `--scope`.

### 7. Generate a reusable interface

Standalone CLI:

```bash
npx mcporter generate-cli linear --bundle dist/linear-mcp.js
npx mcporter generate-cli docs --include-tools resolve-library-id,query-docs --bundle dist/docs-mcp.js
```

TypeScript definitions or client:

```bash
npx mcporter emit-ts linear --mode types --out src/linear-mcp.d.ts
npx mcporter emit-ts linear --mode client --out src/linear-client.ts
```

Agent skills: prefer one small skill per MCP server or workflow over one huge generic MCP skill.

### 8. Bridge keep-alive MCPs into one server

For a client wanting one MCP endpoint while mcporter manages several configured keep-alive servers.

```bash
npx mcporter serve --stdio --servers docs,linear
npx mcporter serve --http 7777 --servers docs,linear
```

Only servers configured with `"lifecycle": "keep-alive"` participate. Published tool names become `server__tool`.

## Useful MCPs to Try

Shortlist when user asks which MCPs to add. Verify current package names and provider endpoints before committing config.

- Filesystem: read/write bounded local directories; `npx -y @modelcontextprotocol/server-filesystem <allowed-dir>`
- Fetch: web pages converted for LLM use; `uvx mcp-server-fetch` or current official package
- Git: inspect/operate on local repos; `uvx mcp-server-git --repository <path>` or current official package
- Memory: persistent knowledge graph; `npx -y @modelcontextprotocol/server-memory`
- Sequential Thinking: step-by-step planning/reasoning scratchpad; `npx -y @modelcontextprotocol/server-sequential-thinking`
- Time: timezone/time conversion; `uvx mcp-server-time`
- Playwright: browser automation, page interaction; `npx -y @playwright/mcp@latest`
- Chrome DevTools: inspect/automate Chromium; `npx -y chrome-devtools-mcp@latest`
- Context7: current library/framework docs; `https://mcp.context7.com/mcp`
- Linear: issues, comments, projects, cycles; `https://mcp.linear.app/mcp`
- Sentry: errors, traces, projects, issue context; `https://mcp.sentry.dev/mcp?agent=1`

Others: GitHub, GitLab, Slack, Notion, Google Drive, PostgreSQL, SQLite, Supabase, Neon, Redis, Docker, Kubernetes, Cloudflare, Vercel, AWS, Exa, Brave Search, Tavily, Firecrawl, Obsidian, Browserbase, Apify, Stripe, Figma. Take current setup from provider docs. Use OAuth or scoped, restricted credentials.

## Config Patterns

Project config: `config/mcporter.json`. Home config: `~/.mcporter/mcporter.json[c]` or `$XDG_CONFIG_HOME/mcporter/mcporter.json[c]`.

```jsonc
{
  "$schema": "https://raw.githubusercontent.com/steipete/mcporter/main/mcporter.schema.json",
  "imports": ["cursor", "claude-code", "claude-desktop", "codex", "windsurf", "opencode", "vscode"],
  "mcpServers": {
    "docs": {
      "description": "Context7 docs",
      "baseUrl": "https://mcp.context7.com/mcp"
    },
    "linear": {
      "description": "Linear issues",
      "baseUrl": "https://mcp.linear.app/mcp",
      "headers": {
        "Authorization": "Bearer ${LINEAR_API_KEY}"
      }
    },
    "filesystem": {
      "description": "Project filesystem",
      "command": "npx",
      "args": ["-y", "@modelcontextprotocol/server-filesystem", "/path/to/project"]
    }
  }
}
```

## Safety Rules

- Inspect with `list --brief` or `--schema` before calling mutating tools.
- Do not commit secrets, OAuth tokens, generated credentials, or `~/.mcporter` cache files.
- Prefer read-only or least-privilege tokens for database, GitHub, Slack, Stripe, Cloud, and production systems.
- Exposing a broad server to agents: set `allowedTools` or `blockedTools` in `mcporter.json`.
- Restrict filesystem and shell-like MCPs to specific directories and non-dangerous workflows.
- Be explicit with hosted MCP URLs. Avoid sending private repo/database/customer data to third-party MCPs unless user approved that provider.

## Troubleshooting

**No servers listed**
- Run `npx mcporter config list`; check imported editor configs.
- Add one: `npx mcporter config add <name> <url-or-command> --scope home`.

**Missing environment variable**
- Unresolved `${VAR}` placeholders fail fast. Export the variable, or use `${VAR:-fallback}` for non-secret defaults.

**OAuth on a headless machine**
- Run `npx mcporter auth <name-or-url> --no-browser`; complete URL manually. Keep mcporter process alive until redirect completes.

**Plain HTTP endpoint rejected**
- Use HTTPS. Deliberate local testing: pass `--allow-http`.

**Stdio command prompts or hangs**
- Run the command manually first.
- Add `--yes` for trusted ad-hoc stdio commands.
- Check required env vars and working directory.
