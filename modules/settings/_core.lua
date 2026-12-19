return {order = 0, page = false, build = function(ctx)
	local D = ctx.Cfg.Defaults or {}
	ctx.settings = {
		resetters = {},
		theme = ctx.UI.ThemePresets[D.Theme] and D.Theme or "Violet",
		transparency = D.Transparency or 40,
		key = D.ToggleKey or Enum.KeyCode.RightBracket,
	}
end}