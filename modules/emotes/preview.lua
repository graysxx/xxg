return {order = 5, page = false, build = function(ctx)
	local UI, E, A = ctx.UI, ctx.emotes, ctx.avatar
	local card = UI:sideCard()
	local vp = card.viewport
	local current, stamp, pending = nil, 0, 0

	-- klik emote = kartu preview muncul di samping menu dan langsung memutar emote itu
	local function preview(id, name)
		current = {id = id, name = name}
		stamp = stamp + 1
		local mine = stamp
		card:show({
			owner = "emote", title = tostring(name), mode = "viewport",
			onClose = function()
				current = nil
				stamp = stamp + 1
				vp:Clear()
			end,
			buttons = {{"Play on My Avatar", function()
				task.spawn(function()
					if E.play(id, name) then
						UI:notify("Playing: " .. tostring(name):sub(1, 30), "success")
					end
				end)
			end}},
		})
		task.spawn(function()
			vp:SetStatus("Loading preview...")
			local anim = Instance.new("Animation")
			anim.AnimationId = "rbxassetid://" .. id
			local ok = A.playPreview(vp, anim, Enum.AnimationPriority.Action4, function()
				return mine == stamp and card.owner == "emote"
			end)
			if mine ~= stamp then return end
			vp:SetStatus(ok and "" or "Preview could not animate. Use Play on My Avatar instead")
		end)
	end
	E.onSelect = preview

	-- pratinjau mengikuti perubahan avatar
	A.onChange(function()
		pending = pending + 1
		local mine = pending
		task.delay(1, function()
			if mine == pending and current and card.owner == "emote" then preview(current.id, current.name) end
		end)
	end)

	ctx.modules["emotes.preview"] = {shutdown = function() vp:Clear() end}
end}