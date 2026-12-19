return function(L)
	local create, corner, stroke, newLabel = L.create, L.corner, L.stroke, L.newLabel
	local Theme, section, newRow = L.Theme, L.section, L.newRow

	-- Tampilan 3D kecil untuk pratinjau avatar. api:SetModel(model) / api:Model() / api:Clear() / api:SetStatus(teks)
	function section:addViewport(height)
		local row = newRow(self, height or 200, "Frame", {Name = "Viewport", ClipsDescendants = true})
		local vp = create("ViewportFrame", {
			Position = UDim2.new(0, 6, 0, 6), Size = UDim2.new(1, -12, 1, -12), BackgroundTransparency = 1, BorderSizePixel = 0,
			Ambient = Color3.fromRGB(190, 190, 200), LightColor = Color3.new(1, 1, 1), Parent = row,
		})
		local cam = Instance.new("Camera")
		cam.FieldOfView = 35
		cam.Parent = vp
		vp.CurrentCamera = cam
		local status = newLabel({
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(1, -24, 0, 40),
			TextSize = 11, TextColor3 = Theme.Muted, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center,
			Visible = false, ZIndex = 3, Parent = row,
		})

		local model
		local api = {Instance = row}
		function api:SetStatus(text)
			text = text or ""
			status.Text = text
			status.Visible = text ~= ""
		end
		function api:Model() return model end
		function api:Clear()
			if api._driver then api._driver:Disconnect(); api._driver = nil end
			if model then pcall(function() model:Destroy() end); model = nil end
		end
		function api:SetModel(m)
			if model and model ~= m then pcall(function() model:Destroy() end) end
			model = m
			if not m then return end
			m.Parent = vp
			local cf, size = m:GetBoundingBox()
			local dist = math.max(size.Y, size.X) * 1.7 + 2
			cam.CFrame = CFrame.lookAt(cf.Position + Vector3.new(0, size.Y * 0.05, -dist), cf.Position) -- karakter menghadap -Z
		end
		return api
	end
end