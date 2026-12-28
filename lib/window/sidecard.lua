return function(L)
	local Theme = L.Theme
	local create, corner, stroke, newLabel = L.create, L.corner, L.stroke, L.newLabel
	local library = L.library
	local RunService = game:GetService("RunService")
	local TweenService = game:GetService("TweenService")
	local UserInputService = game:GetService("UserInputService")

	local W, GAP = 250, 14

	local function pad(l, t, r, b)
		return create("UIPadding", {
			PaddingLeft = UDim.new(0, l), PaddingTop = UDim.new(0, t), PaddingRight = UDim.new(0, r), PaddingBottom = UDim.new(0, b),
		})
	end
	local function vlist(gap)
		return create("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, gap)})
	end

	-- Kartu preview melayang di luar menu utama: di kiri kalau menu utama ada di kanan layar, di kanan kalau menu utama ada di kiri.
	-- Mengikuti menu utama dengan animasi halus, dan bisa digeser lewat judulnya.
	-- card:show({owner, title, mode = "viewport" | "image", image, detail, buttons = {{teks, fn}, ...}, onClose})
	-- card.viewport (mode viewport): SetModel / Model / Clear / SetStatus
	function library:sideCard()
		if self._side then return self._side end
		local lib = self
		local S = {isOpen = false, owner = nil, onClose = nil, offset = Vector2.new(0, 0), pos = nil, side = nil, dragging = false}
		self._side = S

		local slot, pop = L.popCard(lib.screen, "SideCard")
		slot.AnchorPoint = Vector2.new(0, 0)
		slot.Size = UDim2.fromOffset(W, 300)
		slot.ZIndex = 20
		slot.Visible = false
		local scale = pop:FindFirstChildOfClass("UIScale")

		local content = create("Frame", {
			Name = "Content", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = pop,
		}, {pad(12, 12, 12, 12), vlist(8)})
		content:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			slot.Size = UDim2.fromOffset(W, math.max(content.AbsoluteSize.Y, 40))
		end)

		-- judul (juga pegangan untuk menggeser kartu) + tombol tutup
		local header = create("Frame", {
			Name = "Header", Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Active = true, LayoutOrder = 1, Parent = content,
		})
		local title = newLabel({
			Text = "", Size = UDim2.new(1, -28, 1, 0), Font = Enum.Font.GothamBold, TextSize = 12,
			TextTruncate = Enum.TextTruncate.AtEnd, Parent = header,
		})
		local closeBtn = create("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(22, 22),
			BackgroundTransparency = 1, AutoButtonColor = false, Text = "", Parent = header,
		})
		local xIcon = L.xmark(closeBtn, Theme.Muted, 12)
		local function tintX(color)
			for _, b in ipairs(xIcon:GetChildren()) do
				if b:IsA("Frame") then b.BackgroundColor3 = color end
			end
		end
		closeBtn.MouseEnter:Connect(function() tintX(Theme.Text) end)
		closeBtn.MouseLeave:Connect(function() tintX(Theme.Muted) end)

		-- area gambar: viewport 3D atau gambar item
		local media = create("Frame", {
			Name = "Media", Size = UDim2.new(1, 0, 0, 200), BackgroundColor3 = Theme.Card, BorderSizePixel = 0,
			ClipsDescendants = true, LayoutOrder = 2, Parent = content,
		}, {corner(10)})
		local vf = create("ViewportFrame", {
			Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
			Ambient = Color3.fromRGB(190, 190, 200), LightColor = Color3.new(1, 1, 1), Visible = false, Parent = media,
		})
		local cam = Instance.new("Camera")
		cam.FieldOfView = 35
		cam.Parent = vf
		vf.CurrentCamera = cam
		local image = create("ImageLabel", {
			Position = UDim2.new(0, 6, 0, 6), Size = UDim2.new(1, -12, 1, -12), BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit, Visible = false, Parent = media,
		})
		local status = newLabel({
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(1, -24, 0, 40),
			TextSize = 11, TextColor3 = Theme.Muted, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center,
			Visible = false, ZIndex = 3, Parent = media,
		})

		local detail = newLabel({
			Text = "", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true,
			TextSize = 11, TextColor3 = Theme.Muted, TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Top, Visible = false, LayoutOrder = 3, Parent = content,
		})
		local btnHolder = create("Frame", {
			Name = "Buttons", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
			LayoutOrder = 4, Parent = content,
		}, {vlist(6)})

		-- viewport: API sama dengan section:addViewport
		local model
		local vp = {Instance = media}
		function vp:SetStatus(text)
			text = text or ""
			status.Text = text
			status.Visible = text ~= ""
		end
		function vp:Model() return model end
		function vp:Clear()
			if vp._driver then vp._driver:Disconnect(); vp._driver = nil end
			if model then pcall(function() model:Destroy() end); model = nil end
			vp._ver, vp._animator = nil, nil
		end
		function vp:SetModel(m)
			if model and model ~= m then pcall(function() model:Destroy() end) end
			model = m
			if not m then return end
			m.Parent = vf
			local cf, size = m:GetBoundingBox()
			local dist = math.max(size.Y, size.X) * 1.7 + 2
			cam.CFrame = CFrame.lookAt(cf.Position + Vector3.new(0, size.Y * 0.05, -dist), cf.Position) -- karakter menghadap -Z
		end
		S.viewport = vp

		local function setButtons(list)
			for _, c in ipairs(btnHolder:GetChildren()) do
				if c:IsA("TextButton") then c:Destroy() end
			end
			for i, b in ipairs(list or {}) do
				local primary = (i == 1)
				local btn = create("TextButton", {
					Size = UDim2.new(1, 0, 0, 30), LayoutOrder = i, AutoButtonColor = false, Font = Enum.Font.GothamMedium, TextSize = 12,
					BackgroundColor3 = primary and Theme.Accent or Theme.AccentSoft,
					TextColor3 = primary and Color3.new(1, 1, 1) or Theme.Accent, Text = b[1], Parent = btnHolder,
				}, {corner(8)})
				btn.MouseButton1Click:Connect(function() task.spawn(b[2]) end)
			end
		end

		-- posisi tempel: sisi layar yang berlawanan dengan menu utama
		local function dockTarget()
			local root = lib.root
			local sw = lib.screen.AbsoluteSize
			local rp, rs = root.AbsolutePosition, root.AbsoluteSize
			local side = (rp.X + rs.X / 2 > sw.X / 2) and "left" or "right"
			local x = (side == "left") and (rp.X - GAP - W) or (rp.X + rs.X + GAP)
			return Vector2.new(x, rp.Y), side
		end

		local conn = RunService.Heartbeat:Connect(function(dt)
			if not S.isOpen then return end
			slot.Visible = lib.root.Visible
			local target, side = dockTarget()
			if S.side ~= side then -- menu utama pindah ke sisi lain: kartu menyeberang
				S.side = side
				S.offset = Vector2.new(0, 0)
			end
			local sw = lib.screen.AbsoluteSize
			local want = target + S.offset
			want = Vector2.new(
				math.clamp(want.X, 6, math.max(6, sw.X - W - 6)),
				math.clamp(want.Y, 6, math.max(6, sw.Y - slot.AbsoluteSize.Y - 6))
			)
			S.pos = S.pos and S.pos:Lerp(want, 1 - math.exp(-dt * (S.dragging and 30 or 12))) or want
			slot.Position = UDim2.fromOffset(S.pos.X, S.pos.Y)
		end)
		lib.screen.Destroying:Connect(function() conn:Disconnect() end)

		-- geser kartu lewat judulnya
		header.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
			local m0, o0 = input.Position, S.offset
			S.dragging = true
			local c1, c2
			c1 = UserInputService.InputChanged:Connect(function(i)
				if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
					S.offset = o0 + Vector2.new(i.Position.X - m0.X, i.Position.Y - m0.Y)
				end
			end)
			c2 = UserInputService.InputEnded:Connect(function(i)
				if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
					c1:Disconnect()
					c2:Disconnect()
					S.dragging = false
				end
			end)
		end)

		function S:open()
			if S.isOpen then return end
			S.isOpen = true
			local target, side = dockTarget()
			S.side, S.offset = side, Vector2.new(0, 0)
			S.pos = target + Vector2.new(side == "left" and 40 or -40, 0) -- meluncur keluar dari tepi menu utama
			slot.Position = UDim2.fromOffset(S.pos.X, S.pos.Y)
			scale.Scale = 0.85
			slot.Visible = true
			TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
		end

		function S:hide()
			if not S.isOpen then return end
			S.isOpen = false
			local cb = S.onClose
			S.onClose, S.owner = nil, nil
			if cb then pcall(cb) end
			local tw = TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.In), {Scale = 0.85})
			tw.Completed:Connect(function()
				if not S.isOpen then slot.Visible = false end
			end)
			tw:Play()
		end

		function S:show(cfg)
			if S.owner and S.owner ~= cfg.owner and S.onClose then pcall(S.onClose) end
			S.owner, S.onClose = cfg.owner, cfg.onClose
			title.Text = cfg.title or ""
			vf.Visible = (cfg.mode == "viewport")
			image.Visible = (cfg.mode == "image")
			if cfg.mode == "image" then image.Image = cfg.image or "" end
			if cfg.mode ~= "viewport" then vp:SetStatus("") end
			detail.Text = cfg.detail or ""
			detail.Visible = detail.Text ~= ""
			setButtons(cfg.buttons)
			S:open()
		end

		closeBtn.MouseButton1Click:Connect(function() S:hide() end)
		return S
	end
end