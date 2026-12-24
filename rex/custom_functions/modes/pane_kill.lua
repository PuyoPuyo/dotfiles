-- Prefix + X starts the timer and closes nothing. While the timer runs, also
-- after a swap, x closes the focused pane, r restores the last closed pane, and
-- R restores all of them. Prefix + R restores all closed panes of this tab, at
-- any time. Rex keeps a closed pane for about a minute.
local timer = require("custom_functions.modes.key_timer")

-- Returns what came back, or nil when there is nothing left to restore.
local function restore()
  local result, err = rex.call("client.undo_close", {})
  if not result and not tostring(err):find("nothing to undo", 1, true) then error(err, 0) end
  return result
end

-- Returns the tab of the pane that got the key, and the set of open tabs. The
-- server can have another tab active than the app shows.
local function current_tab(ctx)
  local view = assert(rex.call("session.view", { session_id = ctx.session_id }))
  local tab, open = nil, {}
  for _, window in ipairs(view.windows or {}) do
    open[window.window_id] = true
    for _, layer in ipairs(window.layers or {}) do
      for _, block in ipairs(layer.blocks or {}) do
        if block.block_id == ctx.block_id then tab = window.window_id end
      end
    end
  end
  return tab, open
end

-- Rex can only undo the newest close, in any tab. So restore everything, then
-- close again what belongs to other tabs, oldest first to keep the undo order.
local function restore_tab(ctx)
  local tab, open = current_tab(ctx)
  if not tab then return end
  local others = {}
  while true do
    local back = restore()
    if not back then break end
    -- Closing in a session this client may not show could be permanent.
    if back.session_id ~= ctx.session_id then break end
    if back.window_id ~= tab then
      back.whole_tab = not open[back.window_id]
      open[back.window_id] = true
      table.insert(others, 1, back)
    end
  end
  for _, back in ipairs(others) do
    local close = { session_id = ctx.session_id, undoable = true, undoable_for_secs = 600 }
    if back.whole_tab then close.window_id = back.window_id else close.block_id = back.block_id end
    assert(rex.call(back.whole_tab and "session.close_window" or "block.close", close))
  end
  assert(rex.call("session.focus_window", { session_id = ctx.session_id, window_id = tab }))
end

rex.action{
  name = "close_pane_keys",
  title = "Start Pane Keys to Close Panes",
  run = function(ctx)
    timer.start(ctx, false)
    timer.enter_mode()
  end,
}

return function(leader, confirm_close)
  rex.bind(leader .. ">shift+x", "close_pane_keys")

  rex.bind(leader .. ">shift+r", function(ctx)
    restore_tab(ctx)
    return true
  end)

  rex.bind("x", function(ctx, ev)
    if confirm_close(ctx, ev) then return true end
    if not ctx.block_id or not timer.active(ctx) then return false end
    timer.start(ctx, timer.swap_keys)
    -- A held x must not close pane after pane.
    if ev.action == "repeat" then return true end
    -- This does not ask for confirmation, so keep the pane for Undo Close.
    -- Rex 1.0.1 reads undoable; newer Rex docs name it undoable_for_secs.
    assert(rex.call("block.close", {
      session_id = ctx.session_id, block_id = ctx.block_id, undoable = true, undoable_for_secs = 60,
    }))
    return true
  end)

  rex.bind("r", function(ctx)
    if not timer.active(ctx) then return false end
    restore()
    timer.start(ctx, timer.swap_keys)
    return true
  end)

  rex.bind("shift+r", function(ctx, ev)
    if not timer.active(ctx) then return false end
    -- A held prefix + R repeats as a bare R, which would restore every tab.
    if ev.action == "repeat" then return true end
    while restore() do end
    timer.start(ctx, timer.swap_keys)
    return true
  end)
end
