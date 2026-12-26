return function(L)
	local create, corner, panelBg = L.create, L.corner, L.panelBg

	L.AUTO_Y = Enum.AutomaticSize.Y
	L.HOVER_SCALE = 1 -- kartu tidak lagi membesar saat di-hover, jadi tidak menimpa kartu di sebelahnya
	L.GAP = 16        -- jarak antar kartu
	L.MIN_W, L.MIN_H = 320, 260
	L.MINI_BAR_H = 48
	L.MINIMIZED_H = L.MINI_BAR_H + 20
	L.CHIP_PAD, L.CHIP_ICON, L.CHIP_GAP = 8, 14, 6

	-- bayangan neumorphic berlapis: gelap di kanan-bawah, terang di kiri-atas
	local SHADOWS = {
		{7, 7, Color3.fromRGB(166, 174, 198), 0.92}, {4, 4, Color3.fromRGB(166, 174, 198), 0.80}, {2, 2, Color3.fromRGB(166, 174, 198), 0.70},
		{-6, -6, Color3.new(1, 1, 1), 0.70}, {-3, -3, Color3.new(1, 1, 1), 0.40},
	}

	-- slot = frame yang diatur layout; pop = kartu di dalam slot
	function L.popCard(parent, name)
		local slot = create("Frame", {
			Name = name or "Card", Size = UDim2.new(1, 0, 0, 80), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = parent,
		})
		local pop = create("Frame", {
			Name = "Pop", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
			Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = slot,
		})
		create("UIScale", {Scale = 1, Parent = pop})
		for _, s in ipairs(SHADOWS) do
			create("Frame", {
				Name = "Shadow", Position = UDim2.new(0, s[1], 0, s[2]), Size = UDim2.new(1, 0, 1, 0),
				BackgroundColor3 = s[3], BackgroundTransparency = s[4], BorderSizePixel = 0, Parent = pop,
			}, {corner(14)})
		end
		local bg = panelBg(pop)
		return slot, pop, bg
	end

		-- permukaan kaca: putih tembus pandang bergradasi + tepi terang
	function L.glass(frame)
		create("UIGradient", {
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(226, 220, 252)),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 0.6),
			}),
			Rotation = 20, Parent = frame,
		})
		local rim = create("UIStroke", {
			Color = Color3.new(1, 1, 1), Thickness = 1.2, Transparency = 0.1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = frame,
		})
		create("UIGradient", {
			Color = ColorSequence.new(Color3.new(1, 1, 1), L.Theme.AccentLine),
			Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 0.5)}),
			Rotation = 90, Parent = rim,
		})
		create("Frame", { -- kilau tipis di tepi atas
			Name = "Sheen", Position = UDim2.new(0, 10, 0, 1), Size = UDim2.new(1, -20, 0, 1),
			BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.25, BorderSizePixel = 0, Parent = frame,
		})
	end

end