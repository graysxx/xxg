return {order = 0, page = false, build = function(ctx)
	local UI = ctx.UI
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local HttpService = game:GetService("HttpService")
	local ContentProvider = game:GetService("ContentProvider")
	local LocalPlayer = Players.LocalPlayer

	local E = {opts = {keepMoving = false, loopEmote = false, speed = 1}, favList = {}}
	ctx.emotes = E
	local activeTrack, stopped, lastPos, armed = nil, true, 0, true
	local current, trackDirect = nil, false -- emote yang sedang aktif, dan apakah track-nya milik kita
	local painters = {} -- [id] = {fungsi paint bintang}

	local function humanoid()
		local c = LocalPlayer.Character
		return c and c:FindFirstChildWhichIsA("Humanoid")
	end
	local function animatorOf(h) return h and h:FindFirstChildWhichIsA("Animator") end
	function E.humanoid() return humanoid() end
	function E.thumb(id) return "rbxthumb://type=Asset&id=" .. tostring(id) .. "&w=150&h=150" end

	-- ===== favorit (tersimpan di file) =====
	local FAV_DIR = (ctx.Cfg and ctx.Cfg.ConfigFolder) or "ProjectControlPanel"
	local FAV_FILE = FAV_DIR .. "/emote-favorites.json"

	if isfile and readfile then
		local ok, data = pcall(function()
			if isfile(FAV_FILE) then return HttpService:JSONDecode(readfile(FAV_FILE)) end
		end)
		if ok and type(data) == "table" then
			for _, e in ipairs(data) do
				if type(e) == "table" and tonumber(e.id) then
					table.insert(E.favList, {id = tonumber(e.id), name = tostring(e.name or e.id)})
				end
			end
		end
	end

	local function saveFavs()
		if not writefile then return end
		pcall(function()
			if makefolder and isfolder and not isfolder(FAV_DIR) then makefolder(FAV_DIR) end
			writefile(FAV_FILE, HttpService:JSONEncode(E.favList))
		end)
	end

	function E.isFav(id)
		for _, f in ipairs(E.favList) do if f.id == id then return true end end
		return false
	end

	local function setFavorite(id, name, on)
		local idx
		for i, f in ipairs(E.favList) do
			if f.id == id then idx = i; break end
		end
		if on and not idx then
			table.insert(E.favList, {id = id, name = name})
		elseif not on and idx then
			table.remove(E.favList, idx)
		end
		saveFavs()
		local list = painters[id]
		if list then
			for i = #list, 1, -1 do
				if not list[i](on) then table.remove(list, i) end
			end
		end
		if E.refreshFavorites then task.defer(E.refreshFavorites) end
	end

	-- klik emote = pilih & pratinjau (E.onSelect); tombol ▶ = putar di karakter aslimu
	function E.select(id, name)
		E.selected = {id = id, name = name}
		if E.onSelect then task.spawn(E.onSelect, id, name) end
	end

	function E.addEntry(grid, id, name)
		local _, paint = grid:Add(E.thumb(id), name, function() E.select(id, name) end, {
			on = E.isFav(id),
			onToggle = function(state) setFavorite(id, name, state) end,
			play = function() E.play(id, name) end,
		})
		if paint then
			painters[id] = painters[id] or {}
			table.insert(painters[id], paint)
		end
	end

	-- ===== memutar emote =====
	local function isAction(p)
		return p == Enum.AnimationPriority.Action or p == Enum.AnimationPriority.Action2
			or p == Enum.AnimationPriority.Action3 or p == Enum.AnimationPriority.Action4
	end

	-- hanya berjalan atau mulai loncat yang menghentikan emote (jatuh biasa tidak)
	local function moving(h)
		return h.MoveDirection.Magnitude > 0.1 or h:GetState() == Enum.HumanoidStateType.Jumping
	end

	function E.stop()
		stopped = true
		current, trackDirect = nil, false
		if activeTrack then pcall(function() activeTrack:Stop(0.15) end); activeTrack = nil end
		local animator = animatorOf(humanoid())
		if animator then
			for _, t in ipairs(animator:GetPlayingAnimationTracks()) do
				if isAction(t.Priority) then pcall(function() t:Stop(0.15) end) end
			end
		end
	end

	function E.setLoop(v)
		if v and activeTrack then pcall(function() activeTrack.Looped = true end) end
	end

	-- kecepatan: nilai apa pun diterima (0 = beku di pose saat itu)
	function E.setSpeed(v)
		E.opts.speed = v
		if activeTrack then pcall(function() activeTrack:AdjustSpeed(v) end) end
	end

	-- cara utama: muat animasinya sendiri, jadi track-nya kita pegang dan bisa dimainkan saat berjalan
	local function playDirect(id)
		local animator = animatorOf(humanoid())
		if not animator then return nil end
		local anim = Instance.new("Animation")
		anim.AnimationId = "rbxassetid://" .. tostring(id)
		pcall(function() ContentProvider:PreloadAsync({anim}) end) -- tunggu animasinya selesai dimuat
		local ok, track = pcall(function() return animator:LoadAnimation(anim) end)
		if not ok or not track then return nil end
		pcall(function()
			track.Priority = Enum.AnimationPriority.Action4 -- di atas animasi jalan
			if E.opts.loopEmote then track.Looped = true end
		end)
		track:Play(0.15)
		local t0 = os.clock()
		while track.Length == 0 and os.clock() - t0 < 5 do task.wait(0.05) end
		if track.Length == 0 then
			pcall(function() track:Stop() end)
			return nil
		end
		return track
	end

	-- cadangan: sistem emote bawaan Roblox (tidak bisa dipertahankan saat bergerak)
	local function playViaSystem(id, name)
		local h = humanoid()
		if not h then return nil end
		if name then
			local animator = animatorOf(h)
			local before = {}
			if animator then for _, t in ipairs(animator:GetPlayingAnimationTracks()) do before[t] = true end end
			local ok, played = pcall(function() return h:PlayEmote(name) end)
			if ok and played then
				task.wait(0.15)
				if animator then
					for _, t in ipairs(animator:GetPlayingAnimationTracks()) do
						if not before[t] then
							pcall(function()
								t.Priority = Enum.AnimationPriority.Action4
								if E.opts.loopEmote then t.Looped = true end
							end)
							return t
						end
					end
				end
				return true
			end
		end
		local ok, success, track = pcall(function() return h:PlayEmoteAndGetAnimTrackById(id) end)
		if ok and success then
			if track then
				pcall(function()
					track.Priority = Enum.AnimationPriority.Action4
					if E.opts.loopEmote then track.Looped = true end
				end)
				return track
			end
			return true
		end
		return nil
	end

	function E.play(id, name)
		local h = humanoid()
		if not h then
			UI:notify("No character", "error")
			return false
		end
		E.stop()
		local track = playDirect(id)
		local direct = track ~= nil
		if not track then track = playViaSystem(id, name) end
		if not track then
			UI:notify("Failed to play emote", "error")
			return false
		end
		if not direct and E.opts.keepMoving then
			UI:notify("This emote cannot be kept while moving", "info")
		end
		stopped = false
		trackDirect = direct
		current = {id = id, name = name}
		activeTrack = (typeof(track) == "Instance") and track or nil
		lastPos = 0
		armed = not moving(h) -- kalau dimulai saat sedang bergerak, emote jalan sampai kamu berhenti dulu sebentar
		if activeTrack then pcall(function() activeTrack:AdjustSpeed(E.opts.speed) end) end
		return true
	end

	-- toggle "Keep Emote While Moving"
	function E.setKeep(v)
		E.opts.keepMoving = v
		if not v then
			armed = true -- dimatikan di tengah emote: gerak berikutnya langsung menghentikannya
			return
		end
		-- dinyalakan di tengah emote yang track-nya bukan milik kita: ulang lewat track kita supaya tidak diputus saat bergerak
		if not stopped and current and not trackDirect then
			local id, name = current.id, current.name
			task.spawn(function() E.play(id, name) end)
		end
	end

	local keepConn = RunService.Heartbeat:Connect(function()
		if stopped or not activeTrack then return end

		-- opsi mati: bergerak atau loncat menghentikan emote
		local h = humanoid()
		if h and not E.opts.keepMoving then
			local busy = moving(h)
			if not armed then
				if not busy then armed = true end
			elseif busy then
				E.stop()
				return
			end
		end

		if activeTrack.IsPlaying then
			lastPos = activeTrack.TimePosition
			return
		end
		local finished = activeTrack.Length > 0 and lastPos >= activeTrack.Length - 0.2
		if finished and not E.opts.loopEmote then
			stopped, activeTrack = true, nil
		elseif E.opts.keepMoving then
			pcall(function() -- dihentikan game saat bergerak: lanjutkan lagi
				activeTrack.Priority = Enum.AnimationPriority.Action4
				if E.opts.loopEmote then activeTrack.Looped = true end
				activeTrack:Play(0.15)
				activeTrack:AdjustSpeed(E.opts.speed)
			end)
		else
			stopped, activeTrack = true, nil
		end
	end)
	local charConn = LocalPlayer.CharacterAdded:Connect(function()
		activeTrack, stopped, current, trackDirect = nil, true, nil, false
	end)

	ctx.modules["emotes.core"] = {
		shutdown = function()
			E.stop()
			keepConn:Disconnect()
			charConn:Disconnect()
		end,
	}
end}