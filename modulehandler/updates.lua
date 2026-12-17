-- modulehandler/updates.lua: versi & What's New otomatis dari commit GitHub
return function(env, base)
	base = base or "1.0"
	local HttpService = game:GetService("HttpService")
	local r = env.repo
	local CACHE_DIR, CACHE_FILE, TTL = "xxg-cache", "xxg-cache/updates.json", 300 -- cache 5 menit (batas API GitHub)
	local MONTHS = {"January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"}
	local api = string.format("https://api.github.com/repos/%s/%s/commits?sha=%s", r.owner, r.name, r.branch)

	local function decode(body)
		local ok, data = pcall(function() return HttpService:JSONDecode(body) end)
		if ok then return data end
		return nil
	end

	local function fmtDate(iso)
		local y, m, d = tostring(iso or ""):match("^(%d+)-(%d+)-(%d+)")
		if not y then return "" end
		return string.format("%s %d, %s", MONTHS[tonumber(m)] or "", tonumber(d), y)
	end

	-- isi pesan commit apa adanya (baris dipisah "•"), tanpa hash
	local function cleanMessage(msg)
		msg = tostring(msg or ""):gsub("\r", "")
		local parts = {}
		for raw in msg:gmatch("[^\n]+") do
			local line = raw:gsub("^%s+", ""):gsub("%s+$", "")
			if line ~= "" then table.insert(parts, line) end
		end
		local text = table.concat(parts, " • ")
		if text == "" then text = "Update" end
		if #text > 220 then text = text:sub(1, 217) .. "..." end
		return text
	end

	-- jumlah commit = nomor versi (dibaca dari header Link GitHub)
	local function commitCount()
		local req = request or http_request or (syn and syn.request)
		if not req then return nil end
		local ok, res = pcall(req, {Url = api .. "&per_page=1", Method = "GET", Headers = {["User-Agent"] = "xxg-panel"}})
		if not (ok and res and res.Body and (res.StatusCode == nil or res.StatusCode == 200)) then return nil end
		local link
		for k, v in pairs(res.Headers or {}) do
			if tostring(k):lower() == "link" then link = v end
		end
		local lastUrl = link and tostring(link):match('<([^>]+)>;%s*rel="last"')
		local last = lastUrl and lastUrl:match("[?&]page=(%d+)")
		if last then return tonumber(last) end
		local data = decode(res.Body)
		if type(data) == "table" then return #data end
		return nil
	end

	local function build(list, count)
		local news = {}
		for i, c in ipairs(list) do
			local commit = c.commit or {}
			table.insert(news, {
				Kind = "update",
				Date = fmtDate(commit.author and commit.author.date),
				Title = string.format("Version %s.%d", base, count - (i - 1)),
				Text = cleanMessage(commit.message),
			})
		end
		return {version = string.format("v%s.%d", base, count), updated = news[1] and news[1].Date or nil, news = news}
	end

	local cache
	if isfile and readfile and isfile(CACHE_FILE) then
		local ok, data = pcall(function() return HttpService:JSONDecode(readfile(CACHE_FILE)) end)
		if ok and type(data) == "table" then cache = data end
	end
	if cache and cache.result and cache.base == base and os.time() - (cache.time or 0) < TTL then
		return cache.result
	end

	local ok, result = pcall(function()
		local list = decode(env.http(api .. "&per_page=6"))
		assert(type(list) == "table" and #list > 0, "no commits returned")
		local count = commitCount()
		if not count then -- tanpa request(): hitung dari 100 commit terakhir
			local more = decode(env.http(api .. "&per_page=100"))
			count = type(more) == "table" and #more or #list
		end
		return build(list, math.max(count, #list))
	end)

	if ok and result then
		if writefile then
			pcall(function()
				if makefolder and isfolder and not isfolder(CACHE_DIR) then makefolder(CACHE_DIR) end
				writefile(CACHE_FILE, HttpService:JSONEncode({time = os.time(), base = base, result = result}))
			end)
		end
		return result
	end
	if env.log then env.log("Updates unavailable: " .. tostring(result)) end
	return cache and cache.result or nil
end