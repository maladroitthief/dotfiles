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

local last_tab_go_forward = {}
rex.action{
  name = "last_tab_toggle",
  title = "Last Tab",
  run = function(ctx)
    local session_id = ctx.session_id or "default"
    if last_tab_go_forward[session_id] then
      last_tab_go_forward[session_id] = false
      rex.client.queue("client.history.forward")
    else
      last_tab_go_forward[session_id] = true
      rex.client.queue("client.history.back")
    end
  end,
}

local last_session_id = nil
rex.action{
  name = "last_session_toggle",
  title = "Last Session",
  run = function(ctx)
    if not last_session_id or last_session_id == ctx.session_id then
      last_session_id = ctx.session_id
      rex.client.queue("session.previous")
      return
    end

    local target = last_session_id
    last_session_id = ctx.session_id
    rex.client.queue("session.select", { session_id = target })
  end,
}

rex.bind(rex_prefix .. "l", "last_tab_toggle")
rex.bind(rex_prefix .. "shift+l", "last_session_toggle")

rex.bind(rex_prefix .. "o", "client.history.back")
rex.bind(rex_prefix .. "i", "client.history.forward")
rex.bind("ctrl+tab", "client.tab.next")
rex.bind("ctrl+shift+tab", "client.tab.previous")

rex.bind(rex_prefix .. "f", "client.search")

popup.register("notes", "Open Notes", { "/usr/local/bin/nvim", "/home/iweller/workspace/notes.md" })
popup.register("todo", "Open Todo", { "/home/iweller/.cargo/bin/tuxedo", "/home/iweller/workspace/todo.txt" })
rex.bind(rex_prefix .. "n", "notes")
rex.bind(rex_prefix .. "t", "todo")
