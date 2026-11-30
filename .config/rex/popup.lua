local M = {}

---@diagnostic disable-next-line: undefined-global -- Rex provides this API at startup.
local rex = rex

local function get_window(ctx)
	local view = assert(rex.session.view({ session_id = ctx.session_id }))

	for _, window in ipairs(view.windows or {}) do
		if not ctx.block_id and window.window_id == view.active_window_id then
			return window
		end
		for _, layer in ipairs(window.layers or {}) do
			for _, block in ipairs(layer.blocks or {}) do
				if block.block_id == ctx.block_id then
					return window
				end
			end
		end
	end

	error("The source pane is no longer in a tab")
end

function M.register(name, title, command)
	rex.action({
		name = name,
		title = title,
		run = function(ctx)
			local window = get_window(ctx)
			local _, err = rex.session.new_layer({
				session_id = ctx.session_id,
				window_id = window.window_id,
				bounds = { 0.025, 0.025, 0.95, 0.95 },
				focus = true,
				layout = rex.layout.block({
					flavor = "com.superlogical.terminal.shell",
					label = title,
					options = { command = command, exit = { on_completion = true } },
				}),
			})

			if err ~= nil then
				error(err, 0)
			end
		end,
	})
end

return M
