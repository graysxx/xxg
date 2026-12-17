return {order = 1000, build = function(ctx, tab)
	local UI = ctx.UI
	local D = ctx.Cfg.Defaults or {}
	local defaultKey = D.ToggleKey or Enum.KeyCode.RightBracket
	local section = tab:addSection("Keybinds")

	local panelKey = section:addKeybind("Toggle Panel", defaultKey, function()
		UI:toggle()
	end, nil, true) -- true = abaikan saat mengetik di chat / textbox

	-- baris keybind fitur dibuat setelah semua modul selesai dimuat
	local rows = {}
	ctx.onReady(function()
		for _, k in ipairs(ctx.keybinds) do
			local row = {title = k.title, default = k.default, key = k.default}
			row.api = section:addKeybind(k.title, k.default, k.callback, function(input)
				row.key = input.KeyCode
			end, true)
			table.insert(rows, row)
		end
		if ctx.settings and ctx.settings.resetters then
			table.insert(ctx.settings.resetters, function()
				panelKey:Set(defaultKey)
				for _, r in ipairs(rows) do
					r.key = r.default
					r.api:Set(r.default, true)
				end
			end)
		end
	end)

	-- ikut tersimpan di config Save/Load
	ctx.modules["misc.keybind"] = {
		collect = function()
			local t = {}
			for _, r in ipairs(rows) do t[r.title] = r.key and r.key.Name or "None" end
			return t
		end,
		apply = function(d)
			for _, r in ipairs(rows) do
				local name = d[r.title]
				if type(name) == "string" then
					local ok, code = pcall(function() return Enum.KeyCode[name] end)
					r.key = (ok and code) or nil
					r.api:Set(r.key, true)
				end
			end
		end,
	}
end}