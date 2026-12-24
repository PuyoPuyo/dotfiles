-- While the swap or close timer runs, bare h/j/k/l move the focus between panes
-- and 1-9 go to that tab. Each press gives the timer one second.
local timer = require("custom_functions.modes.key_timer")

for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  rex.bind(key, function(ctx)
    if not ctx.block_id or not timer.active(ctx) then return false end
    timer.start(ctx, timer.swap_keys, 1)
    -- The server can have another tab active than the app shows. Start here.
    assert(rex.call("session.focus_block", { session_id = ctx.session_id, block_id = ctx.block_id }))
    assert(rex.call("session.focus_direction", { session_id = ctx.session_id, direction = direction }))
    return true
  end)
end

-- The app does not follow a tab change made on the server, and only an action
-- can ask the app to change the tab.
rex.action{
  name = "tab_or_digit",
  title = "Go to Tab, or Type the Digit",
  args = { index = "number" },
  run = function(ctx, args)
    if timer.active(ctx) then
      timer.start(ctx, timer.swap_keys, 1)
      rex.client.queue("client.tab.goto", { index = args.index })
    else
      local digit = string.format("%d", args.index)
      timer.type_key(ctx, "digit_" .. digit, digit, digit:byte())
    end
  end,
}

for index = 1, 9 do
  rex.bind("panekeys/" .. index, "tab_or_digit", { index = index })
end
