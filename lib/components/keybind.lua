return function(L)
	local UserInputService = L.UserInputService
	local Theme = L.Theme
	local create, corner, stroke, newLabel = L.create, L.corner, L.stroke, L.newLabel
	local section, newRow = L.section, L.newRow

	-- Klik tombol = mode memilih. Tombol keyboard = pasang, Esc = batal, Backspace/Delete atau klik kanan = None.
	-- Klik di luar tombol atau diam 8 detik = batal. Mode memilih selalu dibersihkan, jadi keybind lain tidak ikut terkunci.
	function section:addKeybind(title, default, callback, changedCallback, respectProcessed)
		local lib = self.library
		local key = default
		local row = newRow(self, 36, "Frame", {Name = "Keybind"})
		newLabel({Text = title, Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(1, -100, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row})
		local btn = create("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.new(0, 76, 0, 22),
			BackgroundColor3 = Theme.AccentSoft, BorderSizePixel = 0, AutoButtonColor = false,
			Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Theme.Accent,
			Text = key and key.Name or "None", Parent = row,
		}, {corner(6), stroke(Theme.AccentLine)})

		local function label() btn.Text = key and key.Name or "None" end

		lib:connect(UserInputService.InputBegan, function(input, processed)
			if lib.listening then return end
			if respectProcessed and processed then return end
			if key and input.KeyCode == key and callback then task.spawn(callback) end
		end)

		local listenConn, token, cancelledAt = nil, 0, 0
		local function stop()
			token = token + 1
			if listenConn then listenConn:Disconnect(); listenConn = nil end
			lib.listening = false
			label()
		end
		local function assign(newKey)
			key = newKey
			label()
			if changedCallback then task.spawn(changedCallback, {KeyCode = newKey or Enum.KeyCode.Unknown}) end
		end

		btn.MouseButton1Click:Connect(function()
			if lib.listening or os.clock() - cancelledAt < 0.25 then return end
			lib.listening = true
			btn.Text = "..."
			token = token + 1
			local mine = token
			listenConn = UserInputService.InputBegan:Connect(function(input)
				local t = input.UserInputType
				if t == Enum.UserInputType.Keyboard then
					local code = input.KeyCode
					stop()
					if code == Enum.KeyCode.Escape then return end
					if code == Enum.KeyCode.Backspace or code == Enum.KeyCode.Delete then
						assign(nil)
					else
						assign(code)
					end
				elseif t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
					cancelledAt = os.clock() -- klik di luar tombol membatalkan
					stop()
				end
			end)
			task.delay(8, function()
				if token == mine and lib.listening then stop() end
			end)
		end)

		btn.MouseButton2Click:Connect(function() -- klik kanan = langsung None
			if lib.listening then return end
			assign(nil)
		end)

		local api = {Instance = row}
		function api:Set(newKey, silent)
			key = newKey
			label()
			if not silent and changedCallback then task.spawn(changedCallback, {KeyCode = key or Enum.KeyCode.Unknown}) end
		end
		return api
	end
end