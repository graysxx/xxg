return {order = 46, build = function(ctx, tab)
	local UI = ctx.UI
	local RunService = game:GetService("RunService")
	local LocalPlayer = game:GetService("Players").LocalPlayer
	local FAR = Vector3.new(-25.95, 84, 3537.55)
	local enabled, seat, saved = false, nil, nil

	-- ===== tampilan hantu: hanya terlihat olehmu (abu-abu, tembus pandang); tidak direplikasi ke pemain lain =====
	local GHOST_ALPHA, GHOST_COLOR = 0.55, Color3.fromRGB(150, 152, 160)
	local ghostParts, ghostDecals, origColor = {}, {}, {}
	local ghostConn, ghostChar
	local BIND = "XXG_Ghost"

	local function ghost(d)
		if d:IsA("BasePart") then
			if d.Name == "HumanoidRootPart" or origColor[d] ~= nil then return end
			origColor[d] = d.Color
			table.insert(ghostParts, d)
			pcall(function() d.Color = GHOST_COLOR end)
		elseif d:IsA("Decal") or d:IsA("Texture") then
			table.insert(ghostDecals, d)
		end
	end

	local function ghostOn()
		local c = LocalPlayer.Character
		if not c or ghostChar == c then return end
		ghostChar = c
		for _, d in ipairs(c:GetDescendants()) do ghost(d) end
		ghostConn = c.DescendantAdded:Connect(ghost) -- bagian baru (avatar disalin, item dipasang) ikut jadi hantu
		-- dipasang di akhir frame supaya tidak ditimpa kamera (kamera juga mengatur transparansi karakter)
		RunService:BindToRenderStep(BIND, Enum.RenderPriority.Last.Value, function()
			for _, p in ipairs(ghostParts) do
				if p.Parent then pcall(function() p.LocalTransparencyModifier = GHOST_ALPHA end) end
			end
			for _, d in ipairs(ghostDecals) do
				if d.Parent then pcall(function() d.LocalTransparencyModifier = GHOST_ALPHA end) end
			end
		end)
	end

	local function ghostOff()
		pcall(function() RunService:UnbindFromRenderStep(BIND) end)
		if ghostConn then ghostConn:Disconnect(); ghostConn = nil end
		for _, p in ipairs(ghostParts) do
			if p.Parent then
				pcall(function()
					p.Color = origColor[p]
					p.LocalTransparencyModifier = 0
				end)
			end
		end
		for _, d in ipairs(ghostDecals) do
			if d.Parent then pcall(function() d.LocalTransparencyModifier = 0 end) end
		end
		table.clear(ghostParts)
		table.clear(ghostDecals)
		table.clear(origColor)
		ghostChar = nil
	end

	-- ===== trik kursi tak terlihat: server mencatat karaktermu di lokasi jauh, di layarmu kamu tetap bermain normal =====
	local function stop()
		ghostOff()
		if seat then seat:Destroy(); seat = nil end
		local c = LocalPlayer.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		if root and saved then root.CFrame = saved end
		saved = nil
	end

	local function start()
		local c = LocalPlayer.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		local torso = c and (c:FindFirstChild("Torso") or c:FindFirstChild("UpperTorso"))
		if not (root and torso) then
			UI:notify("No character", "error")
			return false
		end
		saved = root.CFrame
		c:PivotTo(CFrame.new(FAR))
		task.wait(0.15)
		seat = Instance.new("Seat")
		seat.Name = "XXG_InvisSeat"
		seat.Anchored = false
		seat.CanCollide = false
		seat.Transparency = 1
		seat.Position = FAR
		seat.Parent = workspace
		local weld = Instance.new("Weld")
		weld.Part0, weld.Part1 = seat, torso
		weld.Parent = seat
		task.wait()
		seat.CFrame = saved
		ghostOn()
		return true
	end

	local section = tab:addSection("Invisible")
	local toggle
	toggle = section:addToggle("Enabled", false, function(v)
		if v then
			if not start() then
				toggle:Set(false)
				return
			end
		else
			stop()
		end
		enabled = v
	end)
	ctx.player.bind("Toggle Invisible", function() toggle:Set(not toggle:Get()) end)
	section:addLabel("Experimental: hides your character from other players. You still see yourself as a see-through gray ghost. Turn it off before respawning. It may not work in every game.")

	local charConn = LocalPlayer.CharacterAdded:Connect(function()
		if enabled then
			enabled = false
			if seat then seat:Destroy(); seat = nil end
			saved = nil
			ghostOff()
			toggle:Set(false)
		end
	end)

	ctx.modules["player.invisible"] = {
		shutdown = function()
			if enabled then stop() end
			enabled = false
			charConn:Disconnect()
		end,
	}
end}