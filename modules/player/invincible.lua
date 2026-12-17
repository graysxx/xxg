return {order = 48, build = function(ctx, tab)
	local P = ctx.player
	local RunService = game:GetService("RunService")
	local enabled = false

	local section = tab:addSection("Invincible")
	local toggle = section:addToggle("Enabled", false, function(v) enabled = v end)
	ctx.player.bind("Toggle Invincible", function() toggle:Set(not toggle:Get()) end)
	section:addLabel("Keeps your health full after each hit. It cannot stop damage that kills you in a single hit, or anything the game's server applies on its own. Turn it off before you respawn manually.")

	local conn = RunService.Heartbeat:Connect(function()
		if not enabled then return end
		local h = P.humanoid()
		if h and h.Health > 0 and h.Health < h.MaxHealth then
			pcall(function() h.Health = h.MaxHealth end)
		end
	end)

	ctx.modules["player.invincible"] = {
		shutdown = function()
			enabled = false
			conn:Disconnect()
		end,
	}
end}