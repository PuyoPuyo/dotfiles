-- Swap the pane with its neighbour (tmux prefix + H/J/K/L). While the timer
-- runs, bare H/J/K/L swap again. Rex skips a "pane.move" that an action
-- queues, so this calls the server API.
local timer = require("custom_functions.modes.key_timer")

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
  timer.start(ctx, true)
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

rex.action{
  name = "swap_pane",
  title = "Swap Pane and Start Pane Keys",
  args = { direction = "string" },
  run = function(ctx, args)
    swap_pane(ctx, args.direction)
    timer.enter_mode()
  end,
}

return function(leader)
  for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
    rex.bind(leader .. ">shift+" .. key, "swap_pane", { direction = direction })
    rex.bind("shift+" .. key, function(ctx)
      if not (timer.swap_keys and timer.active(ctx)) then return false end
      swap_pane(ctx, direction)
      return true
    end)
  end
end
