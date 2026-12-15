return function(L)
	local UserInputService = L.UserInputService
	local Theme = L.Theme
	local create, tween, corner, stroke, newLabel = L.create, L.tween, L.corner, L.stroke, L.newLabel
	local accentGradient, accentOutline = L.accentGradient, L.accentOutline
	local section, themeHooks, newRow = L.section, L.themeHooks, L.newRow

	-- Klik 2x pada slider untuk mengetik angka. suffix (opsional) mis. "%".
	-- unbounded (opsional): angka yang diketik tidak dibatasi min/max (geser tetap dibatasi).
	function section:addSlider(title, default, min, max, callback, suffix, unbounded)
		suffix = suffix or ""
		local value = math.clamp(default or min, min, max)
		local row = newRow(self, 60, "Frame", {Name = "Slider"})
		newLabel({Text = title, Position = UDim2.new(0, 12, 0, 6), Size = UDim2.new(1, -24, 0, 18),
			TextTruncate = Enum.TextTruncate.AtEnd, Parent = row})

		local track = create("Frame", {
			Position = UDim2.new(0, 12, 0, 28), Size = UDim2.new(1, -24, 0, 24),
			BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = row,
		}, {corner(9), stroke(Theme.AccentLine)})

		local pct0 = (value - min) / (max - min)
		local grad = create("UIGradient", {Color = accentGradient()})
		local fillStroke = create("UIStroke", {
			Color = accentOutline(), Thickness = 1, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		})
		local fill = create("Frame", {
			Name = "Fill", Size = UDim2.new(pct0, 0, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0, Visible = pct0 > 0, Parent = track,
		}, {corner(9), grad, fillStroke})
		table.insert(themeHooks, function()
			grad.Color = accentGradient()
			fillStroke.Color = accentOutline()
		end)
		fill:SetAttribute("NoTheme", true)

		local box = create("TextBox", {
			Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 12,
			TextColor3 = Theme.Text, TextStrokeColor3 = Color3.new(0, 0, 0), TextStrokeTransparency = 0.65,
			ClearTextOnFocus = false, TextEditable = false, Text = tostring(value) .. suffix, ZIndex = 3, Parent = track,
		})
		local hit = create("TextButton", {
			Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
			ZIndex = 4, Parent = track,
		})

		local function setValue(v, typed)
			if not (typed and unbounded) then v = math.clamp(v, min, max) end
			box.Text = tostring(v) .. suffix
			local pct = math.clamp((v - min) / (max - min), 0, 1)
			fill.Visible = pct > 0
			tween(fill, {Size = UDim2.new(pct, 0, 1, 0)}, 0.05)
			if v ~= value then
				value = v
				if callback then task.spawn(callback, value) end
			end
		end

		local function fromX(x)
			local pct = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
			setValue(math.floor(min + (max - min) * pct))
		end

		local dragging, lastClick = false, 0
		hit.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				local now = os.clock()
				if now - lastClick < 0.35 then -- klik 2x -> ketik angka
					lastClick = 0
					dragging = false
					hit.Visible = false
					box.TextEditable = true
					box.Text = tostring(value)
					task.defer(function() box:CaptureFocus() end)
					return
				end
				lastClick = now
				dragging = true
				fromX(input.Position.X)
			end
		end)
		self.library:connect(UserInputService.InputChanged, function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				fromX(input.Position.X)
			end
		end)
		self.library:connect(UserInputService.InputEnded, function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end)

		box.FocusLost:Connect(function()
			box.TextEditable = false
			hit.Visible = true
			local n = tonumber(string.match(box.Text, "-?%d+%.?%d*"))
			if n then
				setValue(math.floor(n), true)
			else
				box.Text = tostring(value) .. suffix
			end
		end)

		local api = {Instance = row}
		function api:Set(v) setValue(v) end
		return api
	end
end