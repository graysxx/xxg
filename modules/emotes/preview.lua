return {order = 5, build = function(ctx, tab)
	local UI, E, A = ctx.UI, ctx.emotes, ctx.avatar
	local section = tab:addSection("Emote Preview")
	local vp = section:addViewport(220)
	local info = section:addInfo("Selected", "None")
	local current, stamp, pending = nil, 0, 0

	-- klik emote di daftar = langsung diputar di pratinjau ini
	local function preview(id, name)
		current = {id = id, name = name}
		info:Set(tostring(name):sub(1, 24))
		stamp = stamp + 1
		local mine = stamp
		task.spawn(function()
			vp:SetStatus("Loading preview...")
			local animator = A.preparePreview(vp) -- klon avatarmu yang sekarang (termasuk item & overlay)
			if mine ~= stamp or not animator then return end
			local anim = Instance.new("Animation")
			anim.AnimationId = "rbxassetid://" .. id
			local ok, track = pcall(function() return animator:LoadAnimation(anim) end)
			if ok and track then
				pcall(function()
					track.Looped = true
					track.Priority = Enum.AnimationPriority.Action4
				end)
				track:Play()
				vp:SetStatus("")
			else
				vp:SetStatus("Could not preview this emote")
			end
		end)
	end
	E.onSelect = preview

	section:addButton("Play on My Avatar", function()
		if not current then
			UI:notify("Select an emote first", "error")
			return
		end
		local id, name = current.id, current.name
		task.spawn(function()
			if E.play(id, name) then
				UI:notify("Playing: " .. tostring(name):sub(1, 30), "success")
			end
		end)
	end)
	section:addLabel("Tap an emote to preview it right here on your current avatar. Play on My Avatar (or the ▶ on an emote) plays it on your real character.")

	-- pratinjau mengikuti perubahan avatar
	A.onChange(function()
		pending = pending + 1
		local mine = pending
		task.delay(1, function()
			if mine == pending and current then preview(current.id, current.name) end
		end)
	end)

	ctx.modules["emotes.preview"] = {shutdown = function() vp:Clear() end}
end}