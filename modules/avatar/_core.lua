return {order = 0, page = false, build = function(ctx)
	local Players = game:GetService("Players")
	local LocalPlayer = Players.LocalPlayer
	local A = {}
	ctx.avatar = A

	function A.character() return LocalPlayer.Character end
	function A.humanoid()
		local c = LocalPlayer.Character
		return c and c:FindFirstChildWhichIsA("Humanoid")
	end
	function A.short(err)
		return (tostring(err):gsub("^.-:%d+:%s*", "")):sub(1, 70)
	end

	local function set(obj, key, value)
		pcall(function() obj[key] = value end)
	end

	-- pulihkan pengaturan Humanoid ke normal (dipakai tombol Fix Character)
	function A.fix()
		local h = A.humanoid()
		if not h then return false end
		pcall(function() h:SetStateEnabled(Enum.HumanoidStateType.Dead, true) end)
		set(h, "RequiresNeck", true)
		set(h, "BreakJointsOnDeath", true)
		set(h, "PlatformStand", false)
		return true
	end

	-- A.original = avatar asli akunmu; A.desc = deskripsi kerja yang diedit (Copy / Equip mengubahnya)
	A.original, A.desc = nil, nil
	task.spawn(function()
		local ok, desc = pcall(function() return Players:GetHumanoidDescriptionFromUserId(LocalPlayer.UserId) end)
		if ok and desc then
			A.original = desc
			A.desc = desc:Clone()
		end
	end)

	-- ===== avatar sebagai overlay: rig aslimu tidak pernah dihapus =====
	local overlay
	local hidden = {} -- [Instance] = {Transparency = nilai asli}

	local function hide(inst)
		if hidden[inst] then return end
		if inst:IsA("BasePart") or inst:IsA("Decal") or inst:IsA("Texture") then
			hidden[inst] = {Transparency = inst.Transparency}
			inst.Transparency = 1
		end
	end

	-- kembalikan tampilan asli
	function A.clear()
		if overlay then
			pcall(function() overlay:Destroy() end)
			overlay = nil
		end
		for inst, props in pairs(hidden) do
			if inst.Parent then
				for k, v in pairs(props) do set(inst, k, v) end
			end
		end
		table.clear(hidden)
	end

	local function show(model)
		local c = A.character()
		local root = c and c:FindFirstChild("HumanoidRootPart")
		if not root then return false, "no character" end
		A.clear()

		-- siapkan model: tanpa sendi sendiri, tidak berat, tidak bertabrakan
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("Motor6D") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.Anchored = false
				set(d, "CanCollide", false)
				set(d, "CanTouch", false)
				set(d, "CanQuery", false)
				set(d, "Massless", true)
			end
		end
		local mh = model:FindFirstChildWhichIsA("Humanoid")
		if mh then
			set(mh, "EvaluateStateMachine", false)
			set(mh, "RequiresNeck", false)
			set(mh, "BreakJointsOnDeath", false)
			set(mh, "DisplayDistanceType", Enum.HumanoidDisplayDistanceType.None)
			set(mh, "HealthDisplayType", Enum.HumanoidHealthDisplayType.AlwaysOff)
		end

		-- las tiap bagian model ke bagian badanmu yang sama namanya, lalu sembunyikan bagian aslinya
		for _, p in ipairs(model:GetChildren()) do
			if p:IsA("BasePart") then
				local target = c:FindFirstChild(p.Name)
				if not (target and target:IsA("BasePart")) then target = root end
				p.CFrame = target.CFrame
				local w = Instance.new("Weld")
				w.Name = "XXG_Weld"
				w.Part0, w.Part1 = target, p
				w.C0, w.C1 = CFrame.new(), CFrame.new()
				w.Parent = p
				if target ~= root then
					hide(target)
					for _, d in ipairs(target:GetChildren()) do
						if d:IsA("Decal") or d:IsA("Texture") then hide(d) end
					end
				end
			end
		end

		-- aksesori asli disembunyikan (yang baru ikut di dalam model)
		for _, acc in ipairs(c:GetChildren()) do
			if acc:IsA("Accessory") then
				for _, d in ipairs(acc:GetDescendants()) do
					if d:IsA("BasePart") then hide(d) end
				end
			end
		end

		model.Name = "XXG_Avatar"
		model.Parent = c
		overlay = model
		return true
	end

	local SCALE_FIELDS = {"HeightScale", "WidthScale", "DepthScale", "HeadScale", "ProportionScale", "BodyTypeScale"}

	local function buildInner(desc)
		local h = A.humanoid()
		if not (h and desc) then return false, "no character" end

		-- skala badan disamakan dengan avatarmu supaya pas di rigmu
		local d = desc:Clone()
		if A.original then
			for _, f in ipairs(SCALE_FIELDS) do set(d, f, A.original[f]) end
		end

		-- minta model ke Roblox di thread terpisah dengan batas waktu 12 detik
		local model, err, done = nil, nil, false
		task.spawn(function()
			local ok, res = pcall(function() return Players:CreateHumanoidModelFromDescription(d, h.RigType) end)
			if ok then model = res else err = res end
			done = true
		end)
		local t0 = os.clock()
		while not done and os.clock() - t0 < 12 do task.wait(0.1) end
		if not done then return false, "timeout: Roblox did not return the avatar model" end
		if not model then return false, "could not build avatar: " .. A.short(err) end

		local okM, why = show(model)
		if not okM then pcall(function() model:Destroy() end) end
		return okM, why
	end

	-- tidak pernah melempar error, jadi tombol tidak bisa "nyangkut"
	function A.build(desc)
		local ok, a, b = pcall(buildInner, desc)
		if not ok then return false, A.short(a) end
		return a, b
	end

	-- reset instan: buang overlay, tampilkan lagi avatar aslimu, edit berikutnya mulai dari avatar asli
	function A.reset()
		A.clear()
		if A.original then A.desc = A.original:Clone() end
		return true
	end

	-- setelah respawn karakter lama sudah hilang
	local charConn = LocalPlayer.CharacterAdded:Connect(function()
		overlay = nil
		table.clear(hidden)
	end)

	ctx.modules["avatar.core"] = {
		shutdown = function()
			A.clear()
			charConn:Disconnect()
		end,
	}
end}