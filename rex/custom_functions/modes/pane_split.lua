-- Split the pane (tmux prefix + " and %). For a short time after a split, bare "
-- and % split again. Other keys reach the new pane, so a command can be typed.
local timer = require("custom_functions.modes.key_timer")

-- The pane that the last split made. The bare keys split it, not the app's
-- focus, which can lag behind the server's focus.
local anchor = nil

-- A key function cannot queue the client's pane.split, so this calls the server.
-- The new pane starts in the folder of the pane split. If that folder
-- cannot be read, the new pane starts in the default folder.
-- Returns the new pane's ID, or nil and the server's error.
local function split_pane(ctx, direction, block_id)
  local proc, err = rex.call("block.method", {
    session_id = ctx.session_id, block_id = block_id, method = "process",
  })
  if not proc then rex.log("warn", "pane split: no folder for block, using default: " .. tostring(err)) end
  local reply, split_err = rex.call("session.new_split", {
    session_id = ctx.session_id, anchor_id = block_id,
    direction = direction, side = "after", focus = true,
    layout = rex.layout.block{
      flavor = "com.superlogical.terminal.shell",
      options = { cwd = proc and proc.foreground and proc.foreground.cwd },
    },
  })
  if not reply then
    rex.log("warn", "pane split: could not split block: " .. tostring(split_err))
    return nil, split_err
  end
  anchor = reply.block_ids[1]
  timer.start(ctx, false, 1, true)
  return anchor
end

return function(leader)
  -- % splits side by side, " splits one above the other.
  for key, direction in pairs({ ["shift+5"] = "horizontal", ["shift+'"] = "vertical" }) do
    rex.bind(leader .. ">" .. key, function(ctx)
      if not ctx.block_id then return false end
      local id, err = split_pane(ctx, direction, ctx.block_id)
      if not id then error(err, 0) end
      return true
    end)
    rex.bind(key, function(ctx, ev)
      if not ctx.block_id or not timer.split_active(ctx) then return false end
      -- A held key must not split pane after pane.
      if ev.action == "repeat" then return true end
      -- The anchor can be gone, if its shell exited in this window. Then split the focused block.
      local id, err = split_pane(ctx, direction, anchor)
      if not id and anchor ~= ctx.block_id then id, err = split_pane(ctx, direction, ctx.block_id) end
      if not id then error(err, 0) end
      return true
    end)
  end
end
