return {order = 10, build = function(ctx, tab)
	local UI, A = ctx.UI, ctx.avatar
	local AvatarEditorService = game:GetService("AvatarEditorService")
	local TYPE_CAT = {[48] = "Climb", [50] = "Fall", [51] = "Idle", [52] = "Jump", [53] = "Run", [54] = "Swim", [55] = "Walk"}
	local FULL_PACK = {"Idle", "Walk", "Run", "Jump", "Fall", "Climb", "Swim"}
	local CATEGORIES = {"Idle", "Walk", "Run", "Jump", "Fall", "Climb", "Swim"}

	local card = UI:sideCard()
	local vp = card.viewport
	local pack, category, selected = nil, "Idle", nil
	local stamp, loadingPack = 0, false
	local selectPack, renderAnims, previewAnim, runSearch
	local pages

	-- ===== daftar pack =====
	local browse = tab:addSection("Animation Packs")
	local box = browse:addTextBox("Search", "Enter keyword", function(_, enter)
		if enter and runSearch then runSearch(false) end
	end)
	local packGrid = browse:addGrid(220)

	local function addPacks(items)
		for _, it in ipairs(items) do
			local id = tonumber(it.Id or it.id)
			local name = it.Name or it.name or tostring(id)
			if id then
				packGrid:Add("rbxthumb://type=BundleThumbnail&id=" .. id .. "&w=150&h=150", name, function() selectPack(id, name) end)
			end
		end
	end

	runSearch = function(append)
		if not append then
			packGrid:Clear()
			packGrid:SetStatus("Loading...")
		end
		local ok, err = pcall(function()
			if append then
				if not pages or pages.IsFinished then return end
				pages:AdvanceToNextPageAsync()
				addPacks(pages:GetCurrentPage())
			else
				local params = CatalogSearchParams.new()
				params.SearchKeyword = box:Get()
				params.BundleTypes = {Enum.BundleType.Animations}
				pcall(function() params.Limit = 30 end)
				pages = AvatarEditorService:SearchCatalog(params)
				local items = pages:GetCurrentPage()
				addPacks(items)
				packGrid:SetStatus(#items == 0 and "No packs found" or "")
			end
		end)
		if not ok then
			packGrid:SetStatus("Failed to load packs")
			warn("[ControlPanel] animation packs: " .. tostring(err))
		end
	end
	browse:addButton("Load More", function() runSearch(true) end)

	-- ===== daftar animasi & penerapan (pratinjau tampil di kartu samping menu) =====
	local view = tab:addSection("Pack Animations")
	local packInfo = view:addInfo("Pack", "None")
	local catDrop = view:addDropdown("Category", CATEGORIES, function(name)
		category = name
		renderAnims()
	end)
	catDrop:Set("Idle")
	local animGrid = view:addGrid(130, 120, 64, false, {imgSize = 18, gap = 4})

	local function applyAnim(a)
		if not a then
			UI:notify("Select an animation first", "error")
			return
		end
		task.spawn(function()
			local ok, why = A.applyCategory(a.cat, a.id)
			UI:notify(ok and ("Applied: " .. a.name:sub(1, 30)) or ("Apply failed: " .. tostring(why)), ok and "success" or "error")
		end)
	end

	renderAnims = function()
		animGrid:Clear()
		local list = pack and pack.cats[category] or {}
		for _, a in ipairs(list) do
			animGrid:Add("", a.name, function()
				selected = a
				previewAnim(a)
			end)
		end
		animGrid:SetStatus(pack == nil and "Pick a pack above" or (#list == 0 and "No animations in this category" or ""))
	end
	renderAnims()

	-- klik animasi = kartu preview muncul di samping menu dan langsung memutarnya
	previewAnim = function(a)
		stamp = stamp + 1
		local mine = stamp
		card:show({
			owner = "pack", title = a.name, mode = "viewport",
			onClose = function()
				stamp = stamp + 1
				vp:Clear()
			end,
			buttons = {{"Apply This Animation", function() applyAnim(a) end}},
		})
		task.spawn(function()
			vp:SetStatus("Loading preview...")
			local anim = A.loadAnimations(a.id)[1]
			if not anim then
				vp:SetStatus("Could not load this animation")
				return
			end
			local ok = A.playPreview(vp, anim, Enum.AnimationPriority.Action4, function()
				return mine == stamp and card.owner == "pack"
			end)
			if mine ~= stamp then return end
			vp:SetStatus(ok and "" or "Preview could not animate. Apply it to see it on your character")
		end)
	end

	selectPack = function(id, name)
		if loadingPack then return end
		loadingPack = true
		packInfo:Set(tostring(name):sub(1, 24))
		animGrid:SetStatus("Loading...")
		task.spawn(function()
			local details = A.bundleDetails(id)
			if details then
				local cats = {}
				for _, item in ipairs(details.Items or {}) do
					if item.Type == "Asset" then
						local info = A.info(item.Id)
						local cat = info and TYPE_CAT[info.AssetTypeId]
						if cat then -- hanya kategori yang didukung
							cats[cat] = cats[cat] or {}
							table.insert(cats[cat], {id = item.Id, name = (info and info.Name) or item.Name or tostring(item.Id), cat = cat})
						end
					end
				end
				pack = {id = id, name = name, cats = cats}
				for _, catList in pairs(cats) do -- unduh semua animasi pack di latar belakang, supaya pratinjau langsung siap
					for _, a in ipairs(catList) do task.spawn(A.loadAnimations, a.id) end
				end
			else
				pack = nil
				UI:notify("Failed to load pack", "error")
			end
			loadingPack = false
			renderAnims()
		end)
	end

	view:addButton("Apply Selected Animation", function() applyAnim(selected) end)

	view:addButton("Apply Full Pack", function()
		if not pack then
			UI:notify("Pick a pack first", "error")
			return
		end
		task.spawn(function()
			local n = 0
			for _, cat in ipairs(FULL_PACK) do
				local a = pack.cats[cat] and pack.cats[cat][1]
				if a and A.applyCategory(cat, a.id) then n = n + 1 end
			end
			UI:notify(n > 0 and ("Applied " .. n .. " animations") or "Nothing could be applied", n > 0 and "success" or "error")
		end)
	end)

	view:addButton("Reset Animations", function()
		A.resetAnimations()
		UI:notify("Animations reset", "success")
	end)
	view:addLabel("Browse packs above, pick a category, and tap an animation to preview it on your current avatar in the card beside the menu. Apply puts it on your character (only you see it).")

	task.spawn(function() runSearch(false) end)
	ctx.modules["animations.packs"] = {shutdown = function() vp:Clear() end}
end}