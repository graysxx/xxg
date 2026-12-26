return function()
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local TweenService = game:GetService("TweenService")
	local UserInputService = game:GetService("UserInputService")
	local guiName = "XXGLoader"
	pcall(function() local o = game:GetService("CoreGui"):FindFirstChild(guiName); if o then o:Destroy() end end)
	pcall(function() local o = Players.LocalPlayer.PlayerGui:FindFirstChild(guiName); if o then o:Destroy() end end)

	local function new(class, props, children)
		local o = Instance.new(class)
		local parent
		for k, v in pairs(props or {}) do
			if k == "Parent" then parent = v else o[k] = v end
		end
		for _, c in ipairs(children or {}) do c.Parent = o end
		if parent then o.Parent = parent end
		return o
	end
	local function round(r) return new("UICorner", {CornerRadius = r or UDim.new(1, 0)}) end

	-- satu tema saja: sama dengan tema bawaan panel (neumorphism terang, aksen ungu)
	local BG, TEXT, MUTED = Color3.fromRGB(241, 243, 249), Color3.fromRGB(40, 43, 66), Color3.fromRGB(128, 133, 158)
	local ACCENT, ACCENT_LIGHT = Color3.fromRGB(124, 92, 246), Color3.fromRGB(167, 139, 250)
	local TRACK, BORDER, RED = Color3.fromRGB(214, 219, 236), Color3.fromRGB(221, 225, 240), Color3.fromRGB(239, 68, 68)
	local W, H = 360, 214

	local gui = new("ScreenGui", {
		Name = guiName, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 999,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	if not pcall(function() gui.Parent = game:GetService("CoreGui") end) then
		gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	end

	local scale = new("UIScale", {Scale = 0.9})
	local card = new("CanvasGroup", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.fromOffset(W, H),
		BackgroundColor3 = BG, BorderSizePixel = 0, GroupTransparency = 1, Active = true, Parent = gui,
	}, {round(UDim.new(0, 20)), scale})

	-- ===== Star Border: dua titik cahaya berputar mengelilingi tepi kartu =====
	new("UIStroke", {Color = BORDER, Thickness = 1, Parent = card})
	local star = new("UIStroke", {Color = Color3.new(1, 1, 1), Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = card})
	local starGrad = new("UIGradient", {
		Color = ColorSequence.new(ACCENT, Color3.fromRGB(196, 181, 253)),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.06, 0.55), NumberSequenceKeypoint.new(0.12, 0),
			NumberSequenceKeypoint.new(0.18, 0.55), NumberSequenceKeypoint.new(0.24, 1), NumberSequenceKeypoint.new(0.5, 1),
			NumberSequenceKeypoint.new(0.56, 0.55), NumberSequenceKeypoint.new(0.62, 0), NumberSequenceKeypoint.new(0.68, 0.55),
			NumberSequenceKeypoint.new(0.74, 1), NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = star,
	})

	-- ===== Threads: benang gelombang di latar =====
	local field = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1, Parent = card})
	local THREADS, SEGS = 5, 28
	local threads = {}
	for ti = 1, THREADS do
		threads[ti] = {}
		for s = 1, SEGS do
			threads[ti][s] = new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = ACCENT, BackgroundTransparency = 0.78 + ti * 0.03,
				BorderSizePixel = 0, ZIndex = 1, Parent = field,
			})
		end
	end
	local function updateThreads(t)
		for ti = 1, THREADS do
			local base, amp = H * (0.14 + ti * 0.13), 10 + ti * 4
			local freq, speed = 0.012 + ti * 0.003, 0.8 + ti * 0.25
			local function yAt(x)
				return base + math.sin(x * freq + t * speed + ti * 1.3) * amp * (0.65 + 0.35 * math.sin(x * 0.006 + t * 0.5 + ti))
			end
			local px, py = 0, yAt(0)
			for s = 1, SEGS do
				local x1 = s / SEGS * W
				local y1 = yAt(x1)
				local dx, dy = x1 - px, y1 - py
				local seg = threads[ti][s]
				seg.Position = UDim2.fromOffset((px + x1) / 2, (py + y1) / 2)
				seg.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + 1, 1.5)
				seg.Rotation = math.deg(math.atan2(dy, dx))
				px, py = x1, y1
			end
		end
	end

	-- ===== Shuffle: teks besar di tengah, terus mengacak lalu mengunci per huruf =====
	local target = "XXG"
	local CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789#%&@$"
	local title = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 20), Size = UDim2.new(1, -24, 0, 58),
		BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 46, TextColor3 = ACCENT,
		Text = target, ZIndex = 3, Parent = card,
	})
	local function shuffleText(t)
		local n = #target
		local cycle = 0.45 + n * 0.16 + 1.2
		local ct = t % cycle
		local out = {}
		for i = 1, n do
			local ch = target:sub(i, i)
			if ch == " " or ct >= 0.45 + (i - 1) * 0.16 then
				out[i] = ch
			else
				local r = math.random(#CHARS)
				out[i] = CHARS:sub(r, r)
			end
		end
		return table.concat(out)
	end

	local status = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 84), Size = UDim2.new(1, -40, 0, 16),
		BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = MUTED,
		TextTruncate = Enum.TextTruncate.AtEnd, Text = "Starting...", ZIndex = 3, Parent = card,
	})

	-- ===== Elastic slider: bergerak otomatis mengikuti progres loading =====
	local TX0, TW, TY, TRACK_H = 46, W - 92, 148, 8
	for i, glyph in ipairs({"−", "+"}) do
		new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(i == 1 and 26 or W - 26, TY), Size = UDim2.fromOffset(20, 20),
			BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 18, TextColor3 = MUTED, Text = glyph, ZIndex = 3, Parent = card,
		})
	end
	local track = new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(TX0, TY), Size = UDim2.fromOffset(TW, TRACK_H),
		BackgroundColor3 = TRACK, BorderSizePixel = 0, ZIndex = 3, Parent = card,
	}, {round()})
	local fillGrad = new("UIGradient", {Color = ColorSequence.new(ACCENT_LIGHT, ACCENT)})
	local fill = new("Frame", {
		Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 4, Parent = track,
	}, {round(), fillGrad})
	local knob = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(18, 18),
		BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 5, Parent = track,
	}, {round(), new("UIStroke", {Color = ACCENT, Thickness = 2})})
	local percent = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0, 0, 0, -12), Size = UDim2.fromOffset(50, 16),
		BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = TEXT, Text = "0%", ZIndex = 5, Parent = track,
	})
	new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -24, 0, 12),
		BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 9, TextColor3 = MUTED, Text = "drag to move", ZIndex = 3, Parent = card,
	})

	local lastBump = 0
	local function bump() -- knob dan jalur "melar" lalu memantul, seperti elastic slider
		if os.clock() - lastBump < 0.18 then return end
		lastBump = os.clock()
		knob.Size = UDim2.fromOffset(27, 27)
		track.Size = UDim2.fromOffset(TW, 14)
		local info = TweenInfo.new(0.6, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out)
		TweenService:Create(knob, info, {Size = UDim2.fromOffset(18, 18)}):Play()
		TweenService:Create(track, info, {Size = UDim2.fromOffset(TW, TRACK_H)}):Play()
	end

	TweenService:Create(card, TweenInfo.new(0.25), {GroupTransparency = 0}):Play()
	TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()

	local L = {target = 0, shown = 0, failed = false, closed = false}

	-- kartu loading bisa digeser
	local dragging, dragStart, startPos
	card.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, dragStart, startPos = true, input.Position, card.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end)
	local dragConn = UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - dragStart
			card.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)

	local t0, acc = os.clock(), 0
	local conn = RunService.Heartbeat:Connect(function(dt)
		local t = os.clock() - t0
		starGrad.Rotation = (t * 120) % 360
		L.shown = L.shown + (L.target - L.shown) * math.min(1, dt * 5)
		if L.target - L.shown < 0.05 then L.shown = L.target end
		local frac = math.clamp(L.shown / 100, 0, 1)
		fill.Size = UDim2.new(frac, 0, 1, 0)
		knob.Position = UDim2.new(frac, 0, 0.5, 0)
		percent.Position = UDim2.new(frac, 0, 0, -12)
		percent.Text = math.floor(L.shown + 0.5) .. "%"
		acc = acc + dt
		if acc >= 1 / 30 then -- benang dan teks acak diperbarui 30 kali per detik
			acc = 0
			updateThreads(t)
			title.Text = shuffleText(t)
		end
	end)

	function L.setTitle(text)
		target = tostring(text)
	end
	function L.set(pct, text)
		if L.failed then return end
		local p = math.min(pct, 100)
		if p > L.target then bump() end
		L.target = math.max(L.target, p)
		if text then status.Text = text end
	end
	function L.close()
		if L.closed then return end
		L.closed = true
		conn:Disconnect()
		dragConn:Disconnect()
		TweenService:Create(card, TweenInfo.new(0.3), {GroupTransparency = 1}):Play()
		TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In), {Scale = 0.9}):Play()
		task.delay(0.4, function() gui:Destroy() end)
	end
	-- pesan teknis (nama file, dll.) hanya masuk xxg-log.txt, tidak ditampilkan di UI
	function L.fail()
		L.failed = true
		status.Text = "Something went wrong. Details are in xxg-log.txt"
		status.TextColor3 = RED
		fillGrad.Color = ColorSequence.new(RED)
		title.TextColor3 = RED
		task.delay(5, L.close)
	end
	function L.finish()
		L.set(100, "Done")
		local t1 = os.clock()
		while L.shown < 99.5 and os.clock() - t1 < 1.5 do task.wait() end
		task.wait(0.2)
		L.close()
	end
	return L
end