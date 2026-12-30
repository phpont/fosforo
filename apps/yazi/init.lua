local build = Tab.build
Tab.build = function(self, ...)
	local c, style = self._chunks, th.mgr.border_style
	local function joint(s, x, y)
		if x <= 0 or x >= self._area.w - 1 then return ui.Bar(ui.Edge.TOP) end
		return ui.Bar(ui.Edge.TOP):area(ui.Rect { x = x, y = math.max(0, y), w = 1, h = 1 }):symbol(s):style(style)
	end
	self._chunks = {
		c[1]:pad(ui.Pad.y(1)),
		c[2]:pad(ui.Pad(1, c[3].w > 0 and 0 or 1, 1, c[1].w > 0 and 0 or 1)),
		c[3]:pad(ui.Pad.y(1)),
	}
	self._base = ya.list_merge(self._base or {}, {
		ui.Border(ui.Edge.ALL):area(self._area):type(ui.Border.ROUNDED):style(style),
		ui.Bar(ui.Edge.RIGHT):area(self._chunks[1]):style(style),
		ui.Bar(ui.Edge.LEFT):area(self._chunks[3]):style(style),
		joint("┬", c[1].right - 1, c[1].y),
		joint("┴", c[1].right - 1, c[1].bottom - 1),
		joint("┬", c[2].right, c[2].y),
		joint("┴", c[2].right, c[2].bottom - 1),
	})
	build(self, ...)
end

pcall(function() require("smart-enter"):setup { open_multi = true } end)
