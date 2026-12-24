-- Rex config, migrated from tmux (tmux/tmux.conf).
-- Prefix: ctrl+a (tmux `set -g prefix ^A`). Every prefix binding is built from `leader`.
local leader = "ctrl+a"

-- Tabs (tmux windows). tmux base-index 1 -> tabs 1..9.
rex.bind(leader .. ">c", "client.tab.new")
rex.bind(leader .. ">r", "client.tab.rename")
rex.bind(leader .. ">p", "client.tab.previous")
rex.bind(leader .. ">ctrl+a", "client.tab.next")
for index = 1, 9 do
  rex.bind(leader .. ">" .. index, "client.tab.goto", { index = index })
end

-- Panes: splits (tmux % and ").
rex.bind(leader .. ">shift+5", "pane.split", { direction = "right" })
rex.bind(leader .. ">shift+'", "pane.split", { direction = "down" })
rex.bind(leader .. ">-", "pane.split", { direction = "down" })
rex.bind(leader .. ">x", "client.close")
rex.bind(leader .. ">z", "pane.zoom")

-- Pane focus (tmux vim-tmux-navigator; no seamless nvim handoff in Rex).
rex.bind(leader .. ">h", "pane.focus.left")
rex.bind(leader .. ">j", "pane.focus.down")
rex.bind(leader .. ">k", "pane.focus.up")
rex.bind(leader .. ">l", "pane.focus.right")
-- Direct ctrl+hjkl, no prefix (tmux vim-tmux-navigator behavior).
-- If the focused pane runs vim or nvim, the key goes to the editor;
-- otherwise it moves pane focus.
local editors = { nvim = true, vim = true, vi = true }

-- True when a process is an editor. Checks the resolved name, the name it
-- was started with (argv0), and the path it was invoked through, because
-- the resolved name can be a version number.
local function is_editor(proc)
  if not proc then return false end
  local candidates = { proc.name, proc.argv0, proc.invoked_path }
  for _, value in ipairs(candidates) do
    local base = value and value:match("([^/]+)$")
    local bare = base and (base:gsub("^%-", ""))
    if bare and editors[bare] then return true end
  end
  return false
end

rex.action{
  name = "navigate_or_forward",
  title = "Move Pane Focus or Pass Key to Editor",
  args = { direction = "string", key = "string" },
  run = function(ctx, args)
    local proc = rex.call("block.method", {
      session_id = ctx.session_id, block_id = ctx.block_id, method = "process",
    })
    if is_editor(proc and proc.foreground) then
      return assert(rex.call("block.method", {
        session_id = ctx.session_id, block_id = ctx.block_id, method = "input",
        args = { parts = { { key = args.key } } },
      }))
    end
    rex.client.queue("pane.focus", { direction = args.direction })
  end,
}


-- Resize (tmux -r repeat bindings: C-arrows = 1 cell, M-arrows = 5 cells).
-- The first press resizes, then the repeat mode stays active so arrows
-- keep resizing without the prefix. Escape or Enter leaves the mode.
rex.mode("repeat", { exclusive = true })

rex.action{
  name = "resize_and_repeat",
  title = "Resize Pane and Stay in Repeat Mode",
  args = { direction = "string", amount = "number" },
  run = function(ctx, args)
    rex.client.queue("pane.resize", { direction = args.direction, amount = args.amount })
    rex.client.queue("client.mode.enter", { name = "repeat" })
  end,
}

for _, direction in ipairs({ "left", "right", "up", "down" }) do
  rex.bind(leader .. ">ctrl+" .. direction, "resize_and_repeat", { direction = direction, amount = 1 })
  rex.bind(leader .. ">alt+" .. direction, "resize_and_repeat", { direction = direction, amount = 5 })
  rex.bind("repeat/ctrl+" .. direction, "pane.resize", { direction = direction, amount = 1 })
  rex.bind("repeat/alt+" .. direction, "pane.resize", { direction = direction, amount = 5 })
end
rex.bind("repeat/enter", "client.mode.exit")
rex.bind("repeat/escape", "client.mode.exit")

-- Swap the pane with its neighbour (tmux prefix + H/J/K/L). For swap_timeout
-- seconds after a swap, bare H/J/K/L swap again; Escape or q ends that sooner.
-- A Rex mode has no timeout, and Rex skips a "pane.move" that an action
-- queues, so these are key functions that call the server API.
local swap_timeout = 0.7
local swap_block, swap_until = nil, 0

local function add_panes(node, panes)
  if node.split then
    add_panes(node.split.before, panes)
    add_panes(node.split.after, panes)
  elseif node.block_id then
    panes[#panes + 1] = { id = node.block_id, x = node.rect[1], y = node.rect[2], w = node.rect[3], h = node.rect[4] }
  end
  return panes
end

-- The pane that touches `from` on that side and shares the longest border.
local function neighbour(panes, from, direction)
  local best, best_overlap = nil, 0.001
  for _, pane in ipairs(panes) do
    local gap, overlap
    if direction == "left" or direction == "right" then
      gap = direction == "left" and pane.x + pane.w - from.x or from.x + from.w - pane.x
      overlap = math.min(pane.y + pane.h, from.y + from.h) - math.max(pane.y, from.y)
    else
      gap = direction == "up" and pane.y + pane.h - from.y or from.y + from.h - pane.y
      overlap = math.min(pane.x + pane.w, from.x + from.w) - math.max(pane.x, from.x)
    end
    if math.abs(gap) < 0.001 and overlap > best_overlap then
      best, best_overlap = pane, overlap
    end
  end
  return best
end

local function swap_pane(ctx, direction)
  -- os.clock is wall time in Rex, not CPU time.
  swap_block, swap_until = ctx.block_id, os.clock() + swap_timeout
  local view = assert(rex.call("session.view", { session_id = ctx.session_id }))
  for _, window in ipairs(view.windows or {}) do
    for _, layer in ipairs(window.layers or {}) do
      local panes = add_panes(layer.layout or {}, {})
      for _, pane in ipairs(panes) do
        if pane.id == ctx.block_id then
          local other = neighbour(panes, pane, direction)
          if other then
            assert(rex.call("session.swap_blocks", {
              session_id = ctx.session_id, block_id = pane.id, other_block_id = other.id,
            }))
          end
          return
        end
      end
    end
  end
end

local function swap_active(ctx)
  return ctx.block_id == swap_block and os.clock() < swap_until
end

for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  rex.bind(leader .. ">shift+" .. key, function(ctx)
    swap_pane(ctx, direction)
    return true
  end)
  rex.bind("shift+" .. key, function(ctx)
    if not swap_active(ctx) then return false end
    swap_pane(ctx, direction)
    return true
  end)
end
for _, key in ipairs({ "escape", "q" }) do
  rex.bind(key, function(ctx)
    if not swap_active(ctx) then return false end
    swap_until = 0
    return true
  end)
end

-- Copy mode and paste (tmux `v` and `P`).
rex.bind(leader .. ">v", "pane.copy_mode.enter")
rex.bind(leader .. ">shift+p", "pane.paste")

-- Session switcher (tmux default key: s). Built-in picker; no plugin.
rex.bind(leader .. ">s", "session.switch")

-- Reload this file (tmux prefix r equivalent).
rex.bind(leader .. ">shift+r", "client.config.reload")

-- Hint picker for paths, URLs and hashes (tmux-thumbs). Installed by
-- rex/install-plugins.sh into rex/plugins/rex-fingers.
local fingers_dir = os.getenv("HOME") .. "/.config/rex/plugins/rex-fingers"
local fingers = dofile(fingers_dir .. "/lua/rex-fingers/init.lua")
-- rex-fingers binds its hint keys as Lua functions. Capture them while its
-- setup runs, so the navigation keys below can try them first. The newest
-- binding for a key wins in Rex, so the navigation bindings come after.
local real_bind = rex.bind
local fingers_keys = {}
rex.bind = function(key, action, args)
  if type(action) == "function" then
    fingers_keys[key] = action
    return
  end
  return real_bind(key, action, args)
end
fingers.setup{
  binary = fingers_dir .. "/bin/rex-fingers",
  key = leader .. ">space",
  window_key = false,
  -- No "a": ctrl+a is the prefix, and one key cannot be both.
  alphabet = "bdefghjkloprstuvwxyz",
  extra = { [[feature[a-zA-Z0-9_\-]*]] },
  main_action = ":copy:",
}
rex.bind = real_bind

-- Bind rex-fingers' keys for real. ctrl+hjkl also move pane focus (or go
-- to nvim) when no hint run is up: while a run is up, rex-fingers takes
-- the key first.
-- A function bound to a key cannot call rex.invoke, so each navigation key
-- is an action that tries the hint first, then runs navigate_or_forward.
local navigation = { ["ctrl+h"] = "left", ["ctrl+j"] = "down", ["ctrl+k"] = "up", ["ctrl+l"] = "right" }
for key, hint in pairs(fingers_keys) do
  local direction = navigation[key]
  if direction then
    local name = "navigate_or_hint_" .. direction
    rex.action{
      name = name,
      title = "Move Pane Focus, or Hint Run if One Is Up",
      run = function(ctx)
        if hint(ctx) then return end
        return rex.invoke("navigate_or_forward", { direction = direction, key = key })
      end,
    }
    real_bind(key, name)
  else
    real_bind(key, hint)
  end
end

-- URL picker (tmux-fzf-url). Pinned clone in rex/plugins/rex-open-url.
-- Its own file binds prefix/u; leader>u is the tmux-style binding.
local open_url_dir = os.getenv("HOME") .. "/.config/rex/plugins/rex-open-url"
local open_url = dofile(open_url_dir .. "/lua/rex-open-url/init.lua")
open_url.setup{ python = "/opt/homebrew/bin/python3" }
rex.bind(leader .. ">u", "open_url")

-- Not migrated:
--   J (join-pane): no direct Rex equivalent yet.
--   prefix t (tmux-last): no Rex plugin found.
--   Theme, mouse, history, clipboard: set in Rex app settings.
--   tmux-resurrect: pending (no Rex plugin found).
