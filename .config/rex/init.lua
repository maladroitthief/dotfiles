---@diagnostic disable-next-line: undefined-global -- Rex provides this API at startup.
local rex = rex

local popup = require("popup")

local rex_prefix = "ctrl+space>"
rex.bind(rex_prefix .. "ctrl+space", "pane.send_key", { key = "ctrl+space" })
rex.bind(rex_prefix .. "space", "pane.send_key", { key = "ctrl+space" })

rex.bind(rex_prefix .. "r", "client.config.reload")

rex.bind(rex_prefix .. "p", "session.switch")
rex.bind(rex_prefix .. "shift+x", "client.session.close")
rex.bind(rex_prefix .. "shift+4", "client.session.rename")

rex.bind(rex_prefix .. "c", "client.tab.new")
rex.bind(rex_prefix .. ",", "client.tab.rename")
rex.bind(rex_prefix .. "left", "client.tab.move", { direction = "left" })
rex.bind(rex_prefix .. "right", "client.tab.move", { direction = "right" })

for i = 1, 9 do
	rex.bind(rex_prefix .. i, "client.tab.goto", { index = i })
end

rex.bind(rex_prefix .. "v", "pane.split", { direction = "right" })
rex.bind(rex_prefix .. "s", "pane.split", { direction = "down" })
rex.bind(rex_prefix .. "x", "client.pane.close")
rex.bind(rex_prefix .. "z", "client.pane.zoom")

rex.bind("ctrl+h", "client.pane.focus", { direction = "left" })
rex.bind("ctrl+j", "client.pane.focus", { direction = "down" })
rex.bind("ctrl+k", "client.pane.focus", { direction = "up" })
rex.bind("ctrl+l", "client.pane.focus", { direction = "right" })

rex.bind(rex_prefix .. "l", "client.navigate.back")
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
