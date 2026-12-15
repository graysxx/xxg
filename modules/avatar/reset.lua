return {order = 90, build = function(ctx, tab)
	local UI, A = ctx.UI, ctx.avatar
	local busy = false
	local section = tab:addSection("Reset Avatar")

	section:addButton("Reset Avatar", function()
		if busy then
			UI:notify("Still working, please wait", "info")
			return
		end
		busy = true
		UI:notify("Resetting avatar...", "info")
		local ok, why = A.reset()
		busy = false
		if ok then
			UI:notify("Avatar reset", "success")
		else
			UI:notify("Reset failed: " .. tostring(why), "error")
		end
	end)

	section:addButton("Fix Character", function()
		A.fix()
		busy = false
		UI:notify("Character settings restored. Manual respawn works again", "success")
	end)

	section:addLabel("Reset restores your original avatar in place, without respawning. Fix Character re-enables death and respawn if the character ever gets stuck.")
end}