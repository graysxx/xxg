return function()
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local TweenService = game:GetService("TweenService")
	local UserInputService = game:GetService("UserInputService")
	local TextService = game:GetService("TextService")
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
	local W, H = 360, 200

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

	-- ===== Shuffle: tiap huruf meluncur dari kiri ke kanan berulang kali lalu berhenti, terus diulang =====
	local TITLE_SIZE, TITLE_FONT = 46, Enum.Font.GothamBlack
	local titleHolder = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 20), Size = UDim2.fromOffset(W - 24, 58),
		BackgroundTransparency = 1, ZIndex = 3, Parent = card,
	})
	local cells = {}
	local function buildTitle(text)
		for _, c in ipairs(cells) do c.frame:Destroy() end
		cells = {}
		local widths, total = {}, 0
		for i = 1, #text do
			local ch = text:sub(i, i)
			local w = math.ceil(TextService:GetTextSize(ch, TITLE_SIZE, TITLE_FONT, Vector2.new(400, 100)).X) + 2
			widths[i], total = w, total + w
		end
		local x = (W - 24 - total) / 2
		for i = 1, #text do
			local ch = text:sub(i, i)
			local frame = new("Frame", {
				Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(widths[i], 58), BackgroundTransparency = 1,
				ClipsDescendants = true, ZIndex = 3, Parent = titleHolder,
			})
			local function letter()
				return new("TextLabel", {
					Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = TITLE_FONT, TextSize = TITLE_SIZE,
					TextColor3 = ACCENT, Text = ch, ZIndex = 3, Parent = frame,
				})
			end
			cells[i] = {frame = frame, a = letter(), b = letter(), w = widths[i]}
			x = x + widths[i]
		end
	end
	buildTitle("XXG")

	local PASS, PASSES, STAGGER, HOLD = 0.3, 2, 0.12, 1.4
	local function updateTitle(t)
		local cycle = #cells * STAGGER + PASS * PASSES + HOLD
		local ct = t % cycle
		for i, c in ipairs(cells) do
			local lt = ct - (i - 1) * STAGGER
			local s = c.w -- diam: huruf a ada di posisi 0
			if lt > 0 and lt < PASS * PASSES then
				local p = (lt / PASS) % 1
				s = c.w * (1 - (1 - p) ^ 3) -- tiap putaran meluncur kiri ke kanan
			end
			c.a.Position = UDim2.fromOffset(s - c.w, 0) -- masuk dari kiri
			c.b.Position = UDim2.fromOffset(s, 0)       -- keluar ke kanan
		end
	end

	-- ===== Persen + deretan batang naik-turun, terisi dari kiri ke kanan mengikuti progres =====
	local N, BW, BGAP, BAR_Y = 24, 8, 4, 124
	local barsW = N * BW + (N - 1) * BGAP
	local bars = {}
	for i = 1, N do
		bars[i] = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset((W - barsW) / 2 + (i - 1) * (BW + BGAP) + BW / 2, BAR_Y),
			Size = UDim2.fromOffset(BW, 8), BackgroundColor3 = TRACK, BorderSizePixel = 0, ZIndex = 3, Parent = card,
		}, {round(UDim.new(0, 3))})
	end
	local percent = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, BAR_Y + 32), Size = UDim2.fromOffset(100, 22),
		BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = TEXT, Text = "0%", ZIndex = 3, Parent = card,
	})
	-- pesan hanya muncul kalau gagal
	local status = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, BAR_Y + 56), Size = UDim2.new(1, -40, 0, 14),
		BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = RED,
		TextTruncate = Enum.TextTruncate.AtEnd, Text = "", Visible = false, ZIndex = 3, Parent = card,
	})

	TweenService:Create(card, TweenInfo.new(0.25), {GroupTransparency = 0}):Play()
	TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()

	local L = {target = 0, shown = 0, failed = false, closed = false}

	-- kartu loading tetap bisa digeser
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
		percent.Text = math.floor(L.shown + 0.5) .. "%"

		local lead = math.max(1, math.ceil(frac * N))
		for i, bar in ipairs(bars) do
			local filled = frac > 0 and (i - 0.5) / N <= frac
			local wave = 0.5 + 0.5 * math.sin(t * 4 - i * 0.55)
			local h = 8 + wave * (filled and 26 or 10)
			if filled then
				local d = math.abs(i - lead)
				if d < 2 then h = h + (2 - d) * 5 end -- batang di ujung progres sedikit lebih tinggi
			end
			bar.Size = UDim2.fromOffset(BW, h)
			bar.BackgroundColor3 = filled and (L.failed and RED or ACCENT_LIGHT:Lerp(ACCENT, (i - 1) / (N - 1))) or TRACK
		end

		acc = acc + dt
		if acc >= 1 / 30 then -- benang dan huruf diperbarui 30 kali per detik
			acc = 0
			updateThreads(t)
			updateTitle(t)
		end
	end)

	function L.setTitle(text)
		buildTitle(tostring(text))
	end
	function L.set(pct)
		if L.failed then return end
		L.target = math.max(L.target, math.min(pct, 100))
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
		status.Visible = true
		for _, c in ipairs(cells) do
			c.a.TextColor3, c.b.TextColor3 = RED, RED
		end
	end
	function L.finish()
		L.set(100)
		local t1 = os.clock()
		while L.shown < 99.5 and os.clock() - t1 < 1.5 do task.wait() end
		task.wait(0.2)
		L.close()
	end
	return L
end