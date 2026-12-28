return {order = 0, page = false, build = function(ctx)
	local UI = ctx.UI
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local Marketplace = game:GetService("MarketplaceService")
	local AssetService = game:GetService("AssetService")
	local InsertService = game:GetService("InsertService")
	local LocalPlayer = Players.LocalPlayer
	local A = {added = {}, listeners = {}, infoCache = {}, nameTried = {}, version = 0, animCache = {}}
	ctx.avatar = A

	local function set(obj, key, value)
		pcall(function() obj[key] = value end)
	end

	function A.character() return LocalPlayer.Character end
	function A.humanoid()
		local c = LocalPlayer.Character
		return c and c:FindFirstChildWhichIsA("Humanoid")
	end
	function A.short(err)
		return (tostring(err):gsub("^.-:%d+:%s*", "")):sub(1, 70)
	end

	function A.onChange(fn) table.insert(A.listeners, fn) end
	function A.changed()
		A.version = A.version + 1 -- penanda perubahan avatar, dipakai pratinjau untuk tahu kapan klon harus dibuat ulang
		for _, fn in ipairs(A.listeners) do task.spawn(fn) end
	end

	function A.fix()
		local h = A.humanoid()
		if not h then return false end
		pcall(function() h:SetStateEnabled(Enum.HumanoidStateType.Dead, true) end)
		set(h, "RequiresNeck", true)
		set(h, "BreakJointsOnDeath", true)
		set(h, "PlatformStand", false)
		return true
	end

	-- A.original = avatar asli akunmu; A.desc = deskripsi kerja yang diedit
	A.original, A.desc = nil, nil
	task.spawn(function()
		local ok, desc = pcall(function() return Players:GetHumanoidDescriptionFromUserId(LocalPlayer.UserId) end)
		if ok and desc then
			A.original = desc
			A.desc = desc:Clone()
			A.changed()
		end
	end)

	-- ===== info item =====
	function A.info(id)
		if A.infoCache[id] ~= nil then return A.infoCache[id] or nil end
		local ok, info = pcall(function() return Marketplace:GetProductInfo(id, Enum.InfoType.Asset) end)
		A.infoCache[id] = (ok and type(info) == "table") and info or false
		return A.infoCache[id] or nil
	end
	function A.nameOf(id)
		local i = A.infoCache[id]
		if i then return i.Name end
		return nil
	end
	function A.fetchNames(ids)
		for _, id in ipairs(ids) do
			if not A.nameTried[id] then
				A.nameTried[id] = true
				A.info(id)
			end
		end
	end

	local function loadAssetObject(id)
		local ok, objs = pcall(function() return game:GetObjects("rbxassetid://" .. id) end)
		if ok and objs and objs[1] then return objs[1] end
		local ok2, model = pcall(function() return InsertService:LoadAsset(id) end)
		if ok2 and model then return model end
		return nil
	end
	A.loadAssetObject = loadAssetObject
	function A.bundleDetails(id)
		for _, method in ipairs({"GetBundleDetailsAsync", "GetBundleDetails"}) do
			local ok, d = pcall(function() return AssetService[method](AssetService, id) end)
			if ok and type(d) == "table" then return d end
		end
		return nil
	end

	-- ===== penggerak overlay: sendi model mengikuti sendi rig asli (proporsi model tetap miliknya sendiri) =====
	local function makeDriver(rig, overlayModel)
		local ours = {}
		for _, d in ipairs(rig:GetDescendants()) do
			if d:IsA("Motor6D") and not d:IsDescendantOf(overlayModel) then ours[d.Name] = d end
		end
		local list = {}
		for _, m in ipairs(overlayModel:GetDescendants()) do
			if m:IsA("Motor6D") and ours[m.Name] then table.insert(list, {ours[m.Name], m}) end
		end
		return RunService.RenderStepped:Connect(function()
			for _, pr in ipairs(list) do pr[2].Transform = pr[1].Transform end
		end)
	end

	-- ===== animasi: pengendali animasi sendiri (isi script Animate milik game tidak diubah) =====
	local DESC_ANIM = {
		IdleAnimation = "Idle", WalkAnimation = "Walk", RunAnimation = "Run", JumpAnimation = "Jump",
		FallAnimation = "Fall", ClimbAnimation = "Climb", SwimAnimation = "Swim",
	}
	local FOLDER_OF = {
		idle = "Idle", walk = "Walk", run = "Run", jump = "Jump", fall = "Fall", climb = "Climb",
		swim = "Swim", swimidle = "SwimIdle", sit = "Sit",
	}
	A.CATEGORIES = {"Idle", "Walk", "Run", "Jump", "Fall", "Climb", "Swim"}

	local function isAction(p)
		return p == Enum.AnimationPriority.Action or p == Enum.AnimationPriority.Action2
			or p == Enum.AnimationPriority.Action3 or p == Enum.AnimationPriority.Action4
	end

	-- hasil dimuat sekali lalu disimpan, supaya pratinjau dan penerapan berikutnya langsung siap
	function A.loadAnimations(id)
		if A.animCache[id] then return A.animCache[id] end
		local root = loadAssetObject(id)
		local list = {}
		if root then
			if root:IsA("Animation") then table.insert(list, root) end
			for _, d in ipairs(root:GetDescendants()) do
				if d:IsA("Animation") then table.insert(list, d) end
			end
		end
		if #list > 0 then A.animCache[id] = list end
		return list
	end

	local function weightOf(anim)
		local w = anim:FindFirstChild("Weight")
		if w and w:IsA("NumberValue") then return w.Value end
		return 1
	end

	local function pick(list)
		local total = 0
		for _, a in ipairs(list) do total = total + weightOf(a) end
		local r = math.random() * total
		for _, a in ipairs(list) do
			r = r - weightOf(a)
			if r <= 0 then return a end
		end
		return list[#list]
	end

	local ctrl = nil

	local function stopCtrl(reenable)
		if not ctrl then return end
		if ctrl.conn then ctrl.conn:Disconnect() end
		for _, t in pairs(ctrl.tracks) do
			pcall(function() t:Stop(0.1) end)
			pcall(function() t:Destroy() end)
		end
		if reenable and ctrl.animate and ctrl.animate.Parent then set(ctrl.animate, "Disabled", false) end
		ctrl = nil
	end

	local function listFor(k, name)
		if k.broken[name] then return k.base[name] end
		return k.sets[name]
	end

	-- animasi yang tidak bisa dimuat/dimainkan diganti animasi bawaan game, jadi karakter tidak pernah macet di pose kaku
	local function markBroken(k, name)
		if k.broken[name] then return end
		if not (k.base[name] and #k.base[name] > 0) then return end
		k.broken[name] = true
		k.name, k.cur, k.watch = nil, nil, nil
		UI:notify("Animation '" .. name .. "' could not be played, using the game's default", "info")
	end

	-- memilih animasi berdasarkan keadaan Humanoid, seperti script Animate bawaan
	local function stepCtrl()
		local k = ctrl
		if not k or not k.root.Parent then return end
		local h, root = k.hum, k.root
		local st = h:GetState()
		if st == Enum.HumanoidStateType.Dead then return end

		local w = k.watch
		if w and os.clock() - w.since > 2.5 then
			k.watch = nil
			if w.track.Length == 0 and k.name == w.name then
				markBroken(k, w.name)
				return
			end
		end

		local v = root.AssemblyLinearVelocity
		local speed = Vector3.new(v.X, 0, v.Z).Magnitude

		local name
		if st == Enum.HumanoidStateType.Climbing then
			name = "Climb"
		elseif st == Enum.HumanoidStateType.Swimming then
			name = speed > 1 and "Swim" or "SwimIdle"
		elseif st == Enum.HumanoidStateType.Jumping then
			name = "Jump"
		elseif st == Enum.HumanoidStateType.Freefall then
			k.freefallAt = k.freefallAt or os.clock()
			name = (os.clock() - k.freefallAt > 0.25) and "Fall" or (k.name or "Idle")
		elseif st == Enum.HumanoidStateType.Seated then
			name = "Sit"
		elseif speed > 0.75 then
			local run = listFor(k, "Run")
			name = (speed > 22 and run and #run > 0) and "Run" or "Walk"
		else
			name = "Idle"
		end
		if st ~= Enum.HumanoidStateType.Freefall then k.freefallAt = nil end

		local list = listFor(k, name)
		if not list or #list == 0 then
			name, list = "Idle", listFor(k, "Idle")
			if not list or #list == 0 then return end
		end

		if k.name ~= name then
			if k.cur then pcall(function() k.cur:Stop(0.2) end) end
			k.name, k.cur = name, nil
			local anim = pick(list)
			local track = k.tracks[anim]
			if not track then
				local ok, t = pcall(function() return k.animator:LoadAnimation(anim) end)
				if not ok or not t then
					markBroken(k, name)
					return
				end
				track = t
				local resting = (name == "Idle" or name == "SwimIdle" or name == "Sit")
				pcall(function()
					track.Priority = resting and Enum.AnimationPriority.Idle or Enum.AnimationPriority.Movement
					track.Looped = (name ~= "Jump")
				end)
				k.tracks[anim] = track
			end
			pcall(function() track:Play(0.2) end)
			k.cur = track
			k.watch = {track = track, name = name, since = os.clock()}
		end

		if k.cur then
			if name == "Walk" or name == "Run" then
				pcall(function() k.cur:AdjustSpeed(math.max(speed / 16, 0.3)) end)
			elseif name == "Climb" then
				pcall(function() k.cur:AdjustSpeed(v.Y / 5) end)
			end
		end
	end

	-- ambil alih animasi dari script Animate: animasi bawaan game disalin jadi dasar, lalu kategori tertentu diganti
	local function startCtrl()
		if ctrl then return ctrl end
		local c, h = A.character(), A.humanoid()
		local animate = c and c:FindFirstChild("Animate")
		local animator = h and h:FindFirstChildWhichIsA("Animator")
		local root = c and c:FindFirstChild("HumanoidRootPart")
		if not (animate and animator and root) then return nil end
		local base = {}
		for fname, cat in pairs(FOLDER_OF) do
			base[cat] = {}
			local folder = animate:FindFirstChild(fname)
			if folder then
				for _, ch in ipairs(folder:GetChildren()) do
					if ch:IsA("Animation") then table.insert(base[cat], ch:Clone()) end
				end
			end
		end
		local sets = {}
		for cat, list in pairs(base) do sets[cat] = list end
		set(animate, "Disabled", true)
		for _, t in ipairs(animator:GetPlayingAnimationTracks()) do
			if not isAction(t.Priority) then pcall(function() t:Stop(0.1) end) end
		end
		ctrl = {animate = animate, animator = animator, hum = h, root = root, base = base, sets = sets, tracks = {}, broken = {}}
		ctrl.conn = RunService.Heartbeat:Connect(stepCtrl)
		return ctrl
	end

	-- ganti satu kategori dengan animasi dari asset id
	function A.applyCategory(cat, id)
		local c = A.character()
		if not (c and c:FindFirstChild("Animate")) then
			return false, "this game does not use the default Animate script"
		end
		local list = A.loadAnimations(id)
		if #list == 0 then return false, "could not load that animation" end
		local k = startCtrl()
		if not k then return false, "no character" end
		k.broken[cat] = nil
		if cat == "Swim" then
			local swim, idle = {}, {}
			for _, a in ipairs(list) do
				table.insert(a.Name:lower():find("idle") and idle or swim, a:Clone())
			end
			if #swim > 0 then k.sets.Swim = swim; k.broken.Swim = nil end
			if #idle > 0 then k.sets.SwimIdle = idle; k.broken.SwimIdle = nil end
		else
			local items = {}
			for _, a in ipairs(list) do table.insert(items, a:Clone()) end
			k.sets[cat] = items
		end
		if k.cur then pcall(function() k.cur:Stop(0.2) end) end
		k.name, k.cur, k.watch = nil, nil, nil -- pilih ulang di langkah berikutnya
		return true
	end

	local function restoreAnimations() stopCtrl(true) end
	A.resetAnimations = restoreAnimations
	A.dropAnimations = function() stopCtrl(false) end

	-- salin animasi langsung dari script Animate milik pemain yang disalin
	local function applyFromAnimate(src)
		local applied = 0
		for fname, cat in pairs(FOLDER_OF) do
			local folder = src:FindFirstChild(fname)
			if folder then
				local items = {}
				for _, ch in ipairs(folder:GetChildren()) do
					if ch:IsA("Animation") and ch.AnimationId ~= "" then table.insert(items, ch:Clone()) end
				end
				if #items > 0 then
					local k = startCtrl()
					if not k then return applied end
					k.sets[cat] = items
					k.broken[cat] = nil
					applied = applied + 1
				end
			end
		end
		local k = ctrl
		if k then
			if k.cur then pcall(function() k.cur:Stop(0.2) end) end
			k.name, k.cur, k.watch = nil, nil, nil
		end
		return applied
	end

	local function applyAnimations(desc, src)
		local c = A.character()
		if not (c and c:FindFirstChild("Animate")) then return false, "this game has no default Animate script" end
		restoreAnimations() -- mulai dari animasi bawaan game, lalu terapkan milik avatar yang disalin
		if src and src.Parent then
			local n = applyFromAnimate(src)
			if n > 0 then return true end
		end
		local anyId, applied = false, 0
		for field, cat in pairs(DESC_ANIM) do
			local okv, id = pcall(function() return desc[field] end)
			if okv and type(id) == "number" and id > 0 then
				anyId = true
				if A.applyCategory(cat, id) then applied = applied + 1 end
			end
		end
		if applied > 0 then return true end
		if not anyId then return false, "the copied avatar uses the default animations" end
		return false, "the animations could not be loaded"
	end

	-- ===== overlay avatar (rig aslimu tidak pernah dihapus) =====
	local overlay, overlayDriver, camOrig
	local hidden = {}
	local hairHidden = {}

	local function hide(inst)
		if hidden[inst] then return end
		if inst:IsA("BasePart") or inst:IsA("Decal") or inst:IsA("Texture") then
			hidden[inst] = inst.Transparency
			inst.Transparency = 1
		end
	end

	local function clearOverlay()
		if overlayDriver then overlayDriver:Disconnect(); overlayDriver = nil end
		if camOrig then -- kembalikan tinggi kamera
			local hh = A.humanoid()
			if hh then set(hh, "CameraOffset", camOrig) end
			camOrig = nil
		end
		if overlay then
			pcall(function() overlay:Destroy() end)
			overlay = nil
		end
		for inst, t in pairs(hidden) do
			if inst.Parent then set(inst, "Transparency", t) end
		end
		table.clear(hidden)
	end

	-- ===== aksesori buatan user: dilas ke bagian badan dan diskalakan sesuai proporsi avatar =====
	local function bodyPart(name)
		local c = A.character()
		local p = (overlay and overlay:FindFirstChild(name)) or (c and c:FindFirstChild(name))
		return (p and p:IsA("BasePart")) and p or nil
	end

	-- faktor skala (kepala, badan) dari deskripsi yang sedang dipakai
	function A.scales()
		local d = A.desc
		if not d then return 1, 1 end
		local function g(field)
			local ok, v = pcall(function() return d[field] end)
			if ok and type(v) == "number" and v > 0 then return v end
			return 1
		end
		return g("HeadScale"), (g("HeightScale") + g("WidthScale") + g("DepthScale")) / 3
	end

	local function scaleAccessory(acc, f)
		for _, d in ipairs(acc:GetDescendants()) do
			if d:IsA("BasePart") then
				local o = d:GetAttribute("XXG_Size") or d.Size
				d:SetAttribute("XXG_Size", o)
				d.Size = o * f
			elseif d:IsA("SpecialMesh") then
				local o = d:GetAttribute("XXG_Scale") or d.Scale
				d:SetAttribute("XXG_Scale", o)
				d.Scale = o * f
			elseif d:IsA("Attachment") then
				local o = d:GetAttribute("XXG_Pos") or d.Position
				d:SetAttribute("XXG_Pos", o)
				d.Position = o * f
			end
		end
	end

	function A.attach(acc)
		local c = A.character()
		local handle = acc:FindFirstChild("Handle")
		if not (c and handle) then return false end

		local part0, bodyAtt, joint
		for _, d in ipairs(handle:GetChildren()) do
			if d:IsA("JointInstance") and d.Part0 then
				local p = bodyPart(d.Part0.Name)
				if p then part0, joint = p, d end
				break
			end
		end
		local hAtt = handle:FindFirstChildOfClass("Attachment")
		if not part0 and hAtt then
			for _, container in ipairs({overlay, c}) do
				if container then
					for _, p in ipairs(container:GetChildren()) do
						if p:IsA("BasePart") then
							local a = p:FindFirstChild(hAtt.Name)
							if a and a:IsA("Attachment") then
								part0, bodyAtt = p, a
								break
							end
						end
					end
				end
				if part0 then break end
			end
		end
		if not part0 then
			local layered = handle:FindFirstChildOfClass("WrapLayer") ~= nil
			part0 = (layered and (bodyPart("LowerTorso") or bodyPart("Torso"))) or bodyPart("Head") or bodyPart("HumanoidRootPart")
		end
		if not part0 then return false end

		local c0, c1
		if joint then
			c0, c1 = joint.C0, joint.C1
		else
			local headF, bodyF = A.scales()
			scaleAccessory(acc, part0.Name == "Head" and headF or bodyF) -- ikut proporsi avatar
			if bodyAtt and hAtt then
				c0, c1 = bodyAtt.CFrame, hAtt.CFrame
			else
				c0, c1 = CFrame.new(), CFrame.new()
			end
		end

		for _, d in ipairs(handle:GetChildren()) do
			if d:IsA("Weld") or d:IsA("Motor6D") or d:IsA("WeldConstraint") then d:Destroy() end
		end
		for _, d in ipairs(acc:GetDescendants()) do
			if d:IsA("BasePart") then d.Anchored = false end
		end
		handle.CanCollide = false
		handle.Massless = true
		handle.Transparency = 0
		acc:SetAttribute("XXG_Added", true)
		acc.Parent = c
		handle.CFrame = part0.CFrame * c0 * c1:Inverse()
		local w = Instance.new("Weld")
		w.Name = "AccessoryWeld"
		w.Part0, w.Part1, w.C0, w.C1 = part0, handle, c0, c1
		w.Parent = handle
		return true
	end

	local function defaultHairs()
		local out, c = {}, A.character()
		for _, container in ipairs({c, overlay}) do
			if container then
				for _, acc in ipairs(container:GetChildren()) do
					if acc:IsA("Accessory") and not acc:GetAttribute("XXG_Added") then
						local isHair = false
						pcall(function() isHair = acc.AccessoryType == Enum.AccessoryType.Hair end)
						if isHair then table.insert(out, acc) end
					end
				end
			end
		end
		return out
	end

	local function hasAddedHair()
		for _, e in ipairs(A.added) do
			if e.hair then return true end
		end
		return false
	end

	function A.hideDefaultHair()
		for _, acc in ipairs(defaultHairs()) do
			for _, d in ipairs(acc:GetDescendants()) do
				if d:IsA("BasePart") and hairHidden[d] == nil then
					hairHidden[d] = d.Transparency
					d.Transparency = 1
				end
			end
		end
	end

	function A.restoreHair()
		for d, t in pairs(hairHidden) do
			if d.Parent then set(d, "Transparency", t) end
		end
		table.clear(hairHidden)
	end

	function A.clearAdded()
		for _, e in ipairs(A.added) do
			pcall(function() e.inst:Destroy() end)
		end
		table.clear(A.added)
		A.restoreHair()
	end

	function A.clear()
		A.clearAdded()
		clearOverlay()
		restoreAnimations()
		A.changed()
	end

	local function feetOffset(hum, r)
		if hum.RigType == Enum.HumanoidRigType.R6 then return 3 end
		return hum.HipHeight + r.Size.Y / 2
	end

	-- posisi bagian relatif ke root saat pose diam (lewat rantai sendi, tanpa animasi)
	local function restPos(part, root)
		local chain, p = {}, part
		for _ = 1, 20 do
			if p == root then break end
			local joint
			for _, j in ipairs(p:GetJoints()) do
				if j:IsA("Motor6D") and j.Part1 == p then joint = j; break end
			end
			if not joint or not joint.Part0 then return nil end
			table.insert(chain, joint)
			p = joint.Part0
		end
		if p ~= root then return nil end
		local cf = CFrame.new()
		for i = #chain, 1, -1 do cf = cf * chain[i].C0 * chain[i].C1:Inverse() end
		return cf
	end

	-- samakan tinggi kaki dan tinggi kamera dengan model. Dipanggil berulang karena ukuran mesh baru final setelah selesai dimuat
	local function adjustOverlay(model, weld, mroot)
		local c, h = A.character(), A.humanoid()
		local root = c and c:FindFirstChild("HumanoidRootPart")
		local mh = model:FindFirstChildWhichIsA("Humanoid")
		if not (c and h and root and mroot.Parent and weld.Parent) then return end
		local ourFeet, theirFeet = feetOffset(h, root), feetOffset(mh or h, mroot)
		weld.C0 = CFrame.new(0, theirFeet - ourFeet, 0)
		local ourHead, theirHead = c:FindFirstChild("Head"), model:FindFirstChild("Head")
		local ourRest = ourHead and restPos(ourHead, root)
		local theirRest = theirHead and restPos(theirHead, mroot)
		if ourRest and theirRest then
			camOrig = camOrig or h.CameraOffset
			local diff = (theirFeet + theirRest.Position.Y) - (ourFeet + ourRest.Position.Y)
			set(h, "CameraOffset", camOrig + Vector3.new(0, diff, 0))
		end
	end

	local function show(model)
		local c, h = A.character(), A.humanoid()
		local root = c and c:FindFirstChild("HumanoidRootPart")
		local mroot = model:FindFirstChild("HumanoidRootPart")
		if not (root and h and mroot) then return false, "avatar model is incomplete" end
		clearOverlay()

		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") then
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

		local dy = feetOffset(mh or h, mroot) - feetOffset(h, root)
		mroot.CFrame = root.CFrame * CFrame.new(0, dy, 0)
		local w = Instance.new("Weld")
		w.Name = "XXG_Weld"
		w.Part0, w.Part1 = root, mroot
		w.C0, w.C1 = CFrame.new(0, dy, 0), CFrame.new()
		w.Parent = mroot

		for _, p in ipairs(c:GetChildren()) do
			if p:IsA("BasePart") and p ~= root then
				hide(p)
				for _, d in ipairs(p:GetChildren()) do
					if d:IsA("Decal") or d:IsA("Texture") then hide(d) end
				end
			elseif p:IsA("Accessory") and not p:GetAttribute("XXG_Added") then
				for _, d in ipairs(p:GetDescendants()) do
					if d:IsA("BasePart") then hide(d) end
				end
			end
		end

		model.Name = "XXG_Avatar"
		model.Parent = c
		overlay = model
		overlayDriver = makeDriver(c, model)

		adjustOverlay(model, w, mroot)
		task.spawn(function() -- koreksi ulang selama 5 detik pertama, saat mesh dan skala model masih menyesuaikan
			for _ = 1, 10 do
				task.wait(0.5)
				if overlay ~= model then return end
				adjustOverlay(model, w, mroot)
			end
		end)
		return true
	end

	local function reattachAdded()
		for i = #A.added, 1, -1 do
			local e = A.added[i]
			if e.inst and e.inst.Parent then
				A.attach(e.inst)
			else
				table.remove(A.added, i)
			end
		end
		if hasAddedHair() then A.hideDefaultHair() end
	end

	local function buildInner(desc, withAnim, srcAnimate)
		local h = A.humanoid()
		if not (h and desc) then return false, "no character" end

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

		local okM, why = show(model)
		if not okM then
			pcall(function() model:Destroy() end)
			return false, why
		end
		reattachAdded()

		if withAnim then
			task.spawn(function()
				local okA, changed, why = pcall(applyAnimations, desc, srcAnimate)
				if okA and changed then
					UI:notify("Animations copied", "success")
				else
					UI:notify("Animations: " .. tostring(okA and why or changed), "info")
				end
			end)
		end
		return true
	end

	function A.build(desc, withAnim, srcAnimate)
		local ok, a, b = pcall(buildInner, desc, withAnim, srcAnimate)
		if not ok then return false, A.short(a) end
		if a then A.changed() end
		return a, b
	end

	function A.reset()
		A.clear()
		if A.original then A.desc = A.original:Clone() end
		A.changed()
		return true
	end

	-- ===== pratinjau: klon avatar terkini (termasuk overlay & item) untuk ViewportFrame =====
	function A.cloneRig()
		local c = A.character()
		if not c then return nil end
		local was = c.Archivable
		c.Archivable = true
		local ok, clone = pcall(function() return c:Clone() end)
		c.Archivable = was
		if not ok or not clone then return nil end
		for _, d in ipairs(clone:GetDescendants()) do
			if d:IsA("LuaSourceContainer") or d:IsA("Sound") then d:Destroy() end
		end
		local root = clone:FindFirstChild("HumanoidRootPart")
		if root then root.Anchored = true end
		clone:PivotTo(CFrame.new(0, 0, 0))
		local ov = clone:FindFirstChild("XXG_Avatar")
		return clone, ov and makeDriver(clone, ov) or nil
	end

	-- siapkan viewport dengan klon avatar terbaru; mengembalikan Animator-nya
	-- siapkan viewport dengan klon avatar terbaru. Klon dipakai ulang selama avatar tidak berubah, jadi klik berikutnya langsung main
	function A.preparePreview(vp, force)
		if not force and vp:Model() and vp._ver == A.version and vp._animator and vp._animator.Parent then
			return vp._animator, false
		end
		vp:Clear()
		local rig, driver = A.cloneRig()
		if not rig then
			vp:SetStatus("No character to preview")
			return nil
		end
		vp._driver = driver
		vp:SetStatus("")
		vp:SetModel(rig)
		local hum = rig:FindFirstChildWhichIsA("Humanoid")
		if not hum then return nil end
		local animator = hum:FindFirstChildWhichIsA("Animator") or Instance.new("Animator", hum)
		vp._ver, vp._animator = A.version, animator
		return animator, true
	end

	-- langsung memutar animasi di viewport. Kalau animasinya masih diunduh, mulai begitu siap; kalau tidak bergerak, klon dibuat ulang sekali
	function A.playPreview(vp, anim, priority, alive)
		local function start(force)
			local animator, fresh = A.preparePreview(vp, force)
			if not animator then return nil end
			if fresh then task.wait(0.1) end
			for _, t in ipairs(animator:GetPlayingAnimationTracks()) do pcall(function() t:Stop(0) end) end
			local ok, track = pcall(function() return animator:LoadAnimation(anim) end)
			if not ok or not track then return nil end
			pcall(function()
				track.Looped = true
				if priority then track.Priority = priority end
			end)
			track:Play(0)
			return track
		end

		local track = start(false)
		if not track then return false end
		local t0, rebuilt = os.clock(), false
		while os.clock() - t0 < 10 do
			task.wait(0.1)
			if alive and not alive() then return false end
			if track.Length == 0 then
				vp:SetStatus("Downloading animation...")
			else
				if not track.IsPlaying then pcall(function() track:Play(0) end) end
				if track.IsPlaying and track.TimePosition > 0.03 then return true end
				if not rebuilt and os.clock() - t0 > 3 then
					rebuilt = true
					track = start(true) or track
				end
			end
		end
		return false
	end

	-- ===== memasang item =====
	local ACCESSORY_TYPES = {
		[8] = true, [41] = true, [42] = true, [43] = true, [44] = true, [45] = true, [46] = true, [47] = true,
		[64] = true, [65] = true, [66] = true, [67] = true, [68] = true, [69] = true, [70] = true, [71] = true,
		[72] = true, [76] = true, [77] = true,
	}
	local DESC_FIELDS = {
		[2] = "GraphicTShirt", [11] = "Shirt", [12] = "Pants", [18] = "Face",
		[17] = "Head", [79] = "Head", [27] = "Torso", [28] = "RightArm", [29] = "LeftArm", [30] = "LeftLeg", [31] = "RightLeg",
	}
	local OUTFIT_FIELDS = {
		"Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg", "Face", "Shirt", "Pants", "GraphicTShirt",
		"HeightScale", "WidthScale", "DepthScale", "HeadScale", "ProportionScale", "BodyTypeScale",
	}
	local FIELD_ORDER = {"Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg", "Face", "Shirt", "Pants", "GraphicTShirt"}
	local FIELD_LABEL = {
		Head = "Head", Torso = "Torso", LeftArm = "Left Arm", RightArm = "Right Arm", LeftLeg = "Left Leg",
		RightLeg = "Right Leg", Face = "Face", Shirt = "Shirt", Pants = "Pants", GraphicTShirt = "T-Shirt",
	}

	-- daftar item, tiap item hanya sekali (duplikat id digabung)
	function A.entries()
		local list, seen, d = {}, {}, A.desc
		local function push(e)
			if seen[e.id] then return end
			seen[e.id] = true
			table.insert(list, e)
		end
		if d then
			for _, f in ipairs(FIELD_ORDER) do
				local id = d[f]
				if type(id) == "number" and id > 0 then push({kind = "field", field = f, id = id, label = FIELD_LABEL[f]}) end
			end
			local ok, accs = pcall(function() return d:GetAccessories(true) end)
			if ok and type(accs) == "table" then
				for _, a in ipairs(accs) do
					if type(a.AssetId) == "number" and a.AssetId > 0 then
						local label = tostring(a.AccessoryType):gsub("^Enum%.AccessoryType%.", "")
						push({kind = "desc_acc", id = a.AssetId, label = label})
					end
				end
			end
		end
		for _, e in ipairs(A.added) do
			push({kind = "added", id = e.id, entry = e, label = e.hair and "Hair (custom)" or "Custom accessory"})
		end
		return list
	end

	function A.isEquipped(id)
		for _, e in ipairs(A.entries()) do
			if e.id == id then return true end
		end
		return false
	end

	function A.addAccessory(id, info)
		local obj = loadAssetObject(id)
		if not obj then return false, "failed to load item" end
		local acc = obj:IsA("Accessory") and obj or obj:FindFirstChildWhichIsA("Accessory", true)
		if not acc then
			pcall(function() obj:Destroy() end)
			return false, "this item is not an accessory"
		end
		acc.Parent = nil
		if acc ~= obj then pcall(function() obj:Destroy() end) end

		local isHair = false
		pcall(function() isHair = acc.AccessoryType == Enum.AccessoryType.Hair end)
		if isHair then -- rambut baru menggantikan rambut buatan user sebelumnya
			for i = #A.added, 1, -1 do
				if A.added[i].hair then
					pcall(function() A.added[i].inst:Destroy() end)
					table.remove(A.added, i)
				end
			end
		end
		if not A.attach(acc) then
			pcall(function() acc:Destroy() end)
			return false, "could not attach the item"
		end
		table.insert(A.added, {id = id, name = (info and info.Name) or tostring(id), inst = acc, hair = isHair})
		if isHair then A.hideDefaultHair() end
		A.changed()
		return true
	end

	function A.equipBundle(id)
		if not A.desc then return false, "avatar not loaded yet" end
		local details = A.bundleDetails(id)
		if not details then return false, "item not found" end
		local rebuild = false
		for _, item in ipairs(details.Items or {}) do
			if item.Type == "UserOutfit" then
				local okO, od = pcall(function() return Players:GetHumanoidDescriptionFromOutfitId(item.Id) end)
				if okO and od then
					for _, f in ipairs(OUTFIT_FIELDS) do
						pcall(function() A.desc[f] = od[f] end) -- termasuk skala badan bundle
					end
					rebuild = true
				end
			elseif item.Type == "Asset" then
				local info = A.info(item.Id)
				local t = info and info.AssetTypeId
				if t and DESC_FIELDS[t] then
					A.desc[DESC_FIELDS[t]] = item.Id
					rebuild = true
				elseif t and ACCESSORY_TYPES[t] and not A.isEquipped(item.Id) then
					A.addAccessory(item.Id, info)
				end
			end
		end
		if rebuild then return A.build(A.desc) end
		A.changed()
		return true
	end

	function A.equipById(id)
		if A.isEquipped(id) then return false, "already equipped" end
		local info = A.info(id)
		if not info or not info.AssetTypeId then return A.equipBundle(id) end
		local t = info.AssetTypeId
		if DESC_FIELDS[t] then
			if not A.desc then return false, "avatar not loaded yet" end
			A.desc[DESC_FIELDS[t]] = id
			return A.build(A.desc)
		end
		if ACCESSORY_TYPES[t] then return A.addAccessory(id, info) end
		return false, "unsupported item type (" .. tostring(t) .. ")"
	end

	function A.removeEntry(e)
		if e.kind == "added" then
			for i, a in ipairs(A.added) do
				if a == e.entry then
					pcall(function() a.inst:Destroy() end)
					table.remove(A.added, i)
					if a.hair then A.restoreHair() end
					break
				end
			end
			A.changed()
			return true
		end
		local d = A.desc
		if not d then return false, "avatar not loaded yet" end
		if e.kind == "field" then
			d[e.field] = 0
		elseif e.kind == "desc_acc" then
			local ok, list = pcall(function() return d:GetAccessories(true) end)
			if ok then
				for i = #list, 1, -1 do
					if list[i].AssetId == e.id then table.remove(list, i) end
				end
				pcall(function() d:SetAccessories(list, true) end)
			end
		end
		return A.build(d)
	end

	function A.removeAll()
		A.clearAdded()
		local d = A.desc
		if d then
			for _, f in ipairs(FIELD_ORDER) do d[f] = 0 end
			pcall(function() d:SetAccessories({}, true) end)
			return A.build(d)
		end
		A.changed()
		return true
	end

	function A.removeAddedAccessories()
		local n = 0
		for i = #A.added, 1, -1 do
			local a = A.added[i]
			if not a.hair then
				pcall(function() a.inst:Destroy() end)
				table.remove(A.added, i)
				n = n + 1
			end
		end
		if n > 0 then A.changed() end
		return n
	end

	-- karakter mati/dihapus (mis. Reset Character dari Roblox): bersihkan overlay & item supaya tidak tertinggal sebagai objek di map
	local diedConn
	local function watchDeath(char)
		if diedConn then diedConn:Disconnect(); diedConn = nil end
		local hum = char and char:FindFirstChildWhichIsA("Humanoid")
		if hum then diedConn = hum.Died:Connect(function() A.reset() end) end
	end
	watchDeath(LocalPlayer.Character)
	local removingConn = LocalPlayer.CharacterRemoving:Connect(function() A.reset() end)

	local charConn = LocalPlayer.CharacterAdded:Connect(function(char)
		if overlayDriver then overlayDriver:Disconnect(); overlayDriver = nil end
		camOrig = nil
		overlay = nil
		A.dropAnimations()
		table.clear(hidden)
		table.clear(hairHidden)
		table.clear(A.added)
		A.changed()
		task.spawn(function()
			char:WaitForChild("Humanoid", 10)
			watchDeath(char)
		end)
	end)

	ctx.modules["avatar.core"] = {
		shutdown = function()
			A.clear()
			charConn:Disconnect()
			removingConn:Disconnect()
			if diedConn then diedConn:Disconnect() end
		end,
	}
end}