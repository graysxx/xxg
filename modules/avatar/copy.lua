return {order = 10, build = function(ctx, tab)
	local UI, A = ctx.UI, ctx.avatar
	local Players = game:GetService("Players")
	local busy = false
	local ANIM_FIELDS = {"IdleAnimation", "WalkAnimation", "RunAnimation", "JumpAnimation", "FallAnimation", "ClimbAnimation", "SwimAnimation"}

	local function findInServer(name)
		local low = name:lower()
		for _, p in ipairs(Players:GetPlayers()) do
			if p.Name:lower() == low or p.DisplayName:lower() == low then return p end
		end
		return nil
	end

	local function hasAnimations(d)
		for _, f in ipairs(ANIM_FIELDS) do
			local ok, v = pcall(function() return d[f] end)
			if ok and type(v) == "number" and v > 0 then return true end
		end
		return false
	end

	local function copyFrom(text)
		local name = tostring(text):gsub("[^%w_]", "")
		if name == "" then
			UI:notify("Enter a username", "error")
			return
		end
		if busy then
			UI:notify("Still loading the previous avatar...", "info")
			return
		end
		busy = true
		UI:notify("Loading avatar...", "info")

		task.spawn(function()
			local ok, err = pcall(function()
				local desc, userId, srcAnimate
				-- pemain yang ada di server: pakai tampilan yang sedang dipakainya sekarang
				local p = findInServer(name)
				if p then
					userId = p.UserId
					local char = p.Character
					local h = char and char:FindFirstChildWhichIsA("Humanoid")
					if h then
						local okD, d = pcall(function() return h:GetAppliedDescription() end)
						if okD and d then desc = d end
					end
					-- script Animate pemain itu berisi animasi yang benar-benar dia pakai (idle, jalan, lari, loncat, dll.)
					srcAnimate = char and char:FindFirstChild("Animate")
				end
				if not userId then
					local okId, id = pcall(function() return Players:GetUserIdFromNameAsync(name) end)
					if not okId then error("Player not found") end
					userId = id
				end
				local account
				local function accountDesc()
					if account == nil then
						local okA, d = pcall(function() return Players:GetHumanoidDescriptionFromUserId(userId) end)
						account = (okA and d) or false
					end
					return account or nil
				end
				if not desc then desc = accountDesc() end
				if not desc then error("Failed to load avatar") end
				-- deskripsi yang sedang dipakai sering tidak memuat animasi: ambil dari avatar akunnya
				if not hasAnimations(desc) then
					local ad = accountDesc()
					if ad then
						for _, f in ipairs(ANIM_FIELDS) do pcall(function() desc[f] = ad[f] end) end
					end
				end
				A.clearAdded()
				A.desc = desc
				local okB, why = A.build(desc, true, srcAnimate)
				if not okB then error(tostring(why)) end
			end)
			busy = false
			if ok then
				UI:notify("Avatar applied (only you see it)", "success")
			else
				UI:notify("Apply failed: " .. A.short(err), "error")
			end
		end)
	end

	local section = tab:addSection("Copy Avatar")
	local box = section:addTextBox("Username", "Enter username", function(text, enter)
		if enter then copyFrom(text) end -- Enter = langsung salin
	end)
	section:addButton("Apply Avatar", function() copyFrom(box:Get()) end)
	section:addLabel("Copies a player's full avatar: body, height and proportions, head, face, hair, accessories, layered and classic clothing, and animations. If the player is in this server, what they are wearing and playing right now is copied. Only you can see it.")
end}