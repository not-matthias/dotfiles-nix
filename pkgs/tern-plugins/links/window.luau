--!strict

local LINEAR_ISSUE_URL = "https://linear.app/codspeed/issue/"
local LINEAR_PATTERN = "%f[%w]COD%-%d+%f[%W]"
-- The leading class keeps `#` inside words, URLs and HTML entities (`a#1`, `/#1`, `&#1`) out.
local PR_PATTERN = "[^%w/&#]#(%d+)%f[%W]"
local SCAN_LINES = 200
local GIT_TIMEOUT_MS = 2000

type Kind = "linear" | "pr"
type Ref = { kind: Kind, id: string }

local function textLines(cx: WindowCx, pane: number): { string }
  local selection = cx.session:selection(pane)
  if selection and selection.text ~= "" then
    return string.split(selection.text, "\n")
  end
  local read = cx.session:read(pane, { lines = SCAN_LINES, scrollback = true })
  if type(read) == "table" and type(read.lines) == "table" then
    return read.lines
  end
  return {}
end

-- Newest first: bottom line first, left to right within a line.
local function scan(lines: { string }): { Ref }
  local refs: { Ref } = {}
  local seen: { [string]: boolean } = {}
  local function add(kind: Kind, id: string)
    local key = kind .. id
    if seen[key] then
      return
    end
    seen[key] = true
    table.insert(refs, { kind = kind, id = id })
  end
  for index = #lines, 1, -1 do
    local line = lines[index]
    for id in string.gmatch(line, LINEAR_PATTERN) do
      add("linear", id)
    end
    for number in string.gmatch(" " .. line, PR_PATTERN) do
      add("pr", number)
    end
  end
  return refs
end

local function hasPr(refs: { Ref }): boolean
  for _, ref in refs do
    if ref.kind == "pr" then
      return true
    end
  end
  return false
end

-- git@github.com:owner/repo.git, https://github.com/owner/repo, ssh://git@github.com/owner/repo.git
local function githubRepo(remote: string): string?
  local path = string.match(remote, "github%.com[:/]([^%s]+)")
  if not path then
    return nil
  end
  path = string.gsub(path, "%.git$", "")
  path = string.gsub(path, "/$", "")
  return "https://github.com/" .. path
end

local function url(ref: Ref, repo: string?): string?
  if ref.kind == "linear" then
    return LINEAR_ISSUE_URL .. ref.id
  end
  if repo then
    return repo .. "/pull/" .. ref.id
  end
  return nil
end

local function present(cx: WindowCx, refs: { Ref }, repo: string?)
  local items = {}
  for _, ref in refs do
    local target = url(ref, repo)
    if target then
      local label = if ref.kind == "linear" then ref.id else "#" .. ref.id
      local group = if ref.kind == "linear" then "Linear" else "GitHub"
      table.insert(items, { label = label, detail = target, group = group, url = target })
    end
  end
  if #items == 0 then
    cx:toast("warn", "No issue or PR references found")
    return
  end
  if #items == 1 then
    cx:open(items[1].url)
    return
  end
  cx:pick({ placeholder = "Open reference", icon = "link", action = "open", items = items })
    :next(function(item, err, fresh)
      if not fresh then
        return
      end
      if err then
        fresh:toast("error", err)
      elseif item then
        fresh:open(item.url)
      end
    end)
end

tern.command({
  id = "open",
  title = "Open Linear issue or GitHub PR…",
  icon = "link",
  run = function(cx: WindowCx)
    local pane = cx.session:focused()
    if not pane then
      return
    end
    local refs = scan(textLines(cx, pane))
    local info = cx.session:pane(pane)
    local cwd = info and info.cwd
    if not hasPr(refs) or not cwd or cwd == "" then
      present(cx, refs, nil)
      return
    end
    tern.process
      .run({ "git", "-C", cwd, "remote", "get-url", "origin" }, { timeout_ms = GIT_TIMEOUT_MS })
      :next(function(result, _, fresh)
        if not fresh then
          return
        end
        local repo = if result and result.status == 0 then githubRepo(result.stdout) else nil
        present(fresh, refs, repo)
      end)
  end,
})
