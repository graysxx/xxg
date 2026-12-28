return function(L)
	local Theme = L.Theme
	local TweenService = game:GetService("TweenService")
	local create, tween, corner, stroke, newLabel = L.create, L.tween, L.corner, L.stroke, L.newLabel
	local section, newRow = L.section, L.newRow

	-- Daftar kotak (grid) berisi gambar + teks, bisa di-scroll.
	-- height = tinggi minimum; fill (default true) = grid memanjang mengisi sisa tinggi card
	-- opts = {imgSize = 60, gap = 8}: ukuran gambar dan jarak gambar ke teks
	-- api:Clear() / api:Add(imageUrl, teks, onClick, fav) -> ImageLabel, paint / api:SetStatus(teks)
	-- fav (opsional) = {on, onToggle = fn(state), play = fn()}: bintang favorit di kanan atas, tombol putar di kiri atas
	function section:addGrid(height, cellW, cellH, fill, opts)
		cellW, cellH = cellW or 84, cellH or 104
		opts = opts or {}
		local imgSize, gap = opts.imgSize or 60, opts.gap or 8
		local baseHeight = height or 220
		local row = newRow(self, baseHeight, "Frame", {Name = "Grid", ClipsDescendants = true})
		local scroll = create("ScrollingFrame", {
			Position = UDim2.new(0, 6, 0, 6), Size = UDim2.new(1, -12, 1, -12), BackgroundTransparency = 1,
			BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.Border,
			CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y, Parent = row,
		}, {create("UIGridLayout", {
			CellSize = UDim2.fromOffset(cellW, cellH), CellPadding = UDim2.fromOffset(8, 8),
			SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = opts.center and Enum.HorizontalAlignment.Center or Enum.HorizontalAlignment.Left,
		})})
		local status = newLabel({
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(1, -24, 0, 40),
			TextSize = 11, TextColor3 = Theme.Muted, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center,
			Visible = false, ZIndex = 3, Parent = row,
		})

		if fill ~= false and self.card then
			for _, it in ipairs(self.page.items) do
				if it.frame == self.card then
					it.grow = function(extra) row.Size = UDim2.new(1, 0, 0, baseHeight + extra) end
				end
			end
		end

		local count = 0
		local api = {Instance = row}

		function api:Clear()
			for _, c in ipairs(scroll:GetChildren()) do
				if c:IsA("TextButton") then c:Destroy() end
			end
			count = 0
		end

		function api:SetStatus(text)
			text = text or ""
			status.Text = text
			status.Visible = text ~= ""
		end

		function api:Add(image, text, onClick, fav)
			count = count + 1
			local cell = create("TextButton", {
				Name = "Cell", AutoButtonColor = false, Text = "", BackgroundColor3 = Theme.Panel,
				BorderSizePixel = 0, LayoutOrder = count, Parent = scroll,
			}, {corner(8), stroke(Theme.Border, 0.4)})
			local img = create("ImageLabel", {
				BackgroundTransparency = 1, Position = UDim2.new(0.5, -imgSize / 2, 0, 8), Size = UDim2.fromOffset(imgSize, imgSize),
				Image = image or "", ScaleType = Enum.ScaleType.Fit, Parent = cell,
			})
			local textY = 8 + imgSize + gap
			newLabel({
				Text = text or "", Position = UDim2.new(0, 4, 0, textY), Size = UDim2.new(1, -8, 0, math.max(cellH - textY - 4, 14)),
				TextSize = 10, TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd,
				TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Top, Parent = cell,
			})
			cell.MouseEnter:Connect(function() tween(cell, {BackgroundColor3 = Theme.AccentSoft}) end)
			cell.MouseLeave:Connect(function() tween(cell, {BackgroundColor3 = Theme.Panel}) end)
			cell.MouseButton1Click:Connect(function()
				if onClick then task.spawn(onClick) end
			end)

			local paint
			if fav then
				if fav.play then -- tombol putar di kiri atas
					local pbtn = create("TextButton", {
						Name = "Play", AutoButtonColor = false, BackgroundTransparency = 1, Text = "▶",
						Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = Theme.Accent,
						Position = UDim2.new(0, 3, 0, 2), Size = UDim2.fromOffset(22, 22), ZIndex = 3, Parent = cell,
					})
					pbtn:SetAttribute("NoTheme", true)
					pbtn.MouseButton1Click:Connect(function() task.spawn(fav.play) end)
				end
				if fav.onToggle then
					local HEART = Color3.fromRGB(245, 64, 96)
					local on = fav.on and true or false
					local btn = create("TextButton", {
						Name = "Fav", AutoButtonColor = false, BackgroundTransparency = 1, Text = "♥",
						Font = Enum.Font.GothamBold, TextSize = 16, Position = UDim2.new(1, -24, 0, 2),
						Size = UDim2.fromOffset(22, 22), ZIndex = 3, Parent = cell,
					})
					btn:SetAttribute("NoTheme", true)
					local pulseScale = create("UIScale", {Scale = 1, Parent = btn})
					-- cincin yang melebar saat favorit dinyalakan
					local ringStroke = create("UIStroke", {Color = HEART, Thickness = 2, Transparency = 1})
					local ring = create("Frame", {
						AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -13, 0, 13), Size = UDim2.fromOffset(14, 14),
						BackgroundTransparency = 1, ZIndex = 2, Parent = cell,
					}, {create("UICorner", {CornerRadius = UDim.new(1, 0)}), ringStroke})
					ring:SetAttribute("NoTheme", true)
					ringStroke:SetAttribute("NoTheme", true)

					local beat -- detak pelan selama favorit menyala
					local function stopBeat()
						if beat then beat:Cancel(); beat = nil end
						pulseScale.Scale = 1
					end
					local function startBeat()
						stopBeat()
						beat = TweenService:Create(pulseScale, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Scale = 1.14})
						beat:Play()
					end
					local function burst()
						stopBeat()
						pulseScale.Scale = 0.5
						local t = TweenService:Create(pulseScale, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1})
						t.Completed:Connect(function() if on and btn.Parent then startBeat() end end)
						t:Play()
						ring.Size = UDim2.fromOffset(14, 14)
						ringStroke.Transparency = 0.1
						local info = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
						TweenService:Create(ring, info, {Size = UDim2.fromOffset(36, 36)}):Play()
						TweenService:Create(ringStroke, info, {Transparency = 1}):Play()
					end

					paint = function(state, animate)
						if not cell.Parent then return false end
						on = state and true or false
						btn.Text = on and "♥" or "♡"
						btn.TextColor3 = on and HEART or Theme.Muted
						if on and animate then
							burst()
						elseif on then
							startBeat()
						else
							stopBeat()
						end
						return true
					end
					paint(on)
					btn.MouseButton1Click:Connect(function()
						paint(not on, true)
						task.spawn(fav.onToggle, on)
					end)
				end
			end
			return img, paint
		end

		return api
	end
end