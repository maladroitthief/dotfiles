---@diagnostic disable-next-line: undefined-global -- Rex provides this API at startup.
local rex = rex

local popup = require("popup")

local rex_prefix = "ctrl+space>"
rex.bind(rex_prefix .. "ctrl+space", "pane.send_key", { key = "ctrl+space" })
rex.bind(rex_prefix .. "space", "pane.send_key", { key = "ctrl+space" })

rex.bind(rex_prefix .. "w", "client.palette.toggle")
rex.bind(rex_prefix .. "r", "client.config.reload")

rex.bind(rex_prefix .. "p", "session.switch")
rex.bind(rex_prefix .. "shift+x", "session.close")
rex.bind(rex_prefix .. "shift+4", "session.rename")

rex.bind(rex_prefix .. "c", "client.tab.new")
rex.bind(rex_prefix .. ",", "client.tab.rename")
rex.bind(rex_prefix .. "left", "client.tab.move", { direction = "left" })
rex.bind(rex_prefix .. "right", "client.tab.move", { direction = "right" })

for i = 1, 9 do
	rex.bind(rex_prefix .. i, "client.tab.goto", { index = i })
end

rex.bind(rex_prefix .. "v", "pane.split", { direction = "right" })
rex.bind(rex_prefix .. "s", "pane.split", { direction = "down" })
rex.bind(rex_prefix .. "x", "pane.close")
rex.bind(rex_prefix .. "z", "pane.zoom")

-- todo: doing this for now for smart splits
-- rex.bind("ctrl+h", "pane.focus", { direction = "left" })
-- rex.bind("ctrl+j", "pane.focus", { direction = "down" })
-- rex.bind("ctrl+k", "pane.focus", { direction = "up" })
-- rex.bind("ctrl+l", "pane.focus", { direction = "right" })

local function is_vim(ctx)
  local proc = rex.block.call('com.superlogical.terminal', 'process', { block_id = ctx.block_id })
  local fg = proc and proc.foreground
  if not fg then
    return false
  end
  -- `name` is not always the executable's name, so check `argv0` too
  for _, s in ipairs({ fg.name or '', (fg.argv0 or ''):match('[^/]*$') }) do
    if s:match('^n?vim') then
      return true
    end
  end
  return false
end

for key, direction in pairs({ h = 'left', j = 'down', k = 'up', l = 'right' }) do
  rex.bind('ctrl+' .. key, function(ctx)
    if is_vim(ctx) then
      return false
    end
    rex.session.focus_direction({ direction = direction })
    return true
  end)
end

rex.bind(rex_prefix .. "l", "navigate.back")
rex.bind(rex_prefix .. "shift+l", "client.focus_history.reverse", { scope = "session" })
rex.bind(rex_prefix .. "o", "client.history.back")
rex.bind(rex_prefix .. "i", "client.history.forward")
rex.bind("ctrl+tab", "client.tab.next")
rex.bind("ctrl+shift+tab", "client.tab.previous")

rex.bind(rex_prefix .. "f", "client.search")

popup.register("notes", "Notes", { "/usr/local/bin/nvim", "/home/iweller/workspace/notes.md" })
popup.register("todo", "Todo", { "/home/iweller/.cargo/bin/tuxedo", "/home/iweller/workspace/todo.txt" })
rex.bind(rex_prefix .. "n", "notes")
rex.bind(rex_prefix .. "t", "todo")
