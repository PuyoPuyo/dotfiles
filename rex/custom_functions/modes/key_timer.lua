-- The time that pane_swap, pane_kill, pane_nav and pane_split share. While it runs,
-- their bare keys are active. Each press restarts it; Escape or q ends it. A split
-- starts a short time where only its own keys (" and %) are active, so other keys
-- reach the new pane. A Rex mode has no timeout, so the keys are functions that
-- check this timer.
--
-- Digits and Escape need an action, and an action cannot decline a key. So they
-- are bound only in the Rex mode "panekeys", and other typing never meets them.
-- That mode stays on after the time ends: the first digit or Escape then goes
-- to the terminal and leaves the mode.
local timeout = 0.7
local session, ends_at = nil, 0

local timer = { swap_keys = false, split_keys = false }

-- By session, not by pane: a close moves the focus to another pane.
function timer.start(ctx, swap_keys, seconds, split_keys)
  -- os.clock is wall time in Rex, not CPU time.
  session, ends_at = ctx.session_id, os.clock() + (seconds or timeout)
  timer.swap_keys = swap_keys
  timer.split_keys = split_keys or false
end

-- True while the time runs, whichever keys started it.
local function running(ctx)
  return ctx.session_id == session and os.clock() < ends_at
end

-- The swap and close keys. A split leaves them off.
function timer.active(ctx)
  return running(ctx) and not timer.split_keys
end

function timer.split_active(ctx)
  return running(ctx) and timer.split_keys
end

-- Only for an action, which can queue client actions.
function timer.enter_mode()
  -- Leave first: a mode that is entered twice must also be left twice.
  rex.client.queue("client.mode.exit_all")
  rex.client.queue("client.mode.enter", { name = "panekeys" })
end

-- Types a key that the mode took after the time ended, and leaves the mode.
function timer.type_key(ctx, key, text, codepoint)
  rex.client.queue("client.mode.exit_all")
  if not ctx.block_id then return end
  assert(rex.call("block.event", {
    session_id = ctx.session_id, block_id = ctx.block_id,
    event = { type = "key", payload = {
      key = key, text = text, unshifted_codepoint = codepoint,
      mods = "", consumed_mods = "", composing = false, action = "press",
    } },
  }))
end

rex.action{
  name = "end_pane_keys",
  title = "End Pane Keys, or Type Escape",
  run = function(ctx)
    if not running(ctx) then return timer.type_key(ctx, "escape", "", 27) end
    ends_at = 0
    rex.client.queue("client.mode.exit_all")
  end,
}
rex.bind("panekeys/escape", "end_pane_keys")

for _, key in ipairs({ "escape", "q" }) do
  rex.bind(key, function(ctx)
    if not running(ctx) then return false end
    ends_at = 0
    return true
  end)
end

return timer
