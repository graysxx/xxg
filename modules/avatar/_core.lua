return {order = 0, page = false, build = function(ctx)
	local UI = ctx.UI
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

	-- ===== skala badan: nilai asli rigmu diingat, skala avatar target dipasang lewat NumberValue Humanoid =====
	local SCALE_VALUES = {
		HeightScale = "BodyHeightScale", WidthScale = "BodyWidthScale", DepthScale = "BodyDepthScale",
		HeadScale = "HeadScale", ProportionScale = "BodyProportionScale", BodyTypeScale = "BodyTypeScale",
	}
	local origScales = nil

	local function captureScales()
		local h = A.humanoid()
		if not h or origScales then return end
		origScales = {}
		for _, valueName in pairs(SCALE_VALUES) do
			local nv = h:FindFirstChild(valueName)
			if nv and nv:IsA("NumberValue") then origScales[valueName] = nv.Value end
		end
	end

	local function applyScales(desc)
		local h = A.humanoid()
		if not h then return end
		captureScales()
		for field, valueName in pairs(SCALE_VALUES) do
			local nv = h:FindFirstChild(valueName)
			local okv, v = pcall(function() return desc[field] end)
			if nv and nv:IsA("NumberValue") and okv and type(v) == "number" then nv.Value = v end
		end
	end

	local function restoreScales()
		local h = A.humanoid()
		if not (h and origScales) then return end
		for valueName, v in pairs(origScales) do
			local nv = h:FindFirstChild(valueName)
			if nv then nv.Value = v end
		end
	end

	-- ===== animasi: ganti Animation di script Animate, cadangan disimpan untuk Reset =====
	local ANIM_SETS = {
		IdleAnimation = {"idle"}, WalkAnimation = {"walk"}, RunAnimation = {"run"}, JumpAnimation = {"jump"},
		FallAnimation = {"fall"}, ClimbAnimation = {"climb"}, SwimAnimation = {"swim", "swimidle"},
	}
	local animBackup = {}

	local function reloadAnimate(animate)
		set(animate, "Disabled", true)
		task.wait()
		set(animate, "Disabled", false)
	end

	local function loadAnims(id)
		local ok, objs = pcall(function() return game:GetObjects("rbxassetid://" .. id) end)
		if not (ok and objs and objs[1]) then return nil end
		local root, list = objs[1], {}
		if root:IsA("Animation") then table.insert(list, root) end
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("Animation") then table.insert(list, d) end
		end
		return list
	end

	local function applyAnimations(desc)
		local c = A.character()
		local animate = c and c:FindFirstChild("Animate")
		if not animate then return false end
		local changed = false
		for field, folders in pairs(ANIM_SETS) do
			local okv, id = pcall(function() return desc[field] end)
			if okv and type(id) == "number" and id > 0 then
				local list = loadAnims(id)
				if list and #list > 0 then
					for _, fname in ipairs(folders) do
						local folder = animate:FindFirstChild(fname)
						if folder then
							local chosen = {}
							for _, a in ipairs(list) do
								local isIdle = a.Name:lower():find("idle") ~= nil
								if fname == "swimidle" then
									if isIdle then table.insert(chosen, a) end
								elseif fname == "swim" then
									if not isIdle then table.insert(chosen, a) end
								else
									table.insert(chosen, a)
								end
							end
							if #chosen > 0 then
								if not animBackup[fname] then
									animBackup[fname] = {}
									for _, ch in ipairs(folder:GetChildren()) do table.insert(animBackup[fname], ch:Clone()) end
								end
								for _, ch in ipairs(folder:GetChildren()) do ch:Destroy() end
								for _, a in ipairs(chosen) do a:Clone().Parent = folder end
								changed = true
							end
						end
					end
				end
			end
		end
		if changed then reloadAnimate(animate) end
		return changed
	end

	local function restoreAnimations()
		local c = A.character()
		local animate = c and c:FindFirstChild("Animate")
		if animate and next(animBackup) ~= nil then
			for fname, clones in pairs(animBackup) do
				local folder = animate:FindFirstChild(fname)
				if folder then
					for _, ch in ipairs(folder:GetChildren()) do ch:Destroy() end
					for _, cl in ipairs(clones) do cl:Clone().Parent = folder end
				end
			end
			reloadAnimate(animate)
		end
		animBackup = {}
	end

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

	local function clearOverlay()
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

	-- kembalikan semuanya: overlay, skala badan, animasi
	function A.clear()
		clearOverlay()
		restoreScales()
		restoreAnimations()
	end

	local function show(model)
		local c = A.character()
		local root = c and c:FindFirstChild("HumanoidRootPart")
		if not root then return false, "no character" end
		clearOverlay()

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

	local function buildInner(desc, withAnim)
		local h = A.humanoid()
		if not (h and desc) then return false, "no character" end

		-- minta model ke Roblox di thread terpisah dengan batas waktu 12 detik
		local model, err, done = nil, nil, false
		task.spawn(function()
			local ok, res = pcall(function() return Players:CreateHumanoidModelFromDescription(desc, h.RigType) end)
			if ok then model = res else err = res end
			done = true
		end)
		local t0 = os.clock()
		while not done and os.clock() - t0 < 12 do task.wait(0.1) end
		if not done then return false, "timeout: Roblox did not return the avatar model" end
		if not model then return false, "could not build avatar: " .. A.short(err) end

		-- samakan skala badan rigmu dengan avatar target, tunggu rig menyesuaikan, baru las modelnya
		applyScales(desc)
		task.wait(0.3)
		local okM, why = show(model)
		if not okM then
			pcall(function() model:Destroy() end)
			return false, why
		end

		if withAnim then -- animasi dimuat di thread terpisah supaya tombol tidak menunggu
			task.spawn(function()
				local okA, changed = pcall(applyAnimations, desc)
				if okA and changed then
					UI:notify("Animations copied", "success")
				else
					UI:notify("Animations not copied (this game does not use the default Animate script)", "info")
				end
			end)
		end
		return true
	end

	-- tidak pernah melempar error, jadi tombol tidak bisa "nyangkut". withAnim = ikut menyalin animasi
	function A.build(desc, withAnim)
		local ok, a, b = pcall(buildInner, desc, withAnim)
		if not ok then return false, A.short(a) end
		return a, b
	end

	-- reset instan: buang overlay, kembalikan skala & animasi aslimu, edit berikutnya mulai dari avatar asli
	function A.reset()
		A.clear()
		if A.original then A.desc = A.original:Clone() end
		return true
	end

	-- setelah respawn karakter lama sudah hilang
	local charConn = LocalPlayer.CharacterAdded:Connect(function()
		overlay = nil
		origScales = nil
		animBackup = {}
		table.clear(hidden)
	end)

	ctx.modules["avatar.core"] = {
		shutdown = function()
			A.clear()
			charConn:Disconnect()
		end,
	}
end}