return {order = 90, build = function(ctx, tab)
	local UI, A = ctx.UI, ctx.avatar
	local section = tab:addSection("Reset Avatar")

	section:addButton("Reset Avatar", function()
		A.reset()
		UI:notify("Avatar reset", "success")
	end)

	section:addButton("Fix Character", function()
		A.clear()
		A.fix()
		UI:notify("Character settings restored. Manual respawn works again", "success")
	end)

	section:addLabel("Reset removes the copied look and every item you added, and shows your own avatar again, without respawning. Fix Character also re-enables death and respawn if the character ever gets stuck.")
end}