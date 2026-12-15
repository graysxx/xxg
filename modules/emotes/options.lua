return {order = 10, build = function(ctx, tab)
	local E = ctx.emotes
	local section = tab:addSection("Emote Options")
	section:addToggle("Keep Emote While Moving", false, function(v)
		E.opts.keepMoving = v
		if not v then E.arm() end -- dimatikan di tengah emote: gerak berikutnya langsung menghentikannya
	end)
	section:addToggle("Loop Emote", false, function(v)
		E.opts.loopEmote = v
		E.setLoop(v)
	end)
	-- slider dibatasi 0-1000%, tapi angka yang diketik (klik dua kali slider) tidak dibatasi
	local speed = section:addSlider("Emote Speed", 100, 0, 1000, function(v) E.setSpeed(v / 100) end, "%", true)
	section:addButton("Reset Speed", function() speed:Set(100) end)
	section:addButton("Stop Emote", E.stop)
end}