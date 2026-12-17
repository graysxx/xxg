return {order = 15, build = function(ctx, tab)
	local UI, A = ctx.UI, ctx.avatar
	local GuiService = game:GetService("GuiService")
	local Marketplace = game:GetService("MarketplaceService")
	local AssetService = game:GetService("AssetService")
	local LocalPlayer = game:GetService("Players").LocalPlayer

	local TYPE_NAMES = {
		[2] = "T-Shirt", [8] = "Hat", [11] = "Shirt", [12] = "Pants", [17] = "Head", [18] = "Face", [27] = "Torso",
		[28] = "Right Arm", [29] = "Left Arm", [30] = "Left Leg", [31] = "Right Leg", [41] = "Hair", [42] = "Face Accessory",
		[43] = "Neck", [44] = "Shoulder", [45] = "Front", [46] = "Back", [47] = "Waist", [64] = "T-Shirt (layered)",
		[65] = "Shirt (layered)", [66] = "Pants (layered)", [67] = "Jacket", [68] = "Sweater", [69] = "Shorts",
		[70] = "Left Shoe", [71] = "Right Shoe", [72] = "Dress / Skirt", [76] = "Eyebrow", [77] = "Eyelash", [79] = "Dynamic Head",
	}

	local current -- {id, bundle, info}
	local busy = false
	local show

	local section = tab:addSection("Item Preview")
	local box = section:addTextBox("Item ID", "Enter item ID", function(text, enter)
		if enter and show then show(text) end -- Enter = langsung tampilkan
	end)
	local grid = section:addGrid(150, 120, 140, false)
	local infoType = section:addInfo("Type", "-")
	local infoPrice = section:addInfo("Price", "-")
	local infoBy = section:addInfo("Creator", "-")

	show = function(text)
		local id = type(text) == "number" and text or tonumber((tostring(text):gsub("%D", "")))
		if not id then
			UI:notify("Invalid item ID", "error")
			return
		end
		task.spawn(function()
			grid:Clear()
			grid:SetStatus("Loading...")
			local info = A.info(id)
			local bundle = false
			if not info then
				local ok, b = pcall(function() return Marketplace:GetProductInfo(id, Enum.InfoType.Bundle) end)
				if ok and type(b) == "table" then
					info, bundle = b, true
				else
					local okD, d = pcall(function() return AssetService:GetBundleDetails(id) end)
					if okD and type(d) == "table" then info, bundle = {Name = d.Name}, true end
				end
			end
			if not info then
				grid:SetStatus("Item not found")
				current = nil
				return
			end
			current = {id = id, bundle = bundle, info = info}
			local image = bundle and ("rbxthumb://type=BundleThumbnail&id=" .. id .. "&w=150&h=150")
				or ("rbxthumb://type=Asset&id=" .. id .. "&w=150&h=150")
			grid:Clear()
			grid:Add(image, tostring(info.Name or id))
			grid:SetStatus("")
			infoType:Set(bundle and "Bundle" or TYPE_NAMES[info.AssetTypeId] or ("Type " .. tostring(info.AssetTypeId)))
			local price = info.PriceInRobux
			if info.IsForSale == false then
				infoPrice:Set("Off sale")
			elseif type(price) == "number" and price > 0 then
				infoPrice:Set("R$ " .. price)
			elseif info.IsForSale then
				infoPrice:Set("Free")
			else
				infoPrice:Set("-")
			end
			infoBy:Set(info.Creator and tostring(info.Creator.Name) or "-")
		end)
	end
	A.previewItem = show

	section:addButton("Preview Item", function() show(box:Get()) end)

	section:addButton("View Item", function()
		if not current then
			UI:notify("Preview an item first", "error")
			return
		end
		local url = (current.bundle and "https://www.roblox.com/bundles/" or "https://www.roblox.com/catalog/") .. current.id
		local ok = pcall(function() GuiService:OpenBrowserWindow(url) end)
		if not ok then
			if setclipboard and pcall(setclipboard, url) then
				UI:notify("Link copied: open it in your browser", "info")
			else
				UI:notify(url, "info")
			end
		end
	end)

	section:addButton("Try On / Equip", function()
		if not current then
			UI:notify("Preview an item first", "error")
			return
		end
		if busy then return end
		busy = true
		local id = current.id
		task.spawn(function()
			local ok, why = A.equipById(id)
			busy = false
			if ok then
				UI:notify("Equipped: " .. tostring(current and current.info.Name or id):sub(1, 30), "success")
			else
				UI:notify("Equip failed: " .. tostring(why), "error")
			end
		end)
	end)

	section:addButton("Buy Item", function()
		if not current then
			UI:notify("Preview an item first", "error")
			return
		end
		local ok = pcall(function()
			if current.bundle then
				Marketplace:PromptBundlePurchase(LocalPlayer, current.id)
			else
				Marketplace:PromptPurchase(LocalPlayer, current.id)
			end
		end)
		if not ok then UI:notify("Could not open the purchase dialog", "error") end
	end)

	section:addLabel("Shows any catalog item (use the ID from the item page URL). Try On / Equip puts it on your avatar. Buy Item opens Roblox's own purchase dialog.")
end}