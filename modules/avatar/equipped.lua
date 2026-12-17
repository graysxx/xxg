return {order = 40, build = function(ctx, tab)
	local UI, A = ctx.UI, ctx.avatar
	local section = tab:addSection("Equipped Items")
	local grid = section:addGrid(210)
	local selectedInfo = section:addInfo("Selected", "None")
	local selected, busy = nil, false

	local function render()
		grid:Clear()
		local list = A.entries()
		for _, e in ipairs(list) do
			local name = A.nameOf(e.id) or e.label or ("Item " .. e.id)
			grid:Add("rbxthumb://type=Asset&id=" .. e.id .. "&w=150&h=150", name, function()
				selected = e
				selectedInfo:Set(tostring(name):sub(1, 24))
				if A.previewItem then A.previewItem(e.id) end
			end)
		end
		grid:SetStatus(#list == 0 and "No items equipped" or "")

		-- nama item diambil di latar belakang, lalu daftar digambar ulang sekali
		local missing = {}
		for _, e in ipairs(list) do
			if not A.nameOf(e.id) and not A.nameTried[e.id] then table.insert(missing, e.id) end
		end
		if #missing > 0 then
			task.spawn(function()
				A.fetchNames(missing)
				render()
			end)
		end
	end

	local function run(fn, okText)
		if busy then
			UI:notify("Still working, please wait", "info")
			return
		end
		busy = true
		task.spawn(function()
			local ok, why = fn()
			busy = false
			if ok then
				if okText then UI:notify(okText, "success") end
			else
				UI:notify("Failed: " .. tostring(why), "error")
			end
		end)
	end

	section:addButton("Remove Selected", function()
		if not selected then
			UI:notify("Select an item in the list first", "error")
			return
		end
		local e = selected
		selected = nil
		selectedInfo:Set("None")
		run(function() return A.removeEntry(e) end, "Item removed")
	end)

	section:addButton("Remove All", function()
		selected = nil
		selectedInfo:Set("None")
		run(function() return A.removeAll() end, "All items removed")
	end)

	section:addButton("Remove Accessories", function()
		local n = A.removeAddedAccessories()
		if n == 0 then
			UI:notify("No custom accessories to remove", "info")
		else
			UI:notify(n .. " custom accessories removed", "success")
		end
	end)

	section:addLabel("Lists everything currently on your avatar; tap an item to select it. Remove Accessories only removes accessories you added yourself (never your hair or default avatar items). Remove All takes off everything in the list.")

	A.onChange(render)
	render()
end}