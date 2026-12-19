return function(L)
	-- Neumorphism: dasar putih keabu-abuan lembut, aksen ungu
	L.Theme = {
		Background = Color3.fromRGB(241, 243, 249),
		Panel      = Color3.fromRGB(241, 243, 249),
		PanelHover = Color3.fromRGB(236, 239, 247),
		Card       = Color3.fromRGB(232, 235, 245),
		Border     = Color3.fromRGB(221, 225, 240),
		TrackOff   = Color3.fromRGB(205, 210, 227),
		Text       = Color3.fromRGB(40, 43, 66),
		SubText    = Color3.fromRGB(92, 97, 124),
		Muted      = Color3.fromRGB(128, 133, 158),
		Accent     = Color3.fromRGB(124, 92, 246),
		AccentSoft = Color3.fromRGB(226, 220, 252),
		AccentLine = Color3.fromRGB(178, 160, 247),
		Green      = Color3.fromRGB(34, 197, 94),
		GreenSoft  = Color3.fromRGB(212, 243, 224),
		Orange     = Color3.fromRGB(245, 158, 11),
		Blue       = Color3.fromRGB(59, 130, 246),
		Red        = Color3.fromRGB(239, 68, 68),
	}

	-- Preset tema: hanya warna aksen yang berganti. Warna tiap preset harus unik terhadap Green/Orange/Blue/Red.
	L.ThemePresets = {
		Violet  = {Accent = Color3.fromRGB(124, 92, 246),  AccentSoft = Color3.fromRGB(226, 220, 252), AccentLine = Color3.fromRGB(178, 160, 247)},
		Ocean   = {Accent = Color3.fromRGB(14, 165, 233),  AccentSoft = Color3.fromRGB(214, 238, 250), AccentLine = Color3.fromRGB(125, 200, 240)},
		Emerald = {Accent = Color3.fromRGB(16, 185, 129),  AccentSoft = Color3.fromRGB(209, 244, 230), AccentLine = Color3.fromRGB(110, 210, 170)},
		Rose    = {Accent = Color3.fromRGB(244, 63, 94),   AccentSoft = Color3.fromRGB(252, 222, 229), AccentLine = Color3.fromRGB(245, 140, 160)},
		Amber   = {Accent = Color3.fromRGB(234, 179, 8),   AccentSoft = Color3.fromRGB(252, 240, 200), AccentLine = Color3.fromRGB(240, 205, 90)},
	}
	L.ThemeOrder = {"Violet", "Ocean", "Emerald", "Rose", "Amber"}
	L.THEME_KEYS = {"Background", "Panel", "PanelHover", "Card", "Border", "TrackOff", "Accent", "AccentSoft", "AccentLine"}
end