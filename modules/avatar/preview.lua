return {order = 12, build = function(ctx, tab)
	local UI, A = ctx.UI, ctx.avatar
	local GuiService = game:GetService("GuiService")
	local Marketplace = game:GetService("MarketplaceService")
	local LocalPlayer = game:GetService("Players").LocalPlayer
	local card = UI:sideCard()

	local TYPE_NAMES = {
		[2] = "T-Shirt", [8] = "Hat", [11] = "Shirt", [12] = "Pants", [17] = "Head", [18] = "Face", [27] = "Torso",
		[28] = "Right Arm", [29] = "Left Arm", [30] = "Left Leg", [31] = "Right Leg", [41] = "Hair", [42] = "Face Accessory",
		[43] = "Neck", [44] = "Shoulder", [45] = "Front", [46] = "Back", [47] = "Waist", [64] = "T-Shirt (layered)",
		[65] = "Shirt (layered)", [66] = "Pants (layered)", [67] = "Jacket", [68] = "Sweater", [69] = "Shorts",
		[70] = "Left Shoe", [71] = "Right Shoe", [72] = "Dress / Skirt", [76] = "Eyebrow", [77] = "Eyelash", [79] = "Dynamic Head",
	}

	local busy = false
	local show

	-- hanya kolom pencarian yang ada di tab; kartu preview item muncul di samping menu setelah item dipilih
	local find = tab:addSection("Find Item")
	local box = find:addTextBox("Item ID", "Enter item ID", function(text, enter)
		if enter and show then show(text) end -- Enter = langsung tampilkan
	end)
	find:addButton("Preview Item", function() show(box:Get()) end)

	show = function(text)
		local id = type(text) == "number" and text or tonumber((tostring(text):gsub("%D", "")))
		if not id then
			UI:notify("Invalid item ID", "error")
			return
		end
		task.spawn(function()
			local info = A.info(id)
			local bundle = false
			if not info then
				local ok, b = pcall(function() return Marketplace:GetProductInfo(id, Enum.InfoType.Bundle) end)
				if ok and type(b) == "table" then
					info, bundle = b, true
				else
					local d = A.bundleDetails(id)
					if d then info, bundle = {Name = d.Name}, true end
				end
			end
			if not info then
				UI:notify("Item not found", "error")
				return
			end

			local price
			local p = info.PriceInRobux
			if info.IsForSale == false then
				price = "Off sale"
			elseif type(p) == "number" and p > 0 then
				price = "R$ " .. p
			elseif info.IsForSale then
				price = "Free"
			else
				price = "-"
			end
			local kind = bundle and "Bundle" or TYPE_NAMES[info.AssetTypeId] or ("Type " .. tostring(info.AssetTypeId))
			local name = tostring(info.Name or id)

			card:show({
				owner = "item", title = name, mode = "image",
				image = bundle and ("rbxthumb://type=BundleThumbnail&id=" .. id .. "&w=420&h=420")
					or ("rbxthumb://type=Asset&id=" .. id .. "&w=420&h=420"),
				detail = kind .. "  •  " .. price .. "  •  by " .. (info.Creator and tostring(info.Creator.Name) or "-"),
				buttons = {
					{"Try On / Equip", function()
						if busy then return end
						busy = true
						task.spawn(function()
							local ok, why = A.equipById(id)
							busy = false
							if ok then
								UI:notify("Equipped: " .. name:sub(1, 30), "success")
							else
								UI:notify("Equip failed: " .. tostring(why), "error")
							end
						end)
					end},
					{"View Item", function()
						local url = (bundle and "https://www.roblox.com/bundles/" or "https://www.roblox.com/catalog/") .. id
						local ok = pcall(function() GuiService:OpenBrowserWindow(url) end)
						if not ok then
							if setclipboard and pcall(setclipboard, url) then
								UI:notify("Link copied: open it in your browser", "info")
							else
								UI:notify(url, "info")
							end
						end
					end},
					{"Buy Item", function()
						local ok = pcall(function()
							if bundle then
								Marketplace:PromptBundlePurchase(LocalPlayer, id)
							else
								Marketplace:PromptPurchase(LocalPlayer, id)
							end
						end)
						if not ok then UI:notify("Could not open the purchase dialog", "error") end
					end},
				},
			})
		end)
	end
	A.previewItem = show
end}