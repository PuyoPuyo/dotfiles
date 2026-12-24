-- Prefix + x opens Rex's close card when a program runs. Its "Close Pane"
-- button is destructive, so macOS makes no button the default and Return does
-- nothing, and Rex has no action that presses it. So for a short time after
-- prefix + x, Return, x and X close that same pane through the API, which also
-- removes the card. In any other pane, or after the time, the keys are normal.
local window = 3 -- seconds
local armed_block, armed_session, ends_at = nil, nil, 0

rex.action{
  name = "close_pane_confirmable",
  title = "Close Pane (Return, x or X Confirms)",
  run = function(ctx)
    -- os.clock is wall time in Rex, not CPU time.
    armed_block, armed_session, ends_at = ctx.block_id, ctx.session_id, os.clock() + window
    rex.client.queue("client.close")
  end,
}

-- With no program, Rex closes the pane at once and the focus moves on, so the
-- block no longer matches and the key goes to the terminal.
local function confirm(ctx, ev)
  if os.clock() >= ends_at then return false end
  -- A held key must not reach the pane that gets the focus after the close.
  if ev and ev.action == "repeat" and ctx.session_id == armed_session then return true end
  if not ctx.block_id or ctx.block_id ~= armed_block then return false end
  armed_block = nil
  -- Keep the pane for Undo Close, as pane_kill does.
  assert(rex.call("block.close", {
    session_id = ctx.session_id, block_id = ctx.block_id, undoable = true, undoable_for_secs = 60,
  }))
  return true
end

return function(leader)
  rex.bind(leader .. ">x", "close_pane_confirmable")
  rex.bind("enter", confirm)
  rex.bind("shift+x", confirm)
  -- Cancel by Escape disarms; the key still goes on to the card or the terminal.
  rex.bind("escape", function()
    armed_block = nil
    return false
  end)
  return confirm -- pane_kill's x binding calls this first
end
