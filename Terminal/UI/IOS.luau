--!nocheck
-- TerminalUI: Props-driven Luau UI Library (Library-Only Module)

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

local ManualUI = {
	Version = "1.0.0",
}

-- ================= EXECUTOR CAPABILITY HELPERS =================
local function SafeGetEnv()
	if typeof(getgenv) == "function" then
		local ok, env = pcall(getgenv)
		if ok and type(env) == "table" then
			return env
		end
	end
	return nil
end

local function SafeGetHui()
	if typeof(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and typeof(hui) == "Instance" then
			return hui
		end
	end
	return nil
end

local function GetGuiParent()
	local hui = SafeGetHui()
	if hui then
		return hui
	end
	local okCore = pcall(function()
		return CoreGui.Name
	end)
	if okCore then
		return CoreGui
	end
	return LocalPlayer:WaitForChild("PlayerGui")
end

local function SafeCall(fn, ...)
	if type(fn) ~= "function" then
		return
	end
	local ok, err = pcall(fn, ...)
	if not ok then
		warn("[ManualUI] Callback error:", err)
	end
end

local function NormalizeProps(raw)
	if type(raw) ~= "table" then
		return {}
	end
	local out = {}
	for k, v in pairs(raw) do
		if type(k) == "string" then
			local norm = string.lower(k):gsub("_", "")
			if out[norm] == nil or k == norm then
				out[norm] = v
			end
		else
			out[k] = v
		end
	end
	return out
end

-- ================= FONT SYSTEM (Geist + Geist Mono) =================
local function EnsureFontFamily(jsonName, familyName, entries)
	if typeof(writefile) ~= "function" or typeof(isfile) ~= "function" or typeof(getcustomasset) ~= "function" then
		return nil
	end

	local faces = {}
	for _, f in ipairs(entries) do
		local okHas, exists = pcall(isfile, f.File)
		if not okHas or not exists then
			local okGet, data = pcall(game.HttpGet, game, f.Url)
			if not okGet or type(data) ~= "string" or #data == 0 then
				return nil
			end
			local okWrite = pcall(writefile, f.File, data)
			if not okWrite then
				return nil
			end
		end

		local okAsset, assetId = pcall(getcustomasset, f.File)
		if not okAsset or type(assetId) ~= "string" or assetId == "" then
			return nil
		end

		table.insert(faces, {
			name = f.Name,
			weight = f.Weight,
			style = "normal",
			assetId = assetId,
		})
	end

	local okJson = pcall(function()
		writefile(jsonName, HttpService:JSONEncode({
			name = familyName,
			faces = faces,
		}))
	end)
	if not okJson then
		return nil
	end

	local okFamily, family = pcall(getcustomasset, jsonName)
	if okFamily and type(family) == "string" and family ~= "" then
		return family
	end
	return nil
end

local function LoadFonts()
	local fallbackSans = "rbxasset://fonts/families/GothamSSm.json"
	local fallbackMono = "rbxasset://fonts/families/RobotoMono.json"

	local geistFamily = EnsureFontFamily("ManualUI_Geist.json", "Geist", {
		{
			Name = "Regular",
			Weight = 400,
			File = "Geist-Regular.ttf",
			Url = "https://raw.githubusercontent.com/vercel/geist-font/main/packages/next/dist/fonts/geist-sans/Geist-Regular.ttf",
		},
		{
			Name = "Medium",
			Weight = 500,
			File = "Geist-Medium.ttf",
			Url = "https://raw.githubusercontent.com/vercel/geist-font/main/packages/next/dist/fonts/geist-sans/Geist-Medium.ttf",
		},
		{
			Name = "SemiBold",
			Weight = 600,
			File = "Geist-SemiBold.ttf",
			Url = "https://raw.githubusercontent.com/vercel/geist-font/main/packages/next/dist/fonts/geist-sans/Geist-SemiBold.ttf",
		},
	})

	local geistMonoFamily = EnsureFontFamily("ManualUI_GeistMono.json", "GeistMono", {
		{
			Name = "Medium",
			Weight = 500,
			File = "GeistMono-Medium.ttf",
			Url = "https://raw.githubusercontent.com/vercel/geist-font/main/packages/next/dist/fonts/geist-mono/GeistMono-Medium.ttf",
		},
	})

	local sansId = geistFamily or fallbackSans
	local monoId = geistMonoFamily or fallbackMono

	return {
		Regular = Font.new(sansId, Enum.FontWeight.Regular, Enum.FontStyle.Normal),
		Medium = Font.new(sansId, Enum.FontWeight.Medium, Enum.FontStyle.Normal),
		SemiBold = Font.new(sansId, Enum.FontWeight.SemiBold, Enum.FontStyle.Normal),
		Mono = Font.new(monoId, Enum.FontWeight.Medium, Enum.FontStyle.Normal),
	}
end

local Fonts = LoadFonts()

-- ================= THEMES =================
local BaseDark = {
	MainBg = Color3.fromRGB(11, 11, 14),
	TopbarBg = Color3.fromRGB(16, 16, 20),
	SidebarBg = Color3.fromRGB(11, 11, 14),
	CardBg = Color3.fromRGB(20, 20, 25),
	CardHeaderBg = Color3.fromRGB(26, 26, 33),
	ElementBg = Color3.fromRGB(29, 29, 36),
	ElementHover = Color3.fromRGB(38, 38, 48),
	InputBg = Color3.fromRGB(14, 14, 18),
	WindowBorder = Color3.fromRGB(68, 68, 82),
	Border = Color3.fromRGB(58, 58, 70),
	SoftBorder = Color3.fromRGB(30, 30, 38),
	ElementBorder = Color3.fromRGB(50, 50, 62),
	Accent = Color3.fromRGB(59, 130, 246),
	AccentSoft = Color3.fromRGB(20, 36, 66),
	Text = Color3.fromRGB(232, 232, 238),
	SubText = Color3.fromRGB(150, 152, 164),
	Danger = Color3.fromRGB(239, 68, 68),
	Warn = Color3.fromRGB(245, 158, 11),
}

local ThemePresets = {
	Dark = BaseDark,
	Blue = BaseDark,
	Green = {
		Accent = Color3.fromRGB(74, 222, 128),
		AccentSoft = Color3.fromRGB(22, 48, 33),
	},
	Violet = {
		Accent = Color3.fromRGB(168, 85, 247),
		AccentSoft = Color3.fromRGB(42, 24, 62),
	},
}

local ThemePresetsLower = {}
for k, v in pairs(ThemePresets) do
	ThemePresetsLower[string.lower(k)] = v
end

local BaseDarkKeyMap = {}
for k in pairs(BaseDark) do
	BaseDarkKeyMap[string.lower(k)] = k
end

local function ResolveTheme(themeProp)
	local resolved = {}
	for k, v in pairs(BaseDark) do
		resolved[k] = v
	end

	if type(themeProp) == "string" then
		local preset = ThemePresetsLower[string.lower(themeProp)]
		if preset then
			for k, v in pairs(preset) do
				resolved[k] = v
			end
		end
	elseif type(themeProp) == "table" then
		for k, v in pairs(themeProp) do
			if type(k) == "string" then
				local canonical = BaseDarkKeyMap[string.lower(k):gsub("_", "")]
				if canonical then
					resolved[canonical] = v
				end
			end
		end
	end

	return resolved
end

-- ================= LUCIDE ICON PACK & iOS COLORS =================
local LucideAssets = {
	["activity"] = "rbxassetid://10709752035",
	["bell"] = "rbxassetid://10709775704",
	["bot"] = "rbxassetid://10709782230",
	["box"] = "rbxassetid://10709782497",
	["check"] = "rbxassetid://10709790644",
	["chevron-down"] = "rbxassetid://10709790948",
	["chevron-right"] = "rbxassetid://10709791437",
	["clock"] = "rbxassetid://10709805144",
	["code"] = "rbxassetid://10709810463",
	["compass"] = "rbxassetid://10709811445",
	["cpu"] = "rbxassetid://10709813383",
	["crown"] = "rbxassetid://10709818626",
	["eye"] = "rbxassetid://10723346959",
	["eye-off"] = "rbxassetid://10723346871",
	["flame"] = "rbxassetid://10723376114",
	["folder"] = "rbxassetid://10723387563",
	["gamepad"] = "rbxassetid://10723395457",
	["gamepad-2"] = "rbxassetid://10723395215",
	["globe"] = "rbxassetid://10723404337",
	["heart"] = "rbxassetid://10723406885",
	["home"] = "rbxassetid://10723407389",
	["info"] = "rbxassetid://10723415903",
	["key"] = "rbxassetid://10723416652",
	["layers"] = "rbxassetid://10723424505",
	["layout-grid"] = "rbxassetid://10723424838",
	["lock"] = "rbxassetid://10723434711",
	["map-pin"] = "rbxassetid://10734886004",
	["menu"] = "rbxassetid://10734887784",
	["minus"] = "rbxassetid://10734896206",
	["package"] = "rbxassetid://10734909540",
	["play"] = "rbxassetid://10734923549",
	["refresh-cw"] = "rbxassetid://10734933222",
	["rocket"] = "rbxassetid://10734934585",
	["search"] = "rbxassetid://10734943674",
	["settings"] = "rbxassetid://10734950309",
	["settings-2"] = "rbxassetid://10734950020",
	["shield"] = "rbxassetid://10734951847",
	["shield-check"] = "rbxassetid://10734951367",
	["skull"] = "rbxassetid://10734962068",
	["sliders"] = "rbxassetid://10734963400",
	["sliders-horizontal"] = "rbxassetid://10734963191",
	["star"] = "rbxassetid://10734966248",
	["sword"] = "rbxassetid://10734975486",
	["swords"] = "rbxassetid://10734975692",
	["target"] = "rbxassetid://10734977012",
	["terminal"] = "rbxassetid://10734982144",
	["trophy"] = "rbxassetid://10747363809",
	["user"] = "rbxassetid://10747373176",
	["wrench"] = "rbxassetid://10747383470",
	["x"] = "rbxassetid://10747384394",
}

local IconAliases = {
	main = "home",
	automation = "bot",
	auto = "bot",
	farm = "flame",
	combat = "swords",
	visual = "eye",
	player = "user",
	teleport = "compass",
	misc = "layers",
	config = "sliders",
	status = "activity",
}

local IconColorMap = {
	main = Color3.fromRGB(10, 132, 255),
	home = Color3.fromRGB(10, 132, 255),
	["layout-grid"] = Color3.fromRGB(10, 132, 255),
	automation = Color3.fromRGB(255, 159, 10),
	auto = Color3.fromRGB(255, 159, 10),
	bot = Color3.fromRGB(255, 159, 10),
	cpu = Color3.fromRGB(255, 159, 10),
	farm = Color3.fromRGB(48, 209, 88),
	flame = Color3.fromRGB(48, 209, 88),
	combat = Color3.fromRGB(255, 69, 58),
	swords = Color3.fromRGB(255, 69, 58),
	sword = Color3.fromRGB(255, 69, 58),
	shield = Color3.fromRGB(48, 209, 88),
	visual = Color3.fromRGB(191, 90, 242),
	eye = Color3.fromRGB(191, 90, 242),
	player = Color3.fromRGB(48, 209, 88),
	user = Color3.fromRGB(48, 209, 88),
	teleport = Color3.fromRGB(50, 173, 230),
	compass = Color3.fromRGB(50, 173, 230),
	misc = Color3.fromRGB(255, 55, 95),
	layers = Color3.fromRGB(255, 55, 95),
	settings = Color3.fromRGB(118, 118, 128),
	config = Color3.fromRGB(118, 118, 128),
	sliders = Color3.fromRGB(118, 118, 128),
	wrench = Color3.fromRGB(118, 118, 128),
	star = Color3.fromRGB(255, 214, 10),
	trophy = Color3.fromRGB(255, 214, 10),
	rocket = Color3.fromRGB(255, 69, 58),
	terminal = Color3.fromRGB(48, 209, 88),
	info = Color3.fromRGB(94, 92, 230),
	status = Color3.fromRGB(94, 92, 230),
	activity = Color3.fromRGB(94, 92, 230),
	play = Color3.fromRGB(10, 132, 255),
	["sliders-horizontal"] = Color3.fromRGB(48, 209, 88),
	code = Color3.fromRGB(50, 173, 230),
	key = Color3.fromRGB(191, 90, 242),
	folder = Color3.fromRGB(94, 92, 230),
	globe = Color3.fromRGB(88, 101, 242),
	clock = Color3.fromRGB(255, 159, 10),
	["eye-off"] = Color3.fromRGB(191, 90, 242),
	["shield-check"] = Color3.fromRGB(48, 209, 88),
	gamepad = Color3.fromRGB(94, 92, 230),
	["gamepad-2"] = Color3.fromRGB(94, 92, 230),
	crown = Color3.fromRGB(255, 214, 10),
	heart = Color3.fromRGB(255, 55, 95),
	box = Color3.fromRGB(255, 159, 10),
	package = Color3.fromRGB(255, 159, 10),
	["refresh-cw"] = Color3.fromRGB(50, 173, 230),
	bell = Color3.fromRGB(255, 69, 58),
	target = Color3.fromRGB(255, 69, 58),
}

local LucidePackLoaded = false
local LucideDirectLoaded = false
local LucideDirectLib = nil

local function NormalizeIconName(icon)
	if type(icon) ~= "string" then
		return ""
	end
	local s = icon:gsub("^%s+", ""):gsub("%s+$", "")
	local lowerHead = string.lower(s)
	if lowerHead:sub(1, 7) == "lucide:" or lowerHead:sub(1, 7) == "lucide-" or lowerHead:sub(1, 7) == "lucide/" then
		s = s:sub(8)
	end
	s = s:gsub("(%u)(%u%l)", "%1-%2")
	s = s:gsub("(%l)(%u)", "%1-%2")
	s = s:gsub("(%a)(%d)", "%1-%2")
	s = string.lower(s)
	s = s:gsub("[_%s]+", "-")
	s = s:gsub("%-+", "-")
	s = s:gsub("^%-+", ""):gsub("%-+$", "")
	return s
end

local function NormalizeIconData(raw)
	if type(raw) == "string" and raw ~= "" then
		return { Image = raw }
	elseif type(raw) == "table" then
		local p = NormalizeProps(raw)
		local img = p.image or p.url or p.asset
		if type(img) == "string" and img ~= "" then
			return {
				Image = img,
				ImageRectOffset = p.imagerectoffset,
				ImageRectSize = p.imagerectsize,
			}
		end
	end
	return nil
end

local function ReadOrFetchText(cacheFile, url)
	if typeof(isfile) == "function" and typeof(readfile) == "function" then
		local okHas, exists = pcall(isfile, cacheFile)
		if okHas and exists then
			local okRead, content = pcall(readfile, cacheFile)
			if okRead and type(content) == "string" and #content > 0 then
				return content
			end
		end
	end

	local okGet, data = pcall(game.HttpGet, game, url)
	if okGet and type(data) == "string" and #data > 0 then
		if typeof(writefile) == "function" then
			pcall(writefile, cacheFile, data)
		end
		return data
	end

	return nil
end

local function PopulateLucideTable(tbl)
	if type(tbl) ~= "table" then
		return 0
	end
	local mapTbl = type(tbl.assets) == "table" and tbl.assets or tbl
	local count = 0
	for k, v in pairs(mapTbl) do
		if type(k) == "string" and (type(v) == "string" or type(v) == "table") then
			local clean = NormalizeIconName(k)
			if clean ~= "" and LucideAssets[clean] == nil then
				LucideAssets[clean] = v
				count += 1
			end
		end
	end
	return count
end

local function LoadFullLucidePack()
	if LucidePackLoaded then
		return
	end

	local sources = {
		{
			Cache = "ManualUI_LucideIcons_v2.lua",
			Url = "https://raw.githubusercontent.com/Footagesus/Icons/main/lucide/dist/Icons.lua",
		},
		{
			Cache = "ManualUI_LucideIcons.lua",
			Url = "https://raw.githubusercontent.com/dawid-scripts/Fluent/master/src/Icons.lua",
		},
	}

	local loadedCount = 0
	if typeof(loadstring) == "function" then
		for _, srcInfo in ipairs(sources) do
			local source = ReadOrFetchText(srcInfo.Cache, srcInfo.Url)
			if source then
				local okLoad, fn = pcall(loadstring, source)
				if okLoad and type(fn) == "function" then
					local okRun, tbl = pcall(fn)
					if okRun and type(tbl) == "table" then
						local added = PopulateLucideTable(tbl)
						loadedCount += added
						if added > 0 then
							break
						end
					end
				end
			end
		end
	end

	if loadedCount > 0 or LucideDirectLib ~= nil then
		LucidePackLoaded = true
	end
end

local function LoadDirectSpritesheetFallback()
	if LucideDirectLoaded then
		return LucideDirectLib
	end
	LucideDirectLoaded = true

	if typeof(loadstring) ~= "function" then
		return nil
	end

	local source = ReadOrFetchText(
		"ManualUI_LucideDirect.lua",
		"https://raw.githubusercontent.com/deividcomsono/lucide-roblox-direct/main/source.lua"
	)
	if not source then
		return nil
	end

	local okLoad, fn = pcall(loadstring, source)
	if okLoad and type(fn) == "function" then
		local okRun, lib = pcall(fn)
		if okRun and type(lib) == "table" and type(lib.GetAsset) == "function" then
			LucideDirectLib = lib
			LucidePackLoaded = true
			return lib
		end
	end

	return nil
end

local function LookupKey(k)
	if k == "" then
		return nil
	end
	local hit = LucideAssets[k]
	if hit ~= nil then
		return hit
	end
	local splitDigits = k:gsub("(%d)(%d)", "%1-%2")
	if splitDigits ~= k then
		return LucideAssets[splitDigits]
	end
	return nil
end

local function ResolveIconData(icon)
	local t = type(icon)
	if t == "number" then
		return { Image = "rbxassetid://" .. tostring(math.floor(icon)) }
	elseif t == "table" then
		return NormalizeIconData(icon)
	elseif t ~= "string" or icon == "" then
		return nil
	end

	local trimmed = icon:gsub("^%s+", ""):gsub("%s+$", "")
	if trimmed == "" then
		return nil
	end

	local lowerTrim = string.lower(trimmed)
	if lowerTrim:sub(1, 13) == "rbxassetid://"
		or lowerTrim:sub(1, 11) == "rbxasset://"
		or lowerTrim:sub(1, 11) == "rbxthumb://"
		or lowerTrim:sub(1, 7) == "http://"
		or lowerTrim:sub(1, 8) == "https://" then
		return { Image = trimmed }
	end

	if trimmed:match("^%d+$") then
		return { Image = "rbxassetid://" .. trimmed }
	end

	local key = NormalizeIconName(trimmed)
	key = IconAliases[key] or key

	local found = LookupKey(key)
	if found == nil then
		LoadFullLucidePack()
		found = LookupKey(key)
	end

	if found == nil then
		local lib = LoadDirectSpritesheetFallback()
		if lib then
			local variants = { key }
			local splitDigits = key:gsub("(%d)(%d)", "%1-%2")
			if splitDigits ~= key then
				table.insert(variants, splitDigits)
			end
			for _, vKey in ipairs(variants) do
				local ok, assetData = pcall(lib.GetAsset, vKey, 48)
				if ok and type(assetData) == "table" and type(assetData.Url) == "string" and assetData.Url ~= "" then
					found = {
						Image = assetData.Url,
						ImageRectOffset = assetData.ImageRectOffset,
						ImageRectSize = assetData.ImageRectSize,
					}
					LucideAssets[key] = found
					break
				end
			end
		end
	end

	return NormalizeIconData(found)
end

local function ResolveIconAsset(icon)
	local data = ResolveIconData(icon)
	return data and data.Image or nil, data
end

local function ApplyIconToImage(imgLabel, icon)
	local data = ResolveIconData(icon)
	if data then
		imgLabel.Image = data.Image
		imgLabel.ImageRectOffset = data.ImageRectOffset or Vector2.zero
		imgLabel.ImageRectSize = data.ImageRectSize or Vector2.zero
		return true
	end
	imgLabel.Image = ""
	imgLabel.ImageRectOffset = Vector2.zero
	imgLabel.ImageRectSize = Vector2.zero
	return false
end

ManualUI.GetIcon = ResolveIconAsset
ManualUI.GetIconData = ResolveIconData

function ManualUI.PreloadLucideIcons()
	LoadFullLucidePack()
	return LucidePackLoaded
end

function ManualUI.RegisterIcon(name, asset)
	local key = NormalizeIconName(name)
	if key == "" then
		return false
	end
	if type(asset) == "number" then
		LucideAssets[key] = "rbxassetid://" .. tostring(math.floor(asset))
		return true
	elseif type(asset) == "string" and asset ~= "" then
		LucideAssets[key] = asset
		return true
	elseif type(asset) == "table" then
		local normalized = NormalizeIconData(asset)
		if normalized then
			LucideAssets[key] = normalized
			return true
		end
	end
	return false
end

function ManualUI.ListIcons()
	LoadFullLucidePack()
	local names = {}
	for k in pairs(LucideAssets) do
		table.insert(names, k)
	end
	table.sort(names)
	return names
end

local function ResolveIconColor(icon, customColor, fallback)
	if typeof(customColor) == "Color3" then
		return customColor
	end
	if type(icon) == "string" and icon ~= "" then
		local raw = NormalizeIconName(icon)
		local mapped = IconColorMap[raw] or IconColorMap[IconAliases[raw] or raw]
		if mapped then
			return mapped
		end
	end
	return fallback
end

-- ================= UI PRIMITIVE HELPERS =================
local function CreateCorner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 6)
	c.Parent = parent
	return c
end

local function CreateStroke(parent, color, thickness)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness or 1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function CreateIosIconBadge(parent, iconProp, customColor, fallbackColor, sizePx, posUDim, cornerPx, iconPx)
	local bg = Instance.new("Frame")
	bg.Name = "IconBg"
	bg.Size = UDim2.fromOffset(sizePx, sizePx)
	bg.Position = posUDim
	bg.BackgroundColor3 = ResolveIconColor(iconProp, customColor, fallbackColor)
	bg.BackgroundTransparency = 0
	bg.BorderSizePixel = 0
	bg.Parent = parent
	CreateCorner(bg, cornerPx or 6)

	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 220)),
	})
	grad.Parent = bg

	local iconData = ResolveIconData(iconProp)
	local visual
	if iconData then
		local img = Instance.new("ImageLabel")
		img.Name = "Icon"
		img.Size = UDim2.fromOffset(iconPx, iconPx)
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Position = UDim2.fromScale(0.5, 0.5)
		img.BackgroundTransparency = 1
		img.Image = iconData.Image
		img.ImageRectOffset = iconData.ImageRectOffset or Vector2.zero
		img.ImageRectSize = iconData.ImageRectSize or Vector2.zero
		img.ImageColor3 = Color3.fromRGB(255, 255, 255)
		img.ScaleType = Enum.ScaleType.Fit
		img.Parent = bg
		visual = img
	else
		local lbl = Instance.new("TextLabel")
		lbl.Name = "Icon"
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundTransparency = 1
		lbl.Text = (type(iconProp) == "string" and iconProp ~= "") and iconProp or "•"
		lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		lbl.TextSize = math.max(iconPx - 2, 10)
		lbl.FontFace = Fonts.SemiBold
		lbl.Parent = bg
		visual = lbl
	end

	return bg, visual
end

local function TweenObj(obj, duration, props)
	local info = TweenInfo.new(duration or 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local tw = TweenService:Create(obj, info, props)
	tw:Play()
	return tw
end

local function MakeDivider(parent, color, layoutOrder, insetPx, transparency)
	if insetPx and insetPx > 0 then
		local wrap = Instance.new("Frame")
		wrap.Name = "Divider"
		wrap.Size = UDim2.new(1, 0, 0, 1)
		wrap.BackgroundTransparency = 1
		wrap.BorderSizePixel = 0
		if layoutOrder then
			wrap.LayoutOrder = layoutOrder
		end
		wrap.Parent = parent

		local line = Instance.new("Frame")
		line.Name = "Line"
		line.Position = UDim2.fromOffset(insetPx, 0)
		line.Size = UDim2.new(1, -(insetPx * 2), 0, 1)
		line.BackgroundColor3 = color
		line.BackgroundTransparency = if transparency ~= nil then transparency else 0.93
		line.BorderSizePixel = 0
		line.Parent = wrap
		return wrap
	end

	local line = Instance.new("Frame")
	line.Name = "Divider"
	line.Size = UDim2.new(1, 0, 0, 1)
	line.BackgroundColor3 = color
	line.BackgroundTransparency = if transparency ~= nil then transparency else 0
	line.BorderSizePixel = 0
	if layoutOrder then
		line.LayoutOrder = layoutOrder
	end
	line.Parent = parent
	return line
end

local function KeyCodeName(kc)
	if typeof(kc) ~= "EnumItem" then
		return "None"
	end
	local map = {
		RightControl = "RCtrl",
		LeftControl = "LCtrl",
		RightShift = "RShift",
		LeftShift = "LShift",
		RightAlt = "RAlt",
		LeftAlt = "LAlt",
	}
	return map[kc.Name] or kc.Name
end

local function SerializeValue(val)
	local t = typeof(val)
	if t == "boolean" or t == "number" or t == "string" then
		return val
	elseif t == "EnumItem" then
		return { __enum = tostring(val.EnumType), name = val.Name }
	elseif t == "table" then
		local out = {}
		for k, v in pairs(val) do
			out[tostring(k)] = v
		end
		return out
	end
	return nil
end

local function DeserializeValue(raw)
	if type(raw) == "table" and raw.__enum == "KeyCode" and type(raw.name) == "string" then
		local ok, kc = pcall(function()
			return (Enum.KeyCode :: any)[raw.name]
		end)
		if ok and typeof(kc) == "EnumItem" then
			return kc
		end
		return nil
	end
	return raw
end

-- ================= CREATE WINDOW =================
local function ResolveWindowSize(raw)
	if typeof(raw) == "UDim2" then
		return raw
	elseif typeof(raw) == "Vector2" then
		return UDim2.fromOffset(raw.X, raw.Y)
	elseif type(raw) == "table" then
		local p = NormalizeProps(raw)
		local w = tonumber(raw[1] or p.x or p.width or p.w) or 760
		local h = tonumber(raw[2] or p.y or p.height or p.h) or 540
		return UDim2.fromOffset(w, h)
	end
	return UDim2.fromOffset(760, 540)
end

local KeyCodeAliases = {
	rctrl = Enum.KeyCode.RightControl,
	rightctrl = Enum.KeyCode.RightControl,
	lctrl = Enum.KeyCode.LeftControl,
	leftctrl = Enum.KeyCode.LeftControl,
	rshift = Enum.KeyCode.RightShift,
	lshift = Enum.KeyCode.LeftShift,
	ralt = Enum.KeyCode.RightAlt,
	lalt = Enum.KeyCode.LeftAlt,
	esc = Enum.KeyCode.Escape,
	del = Enum.KeyCode.Delete,
	ins = Enum.KeyCode.Insert,
}

local function ResolveKeyCode(raw, fallback)
	if raw == false then
		return false
	elseif raw == nil then
		return fallback
	elseif typeof(raw) == "EnumItem" and raw.EnumType == Enum.KeyCode then
		return raw
	elseif type(raw) == "string" then
		local direct = Enum.KeyCode[raw]
		if direct then
			return direct
		end
		local cleaned = string.lower(raw):gsub("[%s_%-]+", "")
		if KeyCodeAliases[cleaned] then
			return KeyCodeAliases[cleaned]
		end
		for _, item in ipairs(Enum.KeyCode:GetEnumItems()) do
			if string.lower(item.Name) == cleaned then
				return item
			end
		end
	end
	return fallback
end

function ManualUI:CreateWindow(props)
	local p = NormalizeProps(props)
	local GuiName = tostring(p.guiname or "ManualUI_Root")
	local Theme = ResolveTheme(p.theme)
	local SidebarWidth = tonumber(p.sidebarwidth) or 215
	local WindowSize = ResolveWindowSize(p.size)
	local MinimizeKey = ResolveKeyCode(p.minimizekey, Enum.KeyCode.RightControl)
	local ConfigFolder = tostring(p.configfolder or "ManualUI_Configs")
	local WindowTitle = tostring(p.title or "ManualUI")

	-- Cleanup any previous instance (for reload / re-execution)
	local env = SafeGetEnv()
	if env and type(env.__ManualUICleanup) == "function" then
		pcall(env.__ManualUICleanup)
		env.__ManualUICleanup = nil
	end

	for _, container in ipairs({ SafeGetHui(), CoreGui, LocalPlayer:FindFirstChild("PlayerGui") }) do
		if container then
			local old = container:FindFirstChild(GuiName)
			if old then
				pcall(function()
					old:Destroy()
				end)
			end
		end
	end

	local Connections = {}
	local function Track(conn)
		table.insert(Connections, conn)
		return conn
	end

	local Destroyed = false
	local Visible = true

	-- ScreenGui
	local ScreenGui = Instance.new("ScreenGui")
	ScreenGui.Name = GuiName
	ScreenGui.ResetOnSpawn = false
	ScreenGui.IgnoreGuiInset = true
	ScreenGui.AutoLocalize = false
	ScreenGui.DisplayOrder = tonumber(p.displayorder) or 999990
	ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	ScreenGui.Parent = GetGuiParent()

	-- Main Frame
	local Main = Instance.new("Frame")
	Main.Name = "Window"
	Main.Size = WindowSize
	Main.AnchorPoint = Vector2.new(0.5, 0.5)
	Main.Position = UDim2.fromScale(0.5, 0.5)
	Main.BackgroundColor3 = Theme.MainBg
	Main.BorderSizePixel = 0
	Main.ClipsDescendants = true
	Main.Parent = ScreenGui
	CreateCorner(Main, 14)
	CreateStroke(Main, Theme.WindowBorder, 1)

	-- Restore Pill (shown when minimized)
	local RestorePill = Instance.new("TextButton")
	RestorePill.Name = "RestorePill"
	RestorePill.Size = UDim2.fromOffset(148, 32)
	RestorePill.AnchorPoint = Vector2.new(0.5, 0.5)
	RestorePill.Position = UDim2.fromScale(0.5, 0.25)
	RestorePill.BackgroundColor3 = Color3.fromRGB(36, 38, 48)
	RestorePill.BackgroundTransparency = 0.18
	RestorePill.BorderSizePixel = 0
	RestorePill.AutoButtonColor = false
	RestorePill.Visible = false
	RestorePill.Text = ""
	RestorePill.Parent = ScreenGui
	CreateCorner(RestorePill, 16)
	local restoreStroke = CreateStroke(RestorePill, Color3.fromRGB(148, 156, 182), 1)
	restoreStroke.Transparency = 0.62

	local PillDot = Instance.new("Frame")
	PillDot.Size = UDim2.fromOffset(8, 8)
	PillDot.Position = UDim2.new(0, 12, 0.5, -4)
	PillDot.BackgroundColor3 = Theme.Accent
	PillDot.BorderSizePixel = 0
	PillDot.Parent = RestorePill
	CreateCorner(PillDot, 4)

	local PillLbl = Instance.new("TextLabel")
	PillLbl.Size = UDim2.new(1, -30, 1, 0)
	PillLbl.Position = UDim2.fromOffset(26, 0)
	PillLbl.BackgroundTransparency = 1
	PillLbl.Text = WindowTitle
	PillLbl.TextColor3 = Theme.Text
	PillLbl.TextSize = 12
	PillLbl.FontFace = Fonts.SemiBold
	PillLbl.TextXAlignment = Enum.TextXAlignment.Left
	PillLbl.TextTruncate = Enum.TextTruncate.AtEnd
	PillLbl.Parent = RestorePill

	-- Floating Popover Overlay Layer (keeps dropdowns from stretching rows/cards)
	local OverlayLayer = Instance.new("Frame")
	OverlayLayer.Name = "Overlays"
	OverlayLayer.Size = UDim2.fromScale(1, 1)
	OverlayLayer.BackgroundTransparency = 1
	OverlayLayer.ZIndex = 20
	OverlayLayer.Parent = ScreenGui

	local OverlayBackdrop = Instance.new("TextButton")
	OverlayBackdrop.Name = "OverlayBackdrop"
	OverlayBackdrop.Size = UDim2.fromScale(1, 1)
	OverlayBackdrop.BackgroundTransparency = 1
	OverlayBackdrop.AutoButtonColor = false
	OverlayBackdrop.Text = ""
	OverlayBackdrop.Visible = false
	OverlayBackdrop.ZIndex = 1
	OverlayBackdrop.Parent = OverlayLayer

	local ActiveDropdownClose = nil
	local function CloseActiveDropdown()
		if type(ActiveDropdownClose) == "function" then
			local fn = ActiveDropdownClose
			ActiveDropdownClose = nil
			fn()
		end
		OverlayBackdrop.Visible = false
	end

	Track(OverlayBackdrop.MouseButton1Click:Connect(function()
		CloseActiveDropdown()
	end))

	-- Notification Stack
	local NotifyHolder = Instance.new("Frame")
	NotifyHolder.Name = "Notifications"
	NotifyHolder.Size = UDim2.fromOffset(320, 420)
	NotifyHolder.AnchorPoint = Vector2.new(1, 1)
	NotifyHolder.Position = UDim2.new(1, -18, 1, -28)
	NotifyHolder.BackgroundTransparency = 1
	NotifyHolder.Parent = ScreenGui

	local NotifyLayout = Instance.new("UIListLayout")
	NotifyLayout.SortOrder = Enum.SortOrder.LayoutOrder
	NotifyLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	NotifyLayout.Padding = UDim.new(0, 10)
	NotifyLayout.Parent = NotifyHolder

	-- Draggable Window Helper
	local function AttachDrag(handle, target)
		local dragging = false
		local dragStart
		local startPos

		Track(handle.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragStart = input.Position
				startPos = target.Position
			end
		end))

		Track(UserInputService.InputChanged:Connect(function(input)
			if not dragging then
				return
			end
			if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
				local delta = input.Position - dragStart
				target.Position = UDim2.new(
					startPos.X.Scale,
					startPos.X.Offset + delta.X,
					startPos.Y.Scale,
					startPos.Y.Offset + delta.Y
				)
			end
		end))

		Track(UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end))
	end

	-- ================= BODY: 2 PARTS (SIDEBAR + 1-COLUMN CONTENT) =================
	local Body = Instance.new("Frame")
	Body.Name = "Body"
	Body.Position = UDim2.fromOffset(0, 0)
	Body.Size = UDim2.fromScale(1, 1)
	Body.BackgroundTransparency = 1
	Body.Parent = Main

	-- PART 1: SIDEBAR (Brand Header + Tabs + Footer)
	local Sidebar = Instance.new("Frame")
	Sidebar.Name = "Sidebar"
	Sidebar.Size = UDim2.new(0, SidebarWidth, 1, 0)
	Sidebar.BackgroundTransparency = 1
	Sidebar.BorderSizePixel = 0
	Sidebar.Parent = Body

	local SidebarRightBorder = Instance.new("Frame")
	SidebarRightBorder.Size = UDim2.new(0, 1, 1, 0)
	SidebarRightBorder.Position = UDim2.new(1, -1, 0, 0)
	SidebarRightBorder.BackgroundColor3 = Theme.SoftBorder
	SidebarRightBorder.BorderSizePixel = 0
	SidebarRightBorder.Parent = Sidebar

	-- Sidebar Brand Header (Icon | Title / SubTitle)
	local BRAND_ICON_ID = "135864740534728"
	local BRAND_DISCORD = "discord.gg/rS4Sj9btBY"

	local BrandHeight = 60
	local BrandHeader = Instance.new("Frame")
	BrandHeader.Name = "BrandHeader"
	BrandHeader.Size = UDim2.new(1, -1, 0, BrandHeight)
	BrandHeader.BackgroundTransparency = 1
	BrandHeader.Parent = Sidebar

	local BrandBottomBorder = Instance.new("Frame")
	BrandBottomBorder.Size = UDim2.new(1, 0, 0, 1)
	BrandBottomBorder.Position = UDim2.new(0, 0, 1, -1)
	BrandBottomBorder.BackgroundColor3 = Theme.SoftBorder
	BrandBottomBorder.BorderSizePixel = 0
	BrandBottomBorder.Parent = BrandHeader

	local BrandLogoFrame = Instance.new("Frame")
	BrandLogoFrame.Name = "BrandLogo"
	BrandLogoFrame.Size = UDim2.fromOffset(36, 36)
	BrandLogoFrame.Position = UDim2.new(0, 12, 0.5, -18)
	BrandLogoFrame.BackgroundColor3 = Color3.fromRGB(24, 26, 34)
	BrandLogoFrame.BorderSizePixel = 0
	BrandLogoFrame.ClipsDescendants = true
	BrandLogoFrame.Parent = BrandHeader
	CreateCorner(BrandLogoFrame, 10)
	local brandLogoStroke = CreateStroke(BrandLogoFrame, Color3.fromRGB(64, 68, 86), 1)
	brandLogoStroke.Transparency = 0.35

	local BrandIconImg = Instance.new("ImageLabel")
	BrandIconImg.Name = "BrandIcon"
	BrandIconImg.Size = UDim2.fromScale(1, 1)
	BrandIconImg.BackgroundTransparency = 1
	BrandIconImg.BorderSizePixel = 0
	BrandIconImg.ScaleType = Enum.ScaleType.Fit
	BrandIconImg.Parent = BrandLogoFrame
	local BrandIconCorner = CreateCorner(BrandIconImg, 10)

	local BrandIconTxt = Instance.new("TextLabel")
	BrandIconTxt.Name = "BrandIconText"
	BrandIconTxt.Size = UDim2.fromScale(1, 1)
	BrandIconTxt.BackgroundTransparency = 1
	BrandIconTxt.Text = ""
	BrandIconTxt.TextColor3 = Color3.fromRGB(255, 255, 255)
	BrandIconTxt.TextSize = 18
	BrandIconTxt.FontFace = Fonts.SemiBold
	BrandIconTxt.Visible = false
	BrandIconTxt.Parent = BrandLogoFrame

	local TitleLabel = Instance.new("TextLabel")
	TitleLabel.Name = "Title"
	TitleLabel.Size = UDim2.new(1, -64, 0, 18)
	TitleLabel.Position = UDim2.fromOffset(56, 13)
	TitleLabel.BackgroundTransparency = 1
	TitleLabel.Text = WindowTitle
	TitleLabel.TextColor3 = Theme.Text
	TitleLabel.TextSize = 14
	TitleLabel.FontFace = Fonts.SemiBold
	TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
	TitleLabel.TextTruncate = Enum.TextTruncate.AtEnd
	TitleLabel.Parent = BrandHeader

	local rawSub = if p.subtitle ~= nil then p.subtitle elseif p.sub ~= nil then p.sub elseif p.discord ~= nil then p.discord else BRAND_DISCORD
	local initSubText = (rawSub == false) and "" or tostring(rawSub)

	local SubLabel = Instance.new("TextButton")
	SubLabel.Name = "SubLabel"
	SubLabel.Size = UDim2.new(1, -64, 0, 14)
	SubLabel.Position = UDim2.fromOffset(56, 33)
	SubLabel.BackgroundTransparency = 1
	SubLabel.AutoButtonColor = false
	SubLabel.Text = initSubText
	SubLabel.TextColor3 = Theme.SubText
	SubLabel.TextSize = 10
	SubLabel.FontFace = Fonts.Mono
	SubLabel.TextXAlignment = Enum.TextXAlignment.Left
	SubLabel.TextTruncate = Enum.TextTruncate.AtEnd
	SubLabel.Parent = BrandHeader

	local function UpdateBrandLayout()
		local hasIcon = BrandLogoFrame.Visible
		local hasSub = SubLabel.Text ~= ""
		local textX = hasIcon and 56 or 14
		local widthOff = hasIcon and -64 or -24
		TitleLabel.Size = UDim2.new(1, widthOff, 0, 18)
		TitleLabel.Position = UDim2.fromOffset(textX, hasSub and 13 or 21)
		SubLabel.Size = UDim2.new(1, widthOff, 0, 14)
		SubLabel.Position = UDim2.fromOffset(textX, 33)
		SubLabel.Visible = hasSub
	end

	local function ApplyBrandIcon(iconProp, iconColorProp)
		if iconProp == false or iconProp == "" then
			BrandLogoFrame.Visible = false
			UpdateBrandLayout()
			return
		end

		BrandLogoFrame.Visible = true
		local customBg = typeof(iconColorProp) == "Color3" and iconColorProp or nil

		local function SetFullBleedImage(imgStr, rectOffset, rectSize)
			BrandIconTxt.Visible = false
			BrandIconImg.Visible = true
			BrandIconImg.AnchorPoint = Vector2.new(0, 0)
			BrandIconImg.Position = UDim2.fromScale(0, 0)
			BrandIconImg.Size = UDim2.fromScale(1, 1)
			BrandIconImg.Image = imgStr
			BrandIconImg.ImageRectOffset = rectOffset or Vector2.zero
			BrandIconImg.ImageRectSize = rectSize or Vector2.zero
			BrandIconImg.ImageColor3 = Color3.fromRGB(255, 255, 255)
			BrandIconCorner.CornerRadius = UDim.new(0, 10)
			BrandLogoFrame.BackgroundColor3 = customBg or Color3.fromRGB(24, 26, 34)
		end

		if iconProp == nil then
			SetFullBleedImage("rbxthumb://type=Asset&id=" .. BRAND_ICON_ID .. "&w=150&h=150")
			UpdateBrandLayout()
			return
		end

		if type(iconProp) == "number" then
			SetFullBleedImage("rbxthumb://type=Asset&id=" .. tostring(math.floor(iconProp)) .. "&w=150&h=150")
			UpdateBrandLayout()
			return
		end

		if type(iconProp) == "string" then
			local trimmed = iconProp:gsub("^%s+", ""):gsub("%s+$", "")
			local lowerTrim = string.lower(trimmed)
			if trimmed:match("^%d+$") then
				SetFullBleedImage("rbxthumb://type=Asset&id=" .. trimmed .. "&w=150&h=150")
				UpdateBrandLayout()
				return
			elseif lowerTrim:sub(1, 13) == "rbxassetid://"
				or lowerTrim:sub(1, 11) == "rbxthumb://"
				or lowerTrim:sub(1, 11) == "rbxasset://"
				or lowerTrim:sub(1, 7) == "http://"
				or lowerTrim:sub(1, 8) == "https://" then
				SetFullBleedImage(trimmed)
				UpdateBrandLayout()
				return
			end
		end

		local iconData = ResolveIconData(iconProp)
		if iconData then
			BrandIconTxt.Visible = false
			BrandIconImg.Visible = true
			BrandIconImg.AnchorPoint = Vector2.new(0.5, 0.5)
			BrandIconImg.Position = UDim2.fromScale(0.5, 0.5)
			BrandIconImg.Size = UDim2.fromOffset(20, 20)
			BrandIconImg.Image = iconData.Image
			BrandIconImg.ImageRectOffset = iconData.ImageRectOffset or Vector2.zero
			BrandIconImg.ImageRectSize = iconData.ImageRectSize or Vector2.zero
			BrandIconImg.ImageColor3 = Color3.fromRGB(255, 255, 255)
			BrandIconCorner.CornerRadius = UDim.new(0, 0)
			BrandLogoFrame.BackgroundColor3 = ResolveIconColor(iconProp, customBg, Theme.Accent)
		else
			BrandIconImg.Visible = false
			BrandIconTxt.Visible = true
			BrandIconTxt.Text = tostring(iconProp)
			BrandLogoFrame.BackgroundColor3 = customBg or Theme.Accent
		end
		UpdateBrandLayout()
	end

	ApplyBrandIcon(p.icon, p.iconcolor)

	local FooterHeight = 54
	local TabScroll = Instance.new("ScrollingFrame")
	TabScroll.Name = "TabList"
	TabScroll.Position = UDim2.fromOffset(0, BrandHeight)
	TabScroll.Size = UDim2.new(1, -1, 1, -(BrandHeight + FooterHeight))
	TabScroll.BackgroundTransparency = 1
	TabScroll.BorderSizePixel = 0
	TabScroll.CanvasSize = UDim2.fromOffset(0, 0)
	TabScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	TabScroll.ScrollBarThickness = 2
	TabScroll.ScrollBarImageColor3 = Theme.Border
	TabScroll.Parent = Sidebar

	local TabPad = Instance.new("UIPadding")
	TabPad.PaddingTop = UDim.new(0, 8)
	TabPad.PaddingBottom = UDim.new(0, 10)
	TabPad.PaddingLeft = UDim.new(0, 10)
	TabPad.PaddingRight = UDim.new(0, 10)
	TabPad.Parent = TabScroll

	local TabListLayout = Instance.new("UIListLayout")
	TabListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	TabListLayout.Padding = UDim.new(0, 4)
	TabListLayout.Parent = TabScroll

	-- Sidebar Footer
	local Footer = Instance.new("Frame")
	Footer.Name = "Footer"
	Footer.Size = UDim2.new(1, -1, 0, FooterHeight)
	Footer.Position = UDim2.new(0, 0, 1, -FooterHeight)
	Footer.BackgroundTransparency = 1
	Footer.Parent = Sidebar

	local FooterTopBorder = Instance.new("Frame")
	FooterTopBorder.Size = UDim2.new(1, 0, 0, 1)
	FooterTopBorder.BackgroundColor3 = Theme.SoftBorder
	FooterTopBorder.BorderSizePixel = 0
	FooterTopBorder.Parent = Footer

	local FooterUserId = tonumber(p.footeruserid) or (LocalPlayer and LocalPlayer.UserId) or 0

	local AvatarFrame = Instance.new("Frame")
	AvatarFrame.Name = "AvatarFrame"
	AvatarFrame.Size = UDim2.fromOffset(32, 32)
	AvatarFrame.Position = UDim2.new(0, 10, 0.5, -16)
	AvatarFrame.BackgroundColor3 = Theme.ElementBg
	AvatarFrame.BorderSizePixel = 0
	AvatarFrame.Parent = Footer
	CreateCorner(AvatarFrame, 16)
	CreateStroke(AvatarFrame, Theme.Border, 1)

	local AvatarImg = Instance.new("ImageLabel")
	AvatarImg.Name = "Avatar"
	AvatarImg.Size = UDim2.fromScale(1, 1)
	AvatarImg.BackgroundTransparency = 1
	AvatarImg.ScaleType = Enum.ScaleType.Crop
	AvatarImg.Parent = AvatarFrame
	CreateCorner(AvatarImg, 16)

	local function SetFooterAvatar(uid)
		local idNum = tonumber(uid) or 0
		if idNum <= 0 then
			AvatarImg.Image = ""
			return
		end
		AvatarImg.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(idNum) .. "&w=100&h=100"
		task.spawn(function()
			local ok, thumb, isReady = pcall(function()
				return Players:GetUserThumbnailAsync(idNum, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
			end)
			if ok and isReady and type(thumb) == "string" and thumb ~= "" and AvatarImg.Parent then
				AvatarImg.Image = thumb
			end
		end)
	end

	SetFooterAvatar(FooterUserId)

	local FooterTitle = Instance.new("TextLabel")
	FooterTitle.Size = UDim2.new(1, -58, 0, 17)
	FooterTitle.Position = UDim2.fromOffset(50, 10)
	FooterTitle.BackgroundTransparency = 1
	FooterTitle.Text = tostring(p.footertitle or (LocalPlayer and LocalPlayer.Name) or "Client")
	FooterTitle.TextColor3 = Theme.Text
	FooterTitle.TextSize = 12
	FooterTitle.FontFace = Fonts.Medium
	FooterTitle.TextXAlignment = Enum.TextXAlignment.Left
	FooterTitle.TextTruncate = Enum.TextTruncate.AtEnd
	FooterTitle.Parent = Footer

	local FooterSub = Instance.new("TextLabel")
	FooterSub.Size = UDim2.new(1, -58, 0, 14)
	FooterSub.Position = UDim2.fromOffset(50, 29)
	FooterSub.BackgroundTransparency = 1
	FooterSub.Text = tostring(p.footersub or (FooterUserId > 0 and tostring(FooterUserId) or "-"))
	FooterSub.TextColor3 = Theme.SubText
	FooterSub.TextSize = 11
	FooterSub.FontFace = Fonts.Mono
	FooterSub.TextXAlignment = Enum.TextXAlignment.Left
	FooterSub.TextTruncate = Enum.TextTruncate.AtEnd
	FooterSub.Parent = Footer

	-- PART 2: CONTENT PANEL (Top Controls + 1-Column Pages)
	local ContentPanel = Instance.new("Frame")
	ContentPanel.Name = "ContentPanel"
	ContentPanel.Position = UDim2.fromOffset(SidebarWidth, 0)
	ContentPanel.Size = UDim2.new(1, -SidebarWidth, 1, 0)
	ContentPanel.BackgroundTransparency = 1
	ContentPanel.Parent = Body

	local ContentTopHeight = 60
	local ContentTopbar = Instance.new("Frame")
	ContentTopbar.Name = "ContentTopbar"
	ContentTopbar.Size = UDim2.new(1, 0, 0, ContentTopHeight)
	ContentTopbar.BackgroundTransparency = 1
	ContentTopbar.Parent = ContentPanel

	local ContentTopBorder = Instance.new("Frame")
	ContentTopBorder.Size = UDim2.new(1, 0, 0, 1)
	ContentTopBorder.Position = UDim2.new(0, 0, 1, -1)
	ContentTopBorder.BackgroundColor3 = Theme.SoftBorder
	ContentTopBorder.BorderSizePixel = 0
	ContentTopBorder.Parent = ContentTopbar

	-- Left: Search Bar (Compact Capsule)
	local SearchWrap = Instance.new("Frame")
	SearchWrap.Name = "SearchWrap"
	SearchWrap.Size = UDim2.fromOffset(220, 32)
	SearchWrap.Position = UDim2.new(0, 18, 0.5, -16)
	SearchWrap.BackgroundColor3 = Color3.fromRGB(24, 25, 32)
	SearchWrap.BackgroundTransparency = 0.12
	SearchWrap.BorderSizePixel = 0
	SearchWrap.Parent = ContentTopbar
	CreateCorner(SearchWrap, 16)
	local searchStroke = CreateStroke(SearchWrap, Color3.fromRGB(62, 65, 80), 1)
	searchStroke.Transparency = 0.35

	local SearchIcon = Instance.new("ImageLabel")
	SearchIcon.Name = "SearchIcon"
	SearchIcon.Size = UDim2.fromOffset(14, 14)
	SearchIcon.Position = UDim2.new(0, 12, 0.5, -7)
	SearchIcon.BackgroundTransparency = 1
	ApplyIconToImage(SearchIcon, "search")
	SearchIcon.ImageColor3 = Theme.SubText
	SearchIcon.ScaleType = Enum.ScaleType.Fit
	SearchIcon.Parent = SearchWrap

	local SearchBox = Instance.new("TextBox")
	SearchBox.Name = "SearchBox"
	SearchBox.Size = UDim2.new(1, -40, 1, 0)
	SearchBox.Position = UDim2.fromOffset(32, 0)
	SearchBox.BackgroundTransparency = 1
	SearchBox.ClearTextOnFocus = false
	SearchBox.Text = ""
	SearchBox.PlaceholderText = "Search..."
	SearchBox.PlaceholderColor3 = Theme.SubText
	SearchBox.TextColor3 = Theme.Text
	SearchBox.TextSize = 13
	SearchBox.FontFace = Fonts.Regular
	SearchBox.TextXAlignment = Enum.TextXAlignment.Left
	SearchBox.Parent = SearchWrap

	Track(SearchBox.Focused:Connect(function()
		TweenObj(searchStroke, 0.14, { Color = Theme.Accent, Transparency = 0 })
	end))
	Track(SearchBox.FocusLost:Connect(function()
		TweenObj(searchStroke, 0.14, { Color = Color3.fromRGB(62, 65, 80), Transparency = 0.35 })
	end))

	-- Right: iOS 26 Liquid Glass Action Pill
	local ActionPill = Instance.new("Frame")
	ActionPill.Name = "ActionPill"
	ActionPill.AutomaticSize = Enum.AutomaticSize.X
	ActionPill.Size = UDim2.new(0, 0, 0, 32)
	ActionPill.AnchorPoint = Vector2.new(1, 0.5)
	ActionPill.Position = UDim2.new(1, -18, 0.5, 0)
	ActionPill.BackgroundColor3 = Color3.fromRGB(36, 38, 48)
	ActionPill.BackgroundTransparency = 0.22
	ActionPill.BorderSizePixel = 0
	ActionPill.Parent = ContentTopbar
	CreateCorner(ActionPill, 16)

	local ActionGlassGrad = Instance.new("UIGradient")
	ActionGlassGrad.Rotation = 90
	ActionGlassGrad.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(185, 192, 212))
	ActionGlassGrad.Parent = ActionPill

	local actionStroke = CreateStroke(ActionPill, Color3.fromRGB(148, 156, 182), 1)
	actionStroke.Transparency = 0.62

	local ActionStrokeGrad = Instance.new("UIGradient")
	ActionStrokeGrad.Rotation = 90
	ActionStrokeGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(0.5, 0.65),
		NumberSequenceKeypoint.new(1, 0.85),
	})
	ActionStrokeGrad.Parent = actionStroke

	local ActionPad = Instance.new("UIPadding")
	ActionPad.PaddingLeft = UDim.new(0, 3)
	ActionPad.PaddingRight = UDim.new(0, 3)
	ActionPad.PaddingTop = UDim.new(0, 3)
	ActionPad.PaddingBottom = UDim.new(0, 3)
	ActionPad.Parent = ActionPill

	local ActionLayout = Instance.new("UIListLayout")
	ActionLayout.FillDirection = Enum.FillDirection.Horizontal
	ActionLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	ActionLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	ActionLayout.SortOrder = Enum.SortOrder.LayoutOrder
	ActionLayout.Padding = UDim.new(0, 2)
	ActionLayout.Parent = ActionPill

	local function MakeIosActionBtn(name, iconName, order, isDanger)
		local btn = Instance.new("TextButton")
		btn.Name = name
		btn.Size = UDim2.fromOffset(28, 26)
		btn.BackgroundColor3 = isDanger and Color3.fromRGB(255, 69, 58) or Color3.fromRGB(255, 255, 255)
		btn.BackgroundTransparency = 1
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = false
		btn.Text = ""
		btn.LayoutOrder = order
		btn.Parent = ActionPill
		CreateCorner(btn, 13)

		local ico = Instance.new("ImageLabel")
		ico.Size = UDim2.fromOffset(14, 14)
		ico.AnchorPoint = Vector2.new(0.5, 0.5)
		ico.Position = UDim2.fromScale(0.5, 0.5)
		ico.BackgroundTransparency = 1
		ApplyIconToImage(ico, iconName)
		ico.ImageColor3 = Color3.fromRGB(220, 224, 236)
		ico.ScaleType = Enum.ScaleType.Fit
		ico.Parent = btn

		local hoverAlpha = isDanger and 0.76 or 0.86
		local hoverColor = isDanger and Color3.fromRGB(255, 105, 97) or Color3.fromRGB(255, 255, 255)
		local pressAlpha = isDanger and 0.62 or 0.76
		local hovering = false

		Track(btn.MouseEnter:Connect(function()
			hovering = true
			TweenObj(btn, 0.14, { BackgroundTransparency = hoverAlpha })
			TweenObj(ico, 0.14, { ImageColor3 = hoverColor })
		end))
		Track(btn.MouseLeave:Connect(function()
			hovering = false
			TweenObj(btn, 0.14, { BackgroundTransparency = 1 })
			TweenObj(ico, 0.14, { ImageColor3 = Color3.fromRGB(220, 224, 236) })
		end))
		Track(btn.MouseButton1Down:Connect(function()
			TweenObj(btn, 0.08, { BackgroundTransparency = pressAlpha })
		end))
		Track(btn.MouseButton1Up:Connect(function()
			TweenObj(btn, 0.1, { BackgroundTransparency = hovering and hoverAlpha or 1 })
		end))
		return btn
	end

	local MinBtn = MakeIosActionBtn("MinBtn", "minus", 1, false)

	local ActionDivider = Instance.new("Frame")
	ActionDivider.Name = "ActionDivider"
	ActionDivider.Size = UDim2.fromOffset(1, 14)
	ActionDivider.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	ActionDivider.BackgroundTransparency = 0.86
	ActionDivider.BorderSizePixel = 0
	ActionDivider.LayoutOrder = 2
	ActionDivider.Parent = ActionPill

	local CloseBtn = MakeIosActionBtn("CloseBtn", "x", 3, true)

	AttachDrag(BrandHeader, Main)
	AttachDrag(ContentTopbar, Main)

	local PageContainer = Instance.new("Frame")
	PageContainer.Name = "Pages"
	PageContainer.Position = UDim2.fromOffset(0, ContentTopHeight)
	PageContainer.Size = UDim2.new(1, 0, 1, -ContentTopHeight)
	PageContainer.BackgroundTransparency = 1
	PageContainer.ClipsDescendants = true
	PageContainer.Parent = ContentPanel

	-- ================= WINDOW OBJECT & PUBLIC API =================
	local Window = {
		Options = {},
		Tabs = {},
		ActiveTab = nil,
		Theme = Theme,
		ScreenGui = ScreenGui,
		Main = Main,
	}

	local function UpdateVisible(state)
		Visible = state == true
		Main.Visible = Visible
		RestorePill.Visible = not Visible
	end

	function Window:SetVisible(state)
		if Destroyed then
			return
		end
		if not state then
			CloseActiveDropdown()
		end
		UpdateVisible(state)
	end

	function Window:Toggle()
		self:SetVisible(not Visible)
	end

	function Window:SetTitle(title)
		local txt = tostring(title or "ManualUI")
		TitleLabel.Text = txt
		PillLbl.Text = txt
	end

	function Window:SetIcon(icon, iconColor)
		ApplyBrandIcon(icon, iconColor)
	end

	function Window:SetSubTitle(sub)
		SubLabel.Text = (sub == false or sub == nil) and "" or tostring(sub)
		UpdateBrandLayout()
	end

	function Window:SetFooter(title, sub, userId)
		if title ~= nil then
			FooterTitle.Text = tostring(title)
		end
		if sub ~= nil then
			FooterSub.Text = tostring(sub)
		end
		if userId ~= nil then
			SetFooterAvatar(userId)
		end
	end

	local NotifyOrder = 0
	function Window:Notify(nProps)
		if Destroyed then
			return
		end
		local np = NormalizeProps(nProps)
		NotifyOrder += 1
		local duration = tonumber(np.duration) or 3.5
		local nType = string.lower(tostring(np.type or "info"))

		local statusColor = Theme.Accent
		local defaultIcon = "bell"
		if nType == "success" then
			statusColor = Color3.fromRGB(48, 209, 88)
			defaultIcon = "check"
		elseif nType == "error" or nType == "danger" then
			statusColor = Theme.Danger
			defaultIcon = "x"
		elseif nType == "warn" or nType == "warning" then
			statusColor = Theme.Warn
			defaultIcon = "info"
		end

		local iconName = np.icon or defaultIcon
		local badgeColor = np.color or statusColor
		local contentText = tostring(np.content or "")

		local card = Instance.new("Frame")
		card.Name = "Toast"
		card.Size = UDim2.new(1, 0, 0, 0)
		card.AutomaticSize = Enum.AutomaticSize.Y
		card.BackgroundColor3 = Color3.fromRGB(22, 23, 29)
		card.BackgroundTransparency = 1
		card.BorderSizePixel = 0
		card.ClipsDescendants = true
		card.LayoutOrder = NotifyOrder
		card.Parent = NotifyHolder
		CreateCorner(card, 16)

		local cardScale = Instance.new("UIScale")
		cardScale.Scale = 0.94
		cardScale.Parent = card

		local cardGrad = Instance.new("UIGradient")
		cardGrad.Rotation = 90
		cardGrad.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(236, 238, 246))
		cardGrad.Parent = card

		local toastStroke = CreateStroke(card, Color3.fromRGB(116, 122, 148), 1)
		toastStroke.Transparency = 1

		local strokeGrad = Instance.new("UIGradient")
		strokeGrad.Rotation = 90
		strokeGrad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.2),
			NumberSequenceKeypoint.new(0.55, 0.65),
			NumberSequenceKeypoint.new(1, 0.85),
		})
		strokeGrad.Parent = toastStroke

		local bodyWrap = Instance.new("Frame")
		bodyWrap.Size = UDim2.new(1, 0, 0, 0)
		bodyWrap.AutomaticSize = Enum.AutomaticSize.Y
		bodyWrap.BackgroundTransparency = 1
		bodyWrap.Parent = card

		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0, 12)
		pad.PaddingBottom = UDim.new(0, 13)
		pad.PaddingLeft = UDim.new(0, 12)
		pad.PaddingRight = UDim.new(0, 12)
		pad.Parent = bodyWrap

		local IconBg, IconVisual = CreateIosIconBadge(
			bodyWrap,
			iconName,
			badgeColor,
			statusColor,
			32,
			UDim2.new(0, 0, 0, 0),
			10,
			16
		)
		IconBg.BackgroundTransparency = 1
		if IconVisual:IsA("ImageLabel") then
			IconVisual.ImageTransparency = 1
		else
			IconVisual.TextTransparency = 1
		end

		local textCol = Instance.new("Frame")
		textCol.Size = UDim2.new(1, -66, 0, 0)
		textCol.Position = UDim2.fromOffset(42, 0)
		textCol.AutomaticSize = Enum.AutomaticSize.Y
		textCol.BackgroundTransparency = 1
		textCol.Parent = bodyWrap

		local textLayout = Instance.new("UIListLayout")
		textLayout.SortOrder = Enum.SortOrder.LayoutOrder
		textLayout.Padding = UDim.new(0, 2)
		textLayout.Parent = textCol

		local nTitle = Instance.new("TextLabel")
		nTitle.Size = UDim2.new(1, 0, 0, 18)
		nTitle.BackgroundTransparency = 1
		nTitle.Text = tostring(np.title or "Notification")
		nTitle.TextColor3 = Color3.fromRGB(240, 242, 248)
		nTitle.TextTransparency = 1
		nTitle.TextSize = 14
		nTitle.FontFace = Fonts.SemiBold
		nTitle.TextXAlignment = Enum.TextXAlignment.Left
		nTitle.TextTruncate = Enum.TextTruncate.AtEnd
		nTitle.LayoutOrder = 1
		nTitle.Parent = textCol

		local nBody
		if contentText ~= "" then
			nBody = Instance.new("TextLabel")
			nBody.Size = UDim2.new(1, 0, 0, 0)
			nBody.AutomaticSize = Enum.AutomaticSize.Y
			nBody.BackgroundTransparency = 1
			nBody.Text = contentText
			nBody.TextColor3 = Theme.SubText
			nBody.TextTransparency = 1
			nBody.TextSize = 12
			nBody.FontFace = Fonts.Regular
			nBody.TextWrapped = true
			nBody.TextXAlignment = Enum.TextXAlignment.Left
			nBody.LayoutOrder = 2
			nBody.Parent = textCol
		end

		local closeBtn = Instance.new("TextButton")
		closeBtn.Name = "Dismiss"
		closeBtn.Size = UDim2.fromOffset(20, 20)
		closeBtn.AnchorPoint = Vector2.new(1, 0)
		closeBtn.Position = UDim2.new(1, 0, 0, -1)
		closeBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		closeBtn.BackgroundTransparency = 1
		closeBtn.BorderSizePixel = 0
		closeBtn.AutoButtonColor = false
		closeBtn.Text = ""
		closeBtn.Parent = bodyWrap
		CreateCorner(closeBtn, 10)

		local closeIco = Instance.new("ImageLabel")
		closeIco.Size = UDim2.fromOffset(11, 11)
		closeIco.AnchorPoint = Vector2.new(0.5, 0.5)
		closeIco.Position = UDim2.fromScale(0.5, 0.5)
		closeIco.BackgroundTransparency = 1
		ApplyIconToImage(closeIco, "x")
		closeIco.ImageColor3 = Theme.SubText
		closeIco.ImageTransparency = 1
		closeIco.ScaleType = Enum.ScaleType.Fit
		closeIco.Parent = closeBtn

		local progTrack = Instance.new("Frame")
		progTrack.Size = UDim2.new(1, -28, 0, 2)
		progTrack.AnchorPoint = Vector2.new(0, 1)
		progTrack.Position = UDim2.new(0, 14, 1, -4)
		progTrack.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		progTrack.BackgroundTransparency = 0.94
		progTrack.BorderSizePixel = 0
		progTrack.Parent = card
		CreateCorner(progTrack, 1)

		local progFill = Instance.new("Frame")
		progFill.Size = UDim2.fromScale(1, 1)
		progFill.BackgroundColor3 = badgeColor
		progFill.BackgroundTransparency = 0.25
		progFill.BorderSizePixel = 0
		progFill.Parent = progTrack
		CreateCorner(progFill, 1)

		-- Animate In
		TweenObj(cardScale, 0.2, { Scale = 1 })
		TweenObj(card, 0.2, { BackgroundTransparency = 0.04 })
		TweenObj(toastStroke, 0.2, { Transparency = 0.45 })
		TweenObj(IconBg, 0.2, { BackgroundTransparency = 0.08 })
		if IconVisual:IsA("ImageLabel") then
			TweenObj(IconVisual, 0.2, { ImageTransparency = 0 })
		else
			TweenObj(IconVisual, 0.2, { TextTransparency = 0 })
		end
		TweenObj(nTitle, 0.2, { TextTransparency = 0 })
		if nBody then
			TweenObj(nBody, 0.2, { TextTransparency = 0 })
		end
		TweenObj(closeIco, 0.2, { ImageTransparency = 0.2 })

		if duration > 0 then
			local info = TweenInfo.new(duration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)
			TweenService:Create(progFill, info, { Size = UDim2.fromScale(0, 1) }):Play()
		end

		local dismissed = false
		local function Dismiss()
			if dismissed then
				return
			end
			dismissed = true
			if not card or not card.Parent then
				return
			end
			TweenObj(cardScale, 0.16, { Scale = 0.94 })
			TweenObj(card, 0.16, { BackgroundTransparency = 1 })
			TweenObj(toastStroke, 0.16, { Transparency = 1 })
			TweenObj(IconBg, 0.16, { BackgroundTransparency = 1 })
			if IconVisual:IsA("ImageLabel") then
				TweenObj(IconVisual, 0.16, { ImageTransparency = 1 })
			else
				TweenObj(IconVisual, 0.16, { TextTransparency = 1 })
			end
			TweenObj(nTitle, 0.16, { TextTransparency = 1 })
			if nBody then
				TweenObj(nBody, 0.16, { TextTransparency = 1 })
			end
			TweenObj(closeIco, 0.16, { ImageTransparency = 1 })
			TweenObj(progTrack, 0.16, { BackgroundTransparency = 1 })
			TweenObj(progFill, 0.16, { BackgroundTransparency = 1 })
			task.delay(0.18, function()
				if card and card.Parent then
					card:Destroy()
				end
			end)
		end

		closeBtn.MouseEnter:Connect(function()
			if not dismissed then
				TweenObj(closeBtn, 0.12, { BackgroundTransparency = 0.88 })
				TweenObj(closeIco, 0.12, { ImageColor3 = Theme.Text, ImageTransparency = 0 })
			end
		end)
		closeBtn.MouseLeave:Connect(function()
			if not dismissed then
				TweenObj(closeBtn, 0.12, { BackgroundTransparency = 1 })
				TweenObj(closeIco, 0.12, { ImageColor3 = Theme.SubText, ImageTransparency = 0.2 })
			end
		end)
		closeBtn.MouseButton1Click:Connect(Dismiss)

		if duration > 0 then
			task.delay(duration, Dismiss)
		end
		return { Dismiss = Dismiss }
	end

	local function EnsureFolderPath(folderPath)
		if typeof(isfolder) ~= "function" or typeof(makefolder) ~= "function" then
			return
		end
		local acc = ""
		for segment in string.gmatch(tostring(folderPath), "[^/\\]+") do
			acc = if acc == "" then segment else (acc .. "/" .. segment)
			local okF, exists = pcall(isfolder, acc)
			if okF and not exists then
				pcall(makefolder, acc)
			end
		end
	end

	function Window:SaveConfig(configName)
		if typeof(writefile) ~= "function" then
			return false, "writefile unavailable"
		end
		local name = tostring(configName or "default")
		EnsureFolderPath(ConfigFolder)

		local payload = {}
		for id, opt in pairs(self.Options) do
			if opt and opt.GetValue then
				local sv = SerializeValue(opt:GetValue())
				if sv ~= nil then
					payload[id] = sv
				end
			elseif opt and opt.Value ~= nil then
				local sv = SerializeValue(opt.Value)
				if sv ~= nil then
					payload[id] = sv
				end
			end
		end

		local path = ConfigFolder .. "/" .. name .. ".json"
		local ok, err = pcall(function()
			writefile(path, HttpService:JSONEncode(payload))
		end)
		return ok, err
	end

	function Window:LoadConfig(configName)
		if typeof(readfile) ~= "function" or typeof(isfile) ~= "function" then
			return false, "readfile unavailable"
		end
		local name = tostring(configName or "default")
		local path = ConfigFolder .. "/" .. name .. ".json"
		local okExists, exists = pcall(isfile, path)
		if not okExists or not exists then
			return false, "config not found"
		end

		local okRead, raw = pcall(readfile, path)
		if not okRead then
			return false, raw
		end

		local okDec, decoded = pcall(function()
			return HttpService:JSONDecode(raw)
		end)
		if not okDec or type(decoded) ~= "table" then
			return false, "invalid json"
		end

		for id, val in pairs(decoded) do
			local opt = self.Options[id]
			if opt and opt.SetValue then
				opt:SetValue(DeserializeValue(val))
			end
		end
		return true
	end

	function Window:Destroy()
		if Destroyed then
			return
		end
		Destroyed = true
		for _, conn in ipairs(Connections) do
			pcall(function()
				conn:Disconnect()
			end)
		end
		table.clear(Connections)
		if ScreenGui and ScreenGui.Parent then
			ScreenGui:Destroy()
		end
	end

	-- Wire buttons & hotkeys
	Track(MinBtn.MouseButton1Click:Connect(function()
		Window:SetVisible(false)
	end))
	Track(CloseBtn.MouseButton1Click:Connect(function()
		Window:Destroy()
	end))
	Track(RestorePill.MouseButton1Click:Connect(function()
		Window:SetVisible(true)
	end))
	Track(SubLabel.MouseButton1Click:Connect(function()
		if typeof(setclipboard) == "function" then
			pcall(setclipboard, SubLabel.Text)
		end
		Window:Notify({
			Title = "Copied",
			Content = SubLabel.Text,
			Duration = 2.5,
			Type = "info",
		})
	end))

	if MinimizeKey then
		Track(UserInputService.InputBegan:Connect(function(input, gameProcessed)
			if gameProcessed then
				return
			end
			if input.KeyCode == MinimizeKey then
				Window:Toggle()
			end
		end))
	end

	Track(ScreenGui.Destroying:Connect(function()
		if not Destroyed then
			Destroyed = true
			for _, conn in ipairs(Connections) do
				pcall(function()
					conn:Disconnect()
				end)
			end
			table.clear(Connections)
		end
	end))

	if env then
		env.__ManualUICleanup = function()
			Window:Destroy()
		end
	end

	local fenv = (getfenv() :: any)
	if type(fenv.STATE) == "table" and type(fenv.STATE.onCleanup) == "function" then
		pcall(fenv.STATE.onCleanup, function()
			Window:Destroy()
		end)
	end

	Track(Main:GetPropertyChangedSignal("Position"):Connect(function()
		CloseActiveDropdown()
	end))

	-- ================= TAB & 1-COLUMN SECTION BUILDER =================
	local function ApplySearchFilter(query)
		CloseActiveDropdown()
		local q = string.lower((tostring(query or ""):gsub("^%s+", ""):gsub("%s+$", "")))
		local tab = Window.ActiveTab
		if not tab or not tab.Sections then
			return
		end
		for _, sec in ipairs(tab.Sections) do
			local visibleCount = 0
			for _, entry in ipairs(sec.Rows) do
				local match = (q == "") or (string.find(entry.SearchText, q, 1, true) ~= nil)
				entry.Frame.Visible = match
				if entry.Divider then
					entry.Divider.Visible = match and (visibleCount > 0)
				end
				if match then
					visibleCount += 1
				end
			end
			sec.Group.Visible = (visibleCount > 0) or (q == "")
		end
	end

	Track(SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
		ApplySearchFilter(SearchBox.Text)
	end))

	function Window:SelectTab(tabOrTitle)
		local target = tabOrTitle
		if type(tabOrTitle) == "string" then
			for _, t in ipairs(self.Tabs) do
				if t.Title == tabOrTitle then
					target = t
					break
				end
			end
		end
		if type(target) ~= "table" or not target.Page then
			return
		end

		CloseActiveDropdown()
		self.ActiveTab = target

		for _, t in ipairs(self.Tabs) do
			local active = (t == target)
			t.Page.Visible = active
			TweenObj(t.Button, 0.14, {
				BackgroundColor3 = active and Theme.ElementBg or Theme.SidebarBg,
				BackgroundTransparency = active and 0 or 1,
			})
			TweenObj(t.ButtonStroke, 0.14, {
				Transparency = active and 0 or 1,
			})
			TweenObj(t.TitleLabel, 0.14, {
				TextColor3 = active and Theme.Text or Theme.SubText,
			})
			TweenObj(t.IconBg, 0.14, {
				BackgroundTransparency = active and 0 or 0.2,
			})
			if t.IconVisual:IsA("ImageLabel") then
				TweenObj(t.IconVisual, 0.14, {
					ImageTransparency = active and 0 or 0.12,
				})
			else
				TweenObj(t.IconVisual, 0.14, {
					TextTransparency = active and 0 or 0.12,
				})
			end
		end

		ApplySearchFilter(SearchBox.Text)
	end

	local TabOrder = 0
	local CurrentCategory = nil
	function Window:AddCategory(cProps)
		if type(cProps) == "string" then
			cProps = { Title = cProps }
		end
		local cp = NormalizeProps(cProps)
		local catTitle = tostring(cp.title or "Category")
		CurrentCategory = catTitle

		local isFirst = (TabOrder == 0)
		TabOrder += 1

		local CatFrame = Instance.new("Frame")
		CatFrame.Name = "Category_" .. catTitle
		CatFrame.Size = UDim2.new(1, 0, 0, isFirst and 20 or 28)
		CatFrame.BackgroundTransparency = 1
		CatFrame.LayoutOrder = TabOrder
		CatFrame.Parent = TabScroll

		local CatLbl = Instance.new("TextLabel")
		CatLbl.Size = UDim2.new(1, -14, 0, 14)
		CatLbl.Position = UDim2.fromOffset(8, isFirst and 2 or 10)
		CatLbl.BackgroundTransparency = 1
		CatLbl.Text = string.upper(catTitle)
		CatLbl.TextColor3 = Color3.fromRGB(116, 118, 134)
		CatLbl.TextSize = 11
		CatLbl.FontFace = Fonts.SemiBold
		CatLbl.TextXAlignment = Enum.TextXAlignment.Left
		CatLbl.TextTruncate = Enum.TextTruncate.AtEnd
		CatLbl.Parent = CatFrame

		return CatFrame
	end

	function Window:AddTab(tProps)
		local tp = NormalizeProps(tProps)
		if type(tp.category) == "string" and tp.category ~= "" and tp.category ~= CurrentCategory then
			self:AddCategory(tp.category)
		end
		TabOrder += 1
		local title = tostring(tp.title or ("Tab " .. TabOrder))
		local desc = tostring(tp.description or "")

		-- Sidebar Tab Button
		local Btn = Instance.new("TextButton")
		Btn.Name = "Tab_" .. title
		Btn.Size = UDim2.new(1, 0, 0, 40)
		Btn.BackgroundColor3 = Theme.SidebarBg
		Btn.BackgroundTransparency = 1
		Btn.BorderSizePixel = 0
		Btn.AutoButtonColor = false
		Btn.Text = ""
		Btn.LayoutOrder = TabOrder
		Btn.Parent = TabScroll
		CreateCorner(Btn, 8)
		local BtnStroke = CreateStroke(Btn, Theme.ElementBorder, 1)
		BtnStroke.Transparency = 1

		local IconBg, IconVisual = CreateIosIconBadge(
			Btn,
			tp.icon,
			tp.iconcolor,
			Theme.Accent,
			28,
			UDim2.new(0, 8, 0.5, -14),
			7,
			17
		)
		IconBg.BackgroundTransparency = 0.2
		if IconVisual:IsA("ImageLabel") then
			IconVisual.ImageTransparency = 0.12
		else
			IconVisual.TextTransparency = 0.12
		end

		local TextLbl = Instance.new("TextLabel")
		TextLbl.Size = UDim2.new(1, -50, 1, 0)
		TextLbl.Position = UDim2.fromOffset(44, 0)
		TextLbl.BackgroundTransparency = 1
		TextLbl.Text = title
		TextLbl.TextColor3 = Theme.SubText
		TextLbl.TextSize = 14
		TextLbl.FontFace = Fonts.Medium
		TextLbl.TextXAlignment = Enum.TextXAlignment.Left
		TextLbl.TextTruncate = Enum.TextTruncate.AtEnd
		TextLbl.Parent = Btn

		-- Tab Page with Single Content Column
		local Page = Instance.new("Frame")
		Page.Name = "Page_" .. title
		Page.Size = UDim2.fromScale(1, 1)
		Page.BackgroundTransparency = 1
		Page.Visible = false
		Page.Parent = PageContainer

		local ContentCol = Instance.new("ScrollingFrame")
		ContentCol.Name = "ContentCol"
		ContentCol.Position = UDim2.fromOffset(0, 0)
		ContentCol.Size = UDim2.fromScale(1, 1)
		ContentCol.BackgroundTransparency = 1
		ContentCol.BorderSizePixel = 0
		ContentCol.CanvasSize = UDim2.fromOffset(0, 0)
		ContentCol.AutomaticCanvasSize = Enum.AutomaticSize.Y
		ContentCol.ScrollBarThickness = 2
		ContentCol.ScrollBarImageColor3 = Color3.fromRGB(90, 94, 112)
		ContentCol.ScrollBarImageTransparency = 0.4
		ContentCol.ClipsDescendants = true
		ContentCol.Parent = Page

		Track(ContentCol:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
			CloseActiveDropdown()
		end))

		local colPad = Instance.new("UIPadding")
		colPad.PaddingTop = UDim.new(0, 16)
		colPad.PaddingBottom = UDim.new(0, 16)
		colPad.PaddingLeft = UDim.new(0, 16)
		colPad.PaddingRight = UDim.new(0, 16)
		colPad.Parent = ContentCol

		local colList = Instance.new("UIListLayout")
		colList.SortOrder = Enum.SortOrder.LayoutOrder
		colList.Padding = UDim.new(0, 18)
		colList.Parent = ContentCol

		local Tab = {
			Title = title,
			Description = desc,
			Icon = tp.icon,
			Button = Btn,
			ButtonStroke = BtnStroke,
			IconBg = IconBg,
			IconVisual = IconVisual,
			TitleLabel = TextLbl,
			Page = Page,
			ContentCol = ContentCol,
			SectionCount = 0,
			Sections = {},
			DefaultSection = nil,
		}

		Track(Btn.MouseEnter:Connect(function()
			if Window.ActiveTab ~= Tab then
				TweenObj(Btn, 0.12, { BackgroundColor3 = Theme.ElementBg, BackgroundTransparency = 0.45 })
			end
		end))
		Track(Btn.MouseLeave:Connect(function()
			if Window.ActiveTab ~= Tab then
				TweenObj(Btn, 0.12, { BackgroundTransparency = 1 })
			end
		end))
		Track(Btn.MouseButton1Click:Connect(function()
			Window:SelectTab(Tab)
		end))

		-- ================= SECTION BUILDER =================
		function Tab:AddSection(sProps)
			if type(sProps) == "string" then
				sProps = { Title = sProps }
			end
			local sp = NormalizeProps(sProps)
			local secTitle = tostring(sp.title or "Section")
			local secDesc = type(sp.description) == "string" and sp.description or ""

			self.SectionCount += 1
			local order = self.SectionCount

			local SectionGroup = Instance.new("Frame")
			SectionGroup.Name = "SectionGroup_" .. secTitle
			SectionGroup.Size = UDim2.new(1, 0, 0, 0)
			SectionGroup.AutomaticSize = Enum.AutomaticSize.Y
			SectionGroup.BackgroundTransparency = 1
			SectionGroup.LayoutOrder = order
			SectionGroup.Parent = self.ContentCol

			local GroupLayout = Instance.new("UIListLayout")
			GroupLayout.SortOrder = Enum.SortOrder.LayoutOrder
			GroupLayout.Padding = UDim.new(0, 7)
			GroupLayout.Parent = SectionGroup

			local Header = Instance.new("Frame")
			Header.Name = "Header"
			Header.Size = UDim2.new(1, 0, 0, 22)
			Header.BackgroundTransparency = 1
			Header.LayoutOrder = 1
			Header.Parent = SectionGroup

			local HeaderLbl = Instance.new("TextLabel")
			HeaderLbl.Size = (secDesc ~= "") and UDim2.new(0.6, -8, 1, 0) or UDim2.new(1, -8, 1, 0)
			HeaderLbl.Position = UDim2.fromOffset(4, 0)
			HeaderLbl.BackgroundTransparency = 1
			HeaderLbl.Text = secTitle
			HeaderLbl.TextColor3 = Color3.fromRGB(240, 242, 248)
			HeaderLbl.TextSize = 14
			HeaderLbl.FontFace = Fonts.SemiBold
			HeaderLbl.TextXAlignment = Enum.TextXAlignment.Left
			HeaderLbl.TextTruncate = Enum.TextTruncate.AtEnd
			HeaderLbl.Parent = Header

			if secDesc ~= "" then
				local HeaderDesc = Instance.new("TextLabel")
				HeaderDesc.Size = UDim2.new(0.4, -8, 1, 0)
				HeaderDesc.AnchorPoint = Vector2.new(1, 0)
				HeaderDesc.Position = UDim2.new(1, -2, 0, 0)
				HeaderDesc.BackgroundTransparency = 1
				HeaderDesc.Text = secDesc
				HeaderDesc.TextColor3 = Theme.SubText
				HeaderDesc.TextSize = 12
				HeaderDesc.FontFace = Fonts.Regular
				HeaderDesc.TextXAlignment = Enum.TextXAlignment.Right
				HeaderDesc.TextTruncate = Enum.TextTruncate.AtEnd
				HeaderDesc.Parent = Header
			end

			local Card = Instance.new("Frame")
			Card.Name = "ControlsBox"
			Card.Size = UDim2.new(1, 0, 0, 0)
			Card.AutomaticSize = Enum.AutomaticSize.Y
			Card.BackgroundColor3 = Color3.fromRGB(22, 23, 29)
			Card.BorderSizePixel = 0
			Card.ClipsDescendants = true
			Card.LayoutOrder = 2
			Card.Parent = SectionGroup
			CreateCorner(Card, 14)
			local cardStroke = CreateStroke(Card, Color3.fromRGB(48, 50, 62), 1)
			cardStroke.Transparency = 0.5

			local Container = Instance.new("Frame")
			Container.Name = "Items"
			Container.Size = UDim2.new(1, 0, 0, 0)
			Container.AutomaticSize = Enum.AutomaticSize.Y
			Container.BackgroundTransparency = 1
			Container.Parent = Card

			local Pad = Instance.new("UIPadding")
			Pad.PaddingTop = UDim.new(0, 0)
			Pad.PaddingBottom = UDim.new(0, 0)
			Pad.PaddingLeft = UDim.new(0, 0)
			Pad.PaddingRight = UDim.new(0, 0)
			Pad.Parent = Container

			local List = Instance.new("UIListLayout")
			List.SortOrder = Enum.SortOrder.LayoutOrder
			List.Padding = UDim.new(0, 0)
			List.Parent = Container

			local Section = {
				Group = SectionGroup,
				Card = Card,
				Container = Container,
				ItemOrder = 0,
				RowCount = 0,
				Rows = {},
			}
			table.insert(self.Sections, Section)

			local function NextOrder()
				Section.ItemOrder += 1
				return Section.ItemOrder
			end

			local function AddRowSeparator()
				local sep = nil
				if Section.RowCount > 0 then
					sep = MakeDivider(Container, Color3.fromRGB(255, 255, 255), NextOrder(), 0, 0.93)
				end
				Section.RowCount += 1
				return sep
			end

			local function RegisterSearchRow(frame, divider, titleText, descText)
				local combined = string.lower(tostring(titleText or "") .. " " .. tostring(descText or ""))
				table.insert(Section.Rows, {
					Frame = frame,
					Divider = divider,
					SearchText = combined,
				})
			end

			local function MakeRowFrame(name, hasDesc, fixedHeight, searchTitle, searchDesc)
				local sep = AddRowSeparator()
				local box = Instance.new("Frame")
				box.Name = name
				if fixedHeight then
					box.Size = UDim2.new(1, 0, 0, fixedHeight)
				else
					box.Size = UDim2.new(1, 0, 0, 0)
					box.AutomaticSize = Enum.AutomaticSize.Y
				end
				box.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
				box.BackgroundTransparency = 1
				box.BorderSizePixel = 0
				box.LayoutOrder = NextOrder()
				box.Parent = Container

				if hasDesc then
					local pad = Instance.new("UIPadding")
					pad.PaddingTop = UDim.new(0, 12)
					pad.PaddingBottom = UDim.new(0, 12)
					pad.PaddingLeft = UDim.new(0, 16)
					pad.PaddingRight = UDim.new(0, 16)
					pad.Parent = box
				end
				if searchTitle ~= nil then
					RegisterSearchRow(box, sep, searchTitle, searchDesc)
				end
				return box
			end

			local function MakeRowContent(parent, minHeight)
				local wrap = Instance.new("Frame")
				wrap.Size = UDim2.new(1, 0, 0, 0)
				wrap.AutomaticSize = Enum.AutomaticSize.Y
				wrap.BackgroundTransparency = 1
				wrap.Parent = parent

				local constraint = Instance.new("UISizeConstraint")
				constraint.MinSize = Vector2.new(0, minHeight or 34)
				constraint.Parent = wrap
				return wrap
			end

			local function MakeTitleDesc(parent, titleText, descText, rightReserve, leftOffset)
				local left = leftOffset or 0
				local hasDesc = type(descText) == "string" and descText ~= ""
				local holder = Instance.new("Frame")
				holder.Position = UDim2.fromOffset(left, hasDesc and 0 or 8)
				holder.Size = UDim2.new(1, -(left + (rightReserve or 0)), 0, 0)
				holder.AutomaticSize = Enum.AutomaticSize.Y
				holder.BackgroundTransparency = 1
				holder.Parent = parent

				local hl = Instance.new("UIListLayout")
				hl.SortOrder = Enum.SortOrder.LayoutOrder
				hl.Padding = UDim.new(0, 2)
				hl.Parent = holder

				local tLbl = Instance.new("TextLabel")
				tLbl.Size = UDim2.new(1, 0, 0, 18)
				tLbl.BackgroundTransparency = 1
				tLbl.Text = tostring(titleText or "")
				tLbl.TextColor3 = Color3.fromRGB(236, 238, 245)
				tLbl.TextSize = 14
				tLbl.FontFace = Fonts.Medium
				tLbl.TextXAlignment = Enum.TextXAlignment.Left
				tLbl.TextTruncate = Enum.TextTruncate.AtEnd
				tLbl.LayoutOrder = 1
				tLbl.Parent = holder

				local dLbl
				if type(descText) == "string" and descText ~= "" then
					dLbl = Instance.new("TextLabel")
					dLbl.Size = UDim2.new(1, 0, 0, 0)
					dLbl.AutomaticSize = Enum.AutomaticSize.Y
					dLbl.BackgroundTransparency = 1
					dLbl.Text = descText
					dLbl.TextColor3 = Theme.SubText
					dLbl.TextSize = 12
					dLbl.FontFace = Fonts.Regular
					dLbl.TextWrapped = true
					dLbl.TextXAlignment = Enum.TextXAlignment.Left
					dLbl.LayoutOrder = 2
					dLbl.Parent = holder
				end

				return tLbl, dLbl
			end

			-- ---- 1. TOGGLE ----
			function Section:AddToggle(id, eProps)
				if type(id) == "table" then
					eProps = id
					id = nil
				end
				local ep = NormalizeProps(eProps)
				if id == nil then
					id = ep.id or ep.title or ("Toggle_" .. tostring(Section.ItemOrder + 1))
				end

				local rowTitle = ep.title or id
				local box = MakeRowFrame("Toggle_" .. tostring(id), true, nil, rowTitle, ep.description)
				local topRow = MakeRowContent(box, 34)

				local tLbl = MakeTitleDesc(topRow, rowTitle, ep.description, 56, 0)

				local Switch = Instance.new("Frame")
				Switch.Size = UDim2.fromOffset(44, 22)
				Switch.AnchorPoint = Vector2.new(1, 0.5)
				Switch.Position = UDim2.new(1, 0, 0.5, 0)
				Switch.BackgroundColor3 = Color3.fromRGB(54, 56, 68)
				Switch.BorderSizePixel = 0
				Switch.Parent = topRow
				CreateCorner(Switch, 11)

				local Knob = Instance.new("Frame")
				Knob.Size = UDim2.fromOffset(18, 18)
				Knob.Position = UDim2.fromOffset(2, 2)
				Knob.BackgroundColor3 = Color3.fromRGB(240, 242, 248)
				Knob.BorderSizePixel = 0
				Knob.Parent = Switch
				CreateCorner(Knob, 9)

				local Hit = Instance.new("TextButton")
				Hit.Size = UDim2.fromScale(1, 1)
				Hit.BackgroundTransparency = 1
				Hit.Text = ""
				Hit.Parent = topRow

				local listeners = {}
				local api = {
					Value = ep.default == true,
				}
				if type(ep.callback) == "function" then
					table.insert(listeners, ep.callback)
				end

				local function RenderToggle(val, instant)
					local swColor = val and Theme.Accent or Color3.fromRGB(54, 56, 68)
					local kbColor = val and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(224, 226, 236)
					local kbPos = val and UDim2.fromOffset(24, 2) or UDim2.fromOffset(2, 2)
					if instant then
						Switch.BackgroundColor3 = swColor
						Knob.BackgroundColor3 = kbColor
						Knob.Position = kbPos
					else
						TweenObj(Switch, 0.16, { BackgroundColor3 = swColor })
						TweenObj(Knob, 0.16, { BackgroundColor3 = kbColor, Position = kbPos })
					end
				end

				function api:GetValue()
					return self.Value
				end

				function api:SetValue(v, silent)
					local nextVal = (v == true)
					if self.Value == nextVal then
						return
					end
					self.Value = nextVal
					RenderToggle(nextVal, false)
					if not silent then
						for _, fn in ipairs(listeners) do
							SafeCall(fn, nextVal)
						end
					end
				end

				function api:OnChanged(fn)
					if type(fn) == "function" then
						table.insert(listeners, fn)
					end
					return self
				end

				function api:SetTitle(t)
					tLbl.Text = tostring(t)
				end

				RenderToggle(api.Value, true)

				Track(Hit.MouseEnter:Connect(function()
					TweenObj(box, 0.12, { BackgroundColor3 = Color3.fromRGB(255, 255, 255), BackgroundTransparency = 0.96 })
				end))
				Track(Hit.MouseLeave:Connect(function()
					TweenObj(box, 0.12, { BackgroundTransparency = 1 })
				end))
				Track(Hit.MouseButton1Click:Connect(function()
					api:SetValue(not api.Value, false)
				end))

				Window.Options[tostring(id)] = api
				return api
			end

			-- ---- 2. BUTTON ----
			function Section:AddButton(eProps)
				local ep = NormalizeProps(eProps)
				local btnTitle = ep.title or "Button"
				local box = MakeRowFrame("Button_" .. tostring(btnTitle), true, nil, btnTitle, ep.description)
				local topRow = MakeRowContent(box, 34)

				local isAccent = ep.accent == true
				if isAccent then
					box.BackgroundColor3 = Theme.Accent
					box.BackgroundTransparency = 0.91
				end

				local tLbl = MakeTitleDesc(topRow, btnTitle, ep.description, 24, 0)
				if isAccent then
					tLbl.TextColor3 = Theme.Accent
				end

				local Arrow = Instance.new("ImageLabel")
				Arrow.Size = UDim2.fromOffset(15, 15)
				Arrow.AnchorPoint = Vector2.new(1, 0.5)
				Arrow.Position = UDim2.new(1, 0, 0.5, 0)
				Arrow.BackgroundTransparency = 1
				ApplyIconToImage(Arrow, "chevron-right")
				Arrow.ImageColor3 = isAccent and Theme.Accent or Theme.SubText
				Arrow.ScaleType = Enum.ScaleType.Fit
				Arrow.Parent = topRow

				local Hit = Instance.new("TextButton")
				Hit.Size = UDim2.fromScale(1, 1)
				Hit.BackgroundTransparency = 1
				Hit.Text = ""
				Hit.Parent = topRow

				local baseBg = isAccent and Theme.Accent or Color3.fromRGB(255, 255, 255)
				local baseAlpha = isAccent and 0.91 or 1
				local hoverBg = baseBg
				local hoverAlpha = isAccent and 0.85 or 0.96
				local flashAlpha = isAccent and 0.78 or 0.92

				local api = {}
				function api:Fire()
					SafeCall(ep.callback)
				end
				function api:SetTitle(t)
					tLbl.Text = tostring(t)
				end

				Track(Hit.MouseEnter:Connect(function()
					TweenObj(box, 0.12, { BackgroundColor3 = hoverBg, BackgroundTransparency = hoverAlpha })
				end))
				Track(Hit.MouseLeave:Connect(function()
					TweenObj(box, 0.12, { BackgroundColor3 = baseBg, BackgroundTransparency = baseAlpha })
				end))
				Track(Hit.MouseButton1Click:Connect(function()
					TweenObj(box, 0.06, { BackgroundTransparency = flashAlpha })
					task.delay(0.08, function()
						if box and box.Parent then
							TweenObj(box, 0.12, { BackgroundColor3 = hoverBg, BackgroundTransparency = hoverAlpha })
						end
					end)
					api:Fire()
				end))

				return api
			end

			-- ---- 3. SLIDER ----
			function Section:AddSlider(id, eProps)
				if type(id) == "table" then
					eProps = id
					id = nil
				end
				local ep = NormalizeProps(eProps)
				if id == nil then
					id = ep.id or ep.title or ("Slider_" .. tostring(Section.ItemOrder + 1))
				end

				local minVal = tonumber(ep.min) or 0
				local maxVal = tonumber(ep.max) or 100
				if maxVal <= minVal then
					maxVal = minVal + 1
				end
				local rounding = tonumber(ep.rounding) or 0
				local suffix = tostring(ep.suffix or "")
				local defVal = math.clamp(tonumber(ep.default) or minVal, minVal, maxVal)

				local rowTitle = ep.title or id
				local box = MakeRowFrame("Slider_" .. tostring(id), true, nil, rowTitle, ep.description)
				local inner = Instance.new("Frame")
				inner.Size = UDim2.new(1, 0, 0, 0)
				inner.AutomaticSize = Enum.AutomaticSize.Y
				inner.BackgroundTransparency = 1
				inner.Parent = box

				local il = Instance.new("UIListLayout")
				il.SortOrder = Enum.SortOrder.LayoutOrder
				il.Padding = UDim.new(0, 8)
				il.Parent = inner

				local topRow = MakeRowContent(inner, 34)
				topRow.LayoutOrder = 1

				local tLbl = MakeTitleDesc(topRow, rowTitle, ep.description, 64, 0)

				local ValLbl = Instance.new("TextLabel")
				ValLbl.AutomaticSize = Enum.AutomaticSize.X
				ValLbl.Size = UDim2.new(0, 0, 0, 20)
				ValLbl.AnchorPoint = Vector2.new(1, 0.5)
				ValLbl.Position = UDim2.new(1, 0, 0.5, 0)
				ValLbl.BackgroundTransparency = 1
				ValLbl.Text = ""
				ValLbl.TextColor3 = Theme.SubText
				ValLbl.TextSize = 13
				ValLbl.FontFace = Fonts.Mono
				ValLbl.TextXAlignment = Enum.TextXAlignment.Right
				ValLbl.Parent = topRow

				local TrackHit = Instance.new("TextButton")
				TrackHit.Size = UDim2.new(1, 0, 0, 20)
				TrackHit.BackgroundTransparency = 1
				TrackHit.Text = ""
				TrackHit.LayoutOrder = 2
				TrackHit.Parent = inner

				local Bar = Instance.new("Frame")
				Bar.Size = UDim2.new(1, -14, 0, 4)
				Bar.Position = UDim2.new(0, 7, 0.5, -2)
				Bar.BackgroundColor3 = Color3.fromRGB(52, 54, 66)
				Bar.BorderSizePixel = 0
				Bar.Parent = TrackHit
				CreateCorner(Bar, 999)

				local Fill = Instance.new("Frame")
				Fill.Size = UDim2.fromScale(0, 1)
				Fill.BackgroundColor3 = Theme.Accent
				Fill.BorderSizePixel = 0
				Fill.Parent = Bar
				CreateCorner(Fill, 999)

				local Knob = Instance.new("Frame")
				Knob.Name = "Knob"
				Knob.Size = UDim2.fromOffset(14, 14)
				Knob.AnchorPoint = Vector2.new(0.5, 0.5)
				Knob.Position = UDim2.fromScale(0, 0.5)
				Knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
				Knob.BorderSizePixel = 0
				Knob.ZIndex = 2
				Knob.Parent = Bar
				CreateCorner(Knob, 999)
				local knobStroke = CreateStroke(Knob, Color3.fromRGB(0, 0, 0), 1)
				knobStroke.Transparency = 0.78

				local listeners = {}
				if type(ep.callback) == "function" then
					table.insert(listeners, ep.callback)
				end

				local function RoundVal(n)
					local factor = 10 ^ rounding
					return math.floor(n * factor + 0.5) / factor
				end

				local api = {
					Value = RoundVal(defVal),
				}

				local function RenderSlider(v)
					local ratio = math.clamp((v - minVal) / (maxVal - minVal), 0, 1)
					Fill.Size = UDim2.fromScale(ratio, 1)
					Knob.Position = UDim2.fromScale(ratio, 0.5)
					if rounding == 0 then
						ValLbl.Text = tostring(math.floor(v)) .. suffix
					else
						ValLbl.Text = string.format("%." .. rounding .. "f%s", v, suffix)
					end
				end

				function api:GetValue()
					return self.Value
				end

				function api:SetValue(n, silent)
					local clamped = math.clamp(tonumber(n) or minVal, minVal, maxVal)
					local rounded = RoundVal(clamped)
					self.Value = rounded
					RenderSlider(rounded)
					if not silent then
						for _, fn in ipairs(listeners) do
							SafeCall(fn, rounded)
						end
					end
				end

				function api:OnChanged(fn)
					if type(fn) == "function" then
						table.insert(listeners, fn)
					end
					return self
				end

				function api:SetTitle(t)
					tLbl.Text = tostring(t)
				end

				RenderSlider(api.Value)

				local sliding = false
				local hovering = false
				local function ApplyInputX(posX)
					local absPos = Bar.AbsolutePosition.X
					local absSize = math.max(Bar.AbsoluteSize.X, 1)
					local alpha = math.clamp((posX - absPos) / absSize, 0, 1)
					local raw = minVal + (maxVal - minVal) * alpha
					local nextV = RoundVal(raw)
					if nextV ~= api.Value then
						api:SetValue(nextV, false)
					end
				end

				Track(TrackHit.MouseEnter:Connect(function()
					hovering = true
					if not sliding then
						TweenObj(Knob, 0.12, { Size = UDim2.fromOffset(16, 16) })
					end
				end))
				Track(TrackHit.MouseLeave:Connect(function()
					hovering = false
					if not sliding then
						TweenObj(Knob, 0.12, { Size = UDim2.fromOffset(14, 14) })
					end
				end))
				Track(TrackHit.InputBegan:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
						sliding = true
						TweenObj(Knob, 0.1, { Size = UDim2.fromOffset(17, 17) })
						TweenObj(ValLbl, 0.1, { TextColor3 = Theme.Accent })
						ApplyInputX(input.Position.X)
					end
				end))
				Track(UserInputService.InputChanged:Connect(function(input)
					if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
						ApplyInputX(input.Position.X)
					end
				end))
				Track(UserInputService.InputEnded:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
						if sliding then
							sliding = false
							TweenObj(Knob, 0.12, { Size = hovering and UDim2.fromOffset(16, 16) or UDim2.fromOffset(14, 14) })
							TweenObj(ValLbl, 0.12, { TextColor3 = Theme.SubText })
						end
					end
				end))

				Window.Options[tostring(id)] = api
				return api
			end

			-- ---- 4. DROPDOWN (Floating Overlay Popover, Single & Multi) ----
			function Section:AddDropdown(id, eProps)
				if type(id) == "table" then
					eProps = id
					id = nil
				end
				local ep = NormalizeProps(eProps)
				if id == nil then
					id = ep.id or ep.title or ("Dropdown_" .. tostring(Section.ItemOrder + 1))
				end

				local isMulti = ep.multi == true
				local allowNull = ep.allownull == true
				local values = type(ep.values) == "table" and ep.values or {}
				local dropWidth = tonumber(ep.width) or 168

				local rowTitle = ep.title or id
				local box = MakeRowFrame("Dropdown_" .. tostring(id), true, nil, rowTitle, ep.description)
				local topRow = MakeRowContent(box, 34)

				local tLbl = MakeTitleDesc(topRow, rowTitle, ep.description, dropWidth + 12, 0)

				local HeaderBtn = Instance.new("TextButton")
				HeaderBtn.Size = UDim2.fromOffset(dropWidth, 32)
				HeaderBtn.AnchorPoint = Vector2.new(1, 0.5)
				HeaderBtn.Position = UDim2.new(1, 0, 0.5, 0)
				HeaderBtn.BackgroundColor3 = Color3.fromRGB(32, 33, 42)
				HeaderBtn.BorderSizePixel = 0
				HeaderBtn.AutoButtonColor = false
				HeaderBtn.Text = ""
				HeaderBtn.Parent = topRow
				CreateCorner(HeaderBtn, 9)
				local hdrStroke = CreateStroke(HeaderBtn, Color3.fromRGB(66, 69, 86), 1)
				hdrStroke.Transparency = 0.48

				local SelLbl = Instance.new("TextLabel")
				SelLbl.Size = UDim2.new(1, -30, 1, 0)
				SelLbl.Position = UDim2.fromOffset(11, 0)
				SelLbl.BackgroundTransparency = 1
				SelLbl.Text = "Select..."
				SelLbl.TextColor3 = Theme.Text
				SelLbl.TextSize = 13
				SelLbl.FontFace = Fonts.Regular
				SelLbl.TextXAlignment = Enum.TextXAlignment.Left
				SelLbl.TextTruncate = Enum.TextTruncate.AtEnd
				SelLbl.Parent = HeaderBtn

				local Chevron = Instance.new("ImageLabel")
				Chevron.Size = UDim2.fromOffset(14, 14)
				Chevron.AnchorPoint = Vector2.new(1, 0.5)
				Chevron.Position = UDim2.new(1, -9, 0.5, 0)
				Chevron.BackgroundTransparency = 1
				ApplyIconToImage(Chevron, "chevron-down")
				Chevron.ImageColor3 = Theme.SubText
				Chevron.ScaleType = Enum.ScaleType.Fit
				Chevron.Parent = HeaderBtn

				local ListHolder = Instance.new("Frame")
				ListHolder.Name = "DropdownPopup_" .. tostring(id)
				ListHolder.Size = UDim2.fromOffset(dropWidth, 0)
				ListHolder.BackgroundColor3 = Color3.fromRGB(28, 29, 38)
				ListHolder.BorderSizePixel = 0
				ListHolder.ClipsDescendants = true
				ListHolder.Visible = false
				ListHolder.ZIndex = 2
				ListHolder.Parent = OverlayLayer
				CreateCorner(ListHolder, 11)
				local listStroke = CreateStroke(ListHolder, Color3.fromRGB(78, 82, 102), 1)
				listStroke.Transparency = 0.35

				local OptScroll = Instance.new("ScrollingFrame")
				OptScroll.Size = UDim2.fromScale(1, 1)
				OptScroll.BackgroundTransparency = 1
				OptScroll.BorderSizePixel = 0
				OptScroll.CanvasSize = UDim2.fromOffset(0, 0)
				OptScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
				OptScroll.ScrollBarThickness = 2
				OptScroll.ScrollBarImageColor3 = Theme.Border
				OptScroll.Parent = ListHolder

				local optPad = Instance.new("UIPadding")
				optPad.PaddingTop = UDim.new(0, 4)
				optPad.PaddingBottom = UDim.new(0, 4)
				optPad.PaddingLeft = UDim.new(0, 4)
				optPad.PaddingRight = UDim.new(0, 4)
				optPad.Parent = OptScroll

				local optLayout = Instance.new("UIListLayout")
				optLayout.SortOrder = Enum.SortOrder.LayoutOrder
				optLayout.Padding = UDim.new(0, 2)
				optLayout.Parent = OptScroll

				local listeners = {}
				if type(ep.callback) == "function" then
					table.insert(listeners, ep.callback)
				end

				local api = {
					Value = isMulti and {} or ep.default,
					Multi = isMulti,
					Values = values,
				}
				if isMulti and type(ep.default) == "table" then
					for k, v in pairs(ep.default) do
						if type(k) == "number" then
							api.Value[tostring(v)] = true
						elseif v == true then
							api.Value[tostring(k)] = true
						end
					end
				end

				local optRefs = {}
				local expanded = false

				local function ClosePopup()
					if not expanded then
						return
					end
					expanded = false
					ListHolder.Visible = false
					ListHolder.Size = UDim2.fromOffset(dropWidth, 0)
					TweenObj(Chevron, 0.16, { Rotation = 0 })
					TweenObj(hdrStroke, 0.14, { Color = Color3.fromRGB(66, 69, 86), Transparency = 0.48 })
					if ActiveDropdownClose == ClosePopup then
						ActiveDropdownClose = nil
						OverlayBackdrop.Visible = false
					end
				end

				local function OpenPopup()
					CloseActiveDropdown()
					expanded = true
					ActiveDropdownClose = ClosePopup
					task.defer(function()
						if expanded and ActiveDropdownClose == ClosePopup then
							OverlayBackdrop.Visible = true
						end
					end)

					local h = math.max(math.min(#api.Values * 30 + 8, 158), 36)
					local ovPos = OverlayLayer.AbsolutePosition
					local ovSize = OverlayLayer.AbsoluteSize
					local absPos = HeaderBtn.AbsolutePosition
					local absSize = HeaderBtn.AbsoluteSize
					local relBtnX = absPos.X - ovPos.X
					local relBtnY = absPos.Y - ovPos.Y

					local x = math.clamp(relBtnX + absSize.X - dropWidth, 8, math.max(ovSize.X - dropWidth - 8, 8))
					local openDown = (relBtnY + absSize.Y + 3 + h <= ovSize.Y - 10)
					local y = openDown and (relBtnY + absSize.Y + 3) or math.max(relBtnY - 3 - h, 8)

					ListHolder.Position = UDim2.fromOffset(x, openDown and (y - 4) or (y + 4))
					ListHolder.Size = UDim2.fromOffset(dropWidth, math.max(h - 8, 24))
					ListHolder.Visible = true
					TweenObj(ListHolder, 0.16, {
						Position = UDim2.fromOffset(x, y),
						Size = UDim2.fromOffset(dropWidth, h),
					})
					TweenObj(Chevron, 0.16, { Rotation = 180 })
					TweenObj(hdrStroke, 0.14, { Color = Theme.Accent, Transparency = 0 })
				end

				local function FormatSelection()
					if isMulti then
						local picked = {}
						for _, v in ipairs(api.Values) do
							local s = tostring(v)
							if api.Value[s] then
								table.insert(picked, s)
							end
						end
						if #picked == 0 then
							SelLbl.Text = "None"
							SelLbl.TextColor3 = Theme.SubText
						else
							SelLbl.Text = table.concat(picked, ", ")
							SelLbl.TextColor3 = Theme.Text
						end
					else
						if api.Value == nil or api.Value == "" then
							SelLbl.Text = "None"
							SelLbl.TextColor3 = Theme.SubText
						else
							SelLbl.Text = tostring(api.Value)
							SelLbl.TextColor3 = Theme.Text
						end
					end
				end

				local function RefreshOptionVisuals()
					for valStr, ref in pairs(optRefs) do
						local selected = isMulti and (api.Value[valStr] == true) or (tostring(api.Value) == valStr)
						ref.Selected = selected
						ref.Btn.BackgroundColor3 = selected and Theme.Accent or Color3.fromRGB(255, 255, 255)
						ref.Btn.BackgroundTransparency = selected and 0.86 or 1
						ref.Lbl.TextColor3 = selected and Theme.Accent or Theme.Text
						ref.Chk.Visible = selected
					end
					FormatSelection()
				end

				local function RebuildOptions()
					for _, child in ipairs(OptScroll:GetChildren()) do
						if child:IsA("TextButton") then
							child:Destroy()
						end
					end
					table.clear(optRefs)

					for i, v in ipairs(api.Values) do
						local valStr = tostring(v)
						local oBtn = Instance.new("TextButton")
						oBtn.Size = UDim2.new(1, 0, 0, 28)
						oBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
						oBtn.BackgroundTransparency = 1
						oBtn.BorderSizePixel = 0
						oBtn.AutoButtonColor = false
						oBtn.Text = ""
						oBtn.LayoutOrder = i
						oBtn.Parent = OptScroll
						CreateCorner(oBtn, 7)

						local oLbl = Instance.new("TextLabel")
						oLbl.Size = UDim2.new(1, -30, 1, 0)
						oLbl.Position = UDim2.fromOffset(10, 0)
						oLbl.BackgroundTransparency = 1
						oLbl.Text = valStr
						oLbl.TextColor3 = Theme.Text
						oLbl.TextSize = 13
						oLbl.FontFace = Fonts.Regular
						oLbl.TextXAlignment = Enum.TextXAlignment.Left
						oLbl.TextTruncate = Enum.TextTruncate.AtEnd
						oLbl.Parent = oBtn

						local chk = Instance.new("ImageLabel")
						chk.Size = UDim2.fromOffset(13, 13)
						chk.AnchorPoint = Vector2.new(1, 0.5)
						chk.Position = UDim2.new(1, -9, 0.5, 0)
						chk.BackgroundTransparency = 1
						ApplyIconToImage(chk, "check")
						chk.ImageColor3 = Theme.Accent
						chk.ScaleType = Enum.ScaleType.Fit
						chk.Visible = false
						chk.Parent = oBtn

						local ref = { Btn = oBtn, Lbl = oLbl, Chk = chk, Selected = false }
						optRefs[valStr] = ref

						oBtn.MouseEnter:Connect(function()
							if not ref.Selected then
								TweenObj(oBtn, 0.1, { BackgroundTransparency = 0.95 })
							end
						end)
						oBtn.MouseLeave:Connect(function()
							if not ref.Selected then
								TweenObj(oBtn, 0.1, { BackgroundTransparency = 1 })
							end
						end)

						oBtn.MouseButton1Click:Connect(function()
							if isMulti then
								local nextTbl = {}
								for k, b in pairs(api.Value) do
									nextTbl[k] = b
								end
								nextTbl[valStr] = not nextTbl[valStr]
								if not nextTbl[valStr] then
									nextTbl[valStr] = nil
								end
								api:SetValue(nextTbl, false)
							else
								if allowNull and api.Value == v then
									api:SetValue(nil, false)
								else
									api:SetValue(v, false)
								end
								ClosePopup()
							end
						end)
					end

					if expanded then
						local h = math.max(math.min(#api.Values * 30 + 8, 158), 36)
						ListHolder.Size = UDim2.fromOffset(dropWidth, h)
					end
					RefreshOptionVisuals()
				end

				function api:GetValue()
					return self.Value
				end

				function api:SetValue(v, silent)
					if isMulti then
						local tbl = {}
						if type(v) == "table" then
							for k, val in pairs(v) do
								if type(k) == "number" then
									tbl[tostring(val)] = true
								elseif val == true then
									tbl[tostring(k)] = true
								end
							end
						end
						self.Value = tbl
					else
						self.Value = v
					end
					RefreshOptionVisuals()
					if not silent then
						for _, fn in ipairs(listeners) do
							SafeCall(fn, self.Value)
						end
					end
				end

				function api:SetValues(newValues)
					self.Values = type(newValues) == "table" and newValues or {}
					RebuildOptions()
				end

				function api:OnChanged(fn)
					if type(fn) == "function" then
						table.insert(listeners, fn)
					end
					return self
				end

				function api:SetTitle(t)
					tLbl.Text = tostring(t)
				end

				RebuildOptions()

				Track(HeaderBtn.MouseButton1Click:Connect(function()
					if expanded then
						ClosePopup()
					else
						OpenPopup()
					end
				end))

				Window.Options[tostring(id)] = api
				return api
			end

			-- ---- 5. INPUT ----
			function Section:AddInput(id, eProps)
				if type(id) == "table" then
					eProps = id
					id = nil
				end
				local ep = NormalizeProps(eProps)
				if id == nil then
					id = ep.id or ep.title or ("Input_" .. tostring(Section.ItemOrder + 1))
				end

				local numeric = ep.numeric == true
				local finishedOnly = ep.finished == true
				local isFullWidth = ep.fullwidth == true
				local inputWidth = tonumber(ep.width) or 168

				local rowTitle = ep.title or id
				local box = MakeRowFrame("Input_" .. tostring(id), true, nil, rowTitle, ep.description)
				local tLbl
				local InputFrame

				if isFullWidth then
					local inner = Instance.new("Frame")
					inner.Size = UDim2.new(1, 0, 0, 0)
					inner.AutomaticSize = Enum.AutomaticSize.Y
					inner.BackgroundTransparency = 1
					inner.Parent = box

					local il = Instance.new("UIListLayout")
					il.SortOrder = Enum.SortOrder.LayoutOrder
					il.Padding = UDim.new(0, 6)
					il.Parent = inner

					local topRow = MakeRowContent(inner, 34)
					topRow.LayoutOrder = 1

					tLbl = MakeTitleDesc(topRow, rowTitle, ep.description, 0, 0)

					InputFrame = Instance.new("Frame")
					InputFrame.Size = UDim2.new(1, 0, 0, 32)
					InputFrame.LayoutOrder = 2
					InputFrame.Parent = inner
				else
					local rowWrap = MakeRowContent(box, 34)

					tLbl = MakeTitleDesc(rowWrap, rowTitle, ep.description, inputWidth + 12, 0)

					InputFrame = Instance.new("Frame")
					InputFrame.Size = UDim2.fromOffset(inputWidth, 32)
					InputFrame.AnchorPoint = Vector2.new(1, 0.5)
					InputFrame.Position = UDim2.new(1, 0, 0.5, 0)
					InputFrame.Parent = rowWrap
				end

				InputFrame.BackgroundColor3 = Color3.fromRGB(32, 33, 42)
				InputFrame.BorderSizePixel = 0
				CreateCorner(InputFrame, 9)
				local inStroke = CreateStroke(InputFrame, Color3.fromRGB(66, 69, 86), 1)
				inStroke.Transparency = 0.48

				local TextBox = Instance.new("TextBox")
				TextBox.Size = UDim2.new(1, -20, 1, 0)
				TextBox.Position = UDim2.fromOffset(10, 0)
				TextBox.BackgroundTransparency = 1
				TextBox.ClearTextOnFocus = false
				TextBox.Text = tostring(ep.default or "")
				TextBox.PlaceholderText = tostring(ep.placeholder or "Type here...")
				TextBox.PlaceholderColor3 = Theme.SubText
				TextBox.TextColor3 = Theme.Text
				TextBox.TextSize = 13
				TextBox.FontFace = Fonts.Regular
				TextBox.TextXAlignment = Enum.TextXAlignment.Left
				TextBox.Parent = InputFrame

				local listeners = {}
				if type(ep.callback) == "function" then
					table.insert(listeners, ep.callback)
				end

				local api = {
					Value = TextBox.Text,
				}

				function api:GetValue()
					return self.Value
				end

				function api:SetValue(s, silent)
					local str = tostring(s or "")
					if numeric then
						str = str:gsub("[^%d%.%-]", "")
					end
					self.Value = str
					if TextBox.Text ~= str then
						TextBox.Text = str
					end
					if not silent then
						for _, fn in ipairs(listeners) do
							SafeCall(fn, str)
						end
					end
				end

				function api:OnChanged(fn)
					if type(fn) == "function" then
						table.insert(listeners, fn)
					end
					return self
				end

				function api:SetTitle(t)
					tLbl.Text = tostring(t)
				end

				Track(TextBox.Focused:Connect(function()
					TweenObj(inStroke, 0.14, { Color = Theme.Accent, Transparency = 0 })
				end))

				if not finishedOnly then
					Track(TextBox:GetPropertyChangedSignal("Text"):Connect(function()
						local txt = TextBox.Text
						if numeric then
							local clean = txt:gsub("[^%d%.%-]", "")
							if clean ~= txt then
								TextBox.Text = clean
								return
							end
						end
						if api.Value ~= txt then
							api.Value = txt
							for _, fn in ipairs(listeners) do
								SafeCall(fn, txt)
							end
						end
					end))
				end

				Track(TextBox.FocusLost:Connect(function()
					TweenObj(inStroke, 0.14, { Color = Color3.fromRGB(66, 69, 86), Transparency = 0.48 })
					if finishedOnly then
						api:SetValue(TextBox.Text, false)
					end
				end))

				Window.Options[tostring(id)] = api
				return api
			end

			-- ---- 6. KEYBIND ----
			function Section:AddKeybind(id, eProps)
				if type(id) == "table" then
					eProps = id
					id = nil
				end
				local ep = NormalizeProps(eProps)
				if id == nil then
					id = ep.id or ep.title or ("Keybind_" .. tostring(Section.ItemOrder + 1))
				end

				local defaultKey = ResolveKeyCode(ep.default, nil)
				if defaultKey == false then
					defaultKey = nil
				end

				local rowTitle = ep.title or id
				local box = MakeRowFrame("Keybind_" .. tostring(id), true, nil, rowTitle, ep.description)
				local topRow = MakeRowContent(box, 34)

				local tLbl = MakeTitleDesc(topRow, rowTitle, ep.description, 78, 0)

				local BindBtn = Instance.new("TextButton")
				BindBtn.Size = UDim2.fromOffset(68, 32)
				BindBtn.AnchorPoint = Vector2.new(1, 0.5)
				BindBtn.Position = UDim2.new(1, 0, 0.5, 0)
				BindBtn.BackgroundColor3 = Color3.fromRGB(32, 33, 42)
				BindBtn.BorderSizePixel = 0
				BindBtn.AutoButtonColor = false
				BindBtn.Text = KeyCodeName(defaultKey)
				BindBtn.TextColor3 = Theme.Text
				BindBtn.TextSize = 12
				BindBtn.FontFace = Fonts.Mono
				BindBtn.Parent = topRow
				CreateCorner(BindBtn, 9)
				local bStroke = CreateStroke(BindBtn, Color3.fromRGB(66, 69, 86), 1)
				bStroke.Transparency = 0.48

				local changeListeners = {}
				if type(ep.changedcallback) == "function" then
					table.insert(changeListeners, ep.changedcallback)
				end

				local api = {
					Value = defaultKey,
				}
				local listening = false

				function api:GetValue()
					return self.Value
				end

				function api:SetValue(kc, silent)
					self.Value = kc
					BindBtn.Text = KeyCodeName(kc)
					if not silent then
						for _, fn in ipairs(changeListeners) do
							SafeCall(fn, kc)
						end
					end
				end

				function api:OnChanged(fn)
					if type(fn) == "function" then
						table.insert(changeListeners, fn)
					end
					return self
				end

				function api:SetTitle(t)
					tLbl.Text = tostring(t)
				end

				Track(BindBtn.MouseButton1Click:Connect(function()
					listening = true
					BindBtn.Text = "..."
					BindBtn.TextColor3 = Theme.Accent
					bStroke.Color = Theme.Accent
					bStroke.Transparency = 0
				end))

				Track(UserInputService.InputBegan:Connect(function(input, gameProcessed)
					if listening then
						if input.UserInputType == Enum.UserInputType.Keyboard then
							listening = false
							BindBtn.TextColor3 = Theme.Text
							bStroke.Color = Color3.fromRGB(66, 69, 86)
							bStroke.Transparency = 0.48
							if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Backspace then
								api:SetValue(nil, false)
							else
								api:SetValue(input.KeyCode, false)
							end
						end
						return
					end
					if not gameProcessed and api.Value and input.KeyCode == api.Value then
						SafeCall(ep.callback, api.Value)
					end
				end))

				Window.Options[tostring(id)] = api
				return api
			end

			-- ---- 7. PARAGRAPH ----
			function Section:AddParagraph(eProps)
				local ep = NormalizeProps(eProps)
				local pTitle = ep.title or "Info"
				local pContent = ep.content or ""
				local box = MakeRowFrame("Paragraph", true, nil, pTitle, pContent)
				local boxConstraint = Instance.new("UISizeConstraint")
				boxConstraint.MinSize = Vector2.new(0, 58)
				boxConstraint.Parent = box

				local tLbl, dLbl = MakeTitleDesc(box, pTitle, pContent, 0, 0)

				local api = {}
				function api:SetTitle(t)
					tLbl.Text = tostring(t or "")
				end
				function api:SetContent(c)
					if dLbl then
						dLbl.Text = tostring(c or "")
					end
				end
				return api
			end

			-- ---- 8. STAT ROW (Key / Value or Checkmark) ----
			function Section:AddStatRow(id, eProps)
				if type(id) == "table" then
					eProps = id
					id = nil
				end
				local ep = NormalizeProps(eProps)
				if id == nil then
					id = ep.id or ep.label or ("Stat_" .. tostring(Section.ItemOrder + 1))
				end

				local rowH = (type(ep.rowheight) == "number" and ep.rowheight) or 42
				local iconSize = (type(ep.iconsize) == "number" and ep.iconsize) or 28
				local iconCorner = (type(ep.iconcorner) == "number" and ep.iconcorner) or 7
				local textLeft = iconSize + 10
				local labelScale = (type(ep.labelscale) == "number" and math.clamp(ep.labelscale, 0.15, 0.75)) or 0.55

				local rowLabel = ep.label or id
				local sep = AddRowSeparator()
				local row = Instance.new("Frame")
				row.Name = "Stat_" .. tostring(id)
				row.Size = UDim2.new(1, 0, 0, rowH)
				row.BackgroundTransparency = 1
				row.BorderSizePixel = 0
				row.LayoutOrder = NextOrder()
				row.Parent = Container
				RegisterSearchRow(row, sep, rowLabel, ep.value)

				local pad = Instance.new("UIPadding")
				pad.PaddingLeft = UDim.new(0, 16)
				pad.PaddingRight = UDim.new(0, 16)
				pad.Parent = row

				local iconColor = ep.iconcolor or Color3.fromRGB(255, 55, 95)
				local iconBg = nil

				local Lbl = Instance.new("TextLabel")
				Lbl.Size = UDim2.new(labelScale, 0, 1, 0)
				Lbl.Position = UDim2.fromOffset(0, 0)
				Lbl.BackgroundTransparency = 1
				Lbl.Text = tostring(rowLabel)
				Lbl.TextColor3 = Color3.fromRGB(236, 238, 245)
				Lbl.TextSize = 14
				Lbl.FontFace = Fonts.Medium
				Lbl.TextXAlignment = Enum.TextXAlignment.Left
				Lbl.TextTruncate = Enum.TextTruncate.AtEnd
				Lbl.Parent = row

				local isCheckMode = ep.checked ~= nil
				local ValLbl = Instance.new("TextLabel")
				ValLbl.Size = UDim2.new(1 - labelScale, isCheckMode and -26 or -4, 1, 0)
				ValLbl.AnchorPoint = Vector2.new(1, 0)
				ValLbl.Position = UDim2.new(1, isCheckMode and -26 or 0, 0, 0)
				ValLbl.BackgroundTransparency = 1
				ValLbl.Text = tostring(ep.value or "")
				ValLbl.TextColor3 = ep.valuecolor or Theme.SubText
				ValLbl.TextSize = 13
				ValLbl.FontFace = Fonts.Mono
				ValLbl.TextXAlignment = Enum.TextXAlignment.Right
				ValLbl.TextTruncate = Enum.TextTruncate.AtEnd
				ValLbl.Parent = row

				local CheckBox = Instance.new("Frame")
				CheckBox.Size = UDim2.fromOffset(18, 18)
				CheckBox.AnchorPoint = Vector2.new(1, 0.5)
				CheckBox.Position = UDim2.new(1, 0, 0.5, 0)
				CheckBox.BackgroundColor3 = Color3.fromRGB(34, 36, 46)
				CheckBox.BorderSizePixel = 0
				CheckBox.Visible = isCheckMode
				CheckBox.Parent = row
				CreateCorner(CheckBox, 9)
				local chkStroke = CreateStroke(CheckBox, Color3.fromRGB(68, 70, 86), 1)
				chkStroke.Transparency = 0.35

				local Mark = Instance.new("ImageLabel")
				Mark.Size = UDim2.fromOffset(11, 11)
				Mark.AnchorPoint = Vector2.new(0.5, 0.5)
				Mark.Position = UDim2.fromScale(0.5, 0.5)
				Mark.BackgroundTransparency = 1
				ApplyIconToImage(Mark, "check")
				Mark.ImageColor3 = Color3.fromRGB(255, 255, 255)
				Mark.ScaleType = Enum.ScaleType.Fit
				Mark.Visible = false
				Mark.Parent = CheckBox

				local customIcon = nil
				local api = {}

				local function EnsureStatIconBg()
					if iconBg and iconBg.Parent then
						return iconBg
					end
					iconBg = Instance.new("Frame")
					iconBg.Name = "IconBg"
					iconBg.Size = UDim2.fromOffset(iconSize, iconSize)
					iconBg.Position = UDim2.new(0, 0, 0.5, -math.floor(iconSize / 2))
					iconBg.BackgroundColor3 = iconColor
					iconBg.BackgroundTransparency = 0
					iconBg.BorderSizePixel = 0
					iconBg.ClipsDescendants = true
					iconBg.Parent = row
					CreateCorner(iconBg, iconCorner)
					api.IconBg = iconBg
					return iconBg
				end

				function api:SetValue(v, color)
					ValLbl.Text = tostring(v or "")
					if color then
						ValLbl.TextColor3 = color
					end
				end
				function api:SetChecked(b)
					local on = (b == true)
					CheckBox.Visible = true
					ValLbl.Size = UDim2.new(1 - labelScale, -26, 1, 0)
					ValLbl.Position = UDim2.new(1, -26, 0, 0)
					CheckBox.BackgroundColor3 = on and Theme.Accent or Color3.fromRGB(34, 36, 46)
					chkStroke.Color = on and Theme.Accent or Color3.fromRGB(68, 70, 86)
					chkStroke.Transparency = on and 0 or 0.35
					Mark.Visible = on
				end
				function api:SetLabel(t)
					Lbl.Text = tostring(t or "")
				end
				function api:SetIconColor(color)
					if color then
						iconColor = color
						if iconBg then
							iconBg.BackgroundColor3 = color
						end
					end
				end
				function api:SetCustomIcon(inst)
					if customIcon and customIcon.Parent then
						customIcon:Destroy()
					end
					customIcon = inst
					if inst then
						local bg = EnsureStatIconBg()
						bg.Visible = true
						inst.Parent = bg
						Lbl.Size = UDim2.new(labelScale, -textLeft, 1, 0)
						Lbl.Position = UDim2.fromOffset(textLeft, 0)
					else
						if iconBg then
							iconBg.Visible = false
						end
						Lbl.Size = UDim2.new(labelScale, 0, 1, 0)
						Lbl.Position = UDim2.fromOffset(0, 0)
					end
				end
				function api:ClearCustomIcon()
					api:SetCustomIcon(nil)
				end

				if isCheckMode then
					api:SetChecked(ep.checked)
				end

				return api
			end

			-- ---- 9. DIVIDER ----
			function Section:AddDivider()
				return MakeDivider(Container, Color3.fromRGB(255, 255, 255), NextOrder(), 0, 0.93)
			end

			return Section
		end

		function Tab:AddLeftSection(title, icon)
			return self:AddSection({ Title = title, Icon = icon })
		end

		function Tab:AddRightSection(title, icon)
			return self:AddSection({ Title = title, Icon = icon })
		end

		local function GetDefaultSection()
			if not Tab.DefaultSection then
				Tab.DefaultSection = Tab:AddSection({ Title = "General", Icon = Tab.Icon })
			end
			return Tab.DefaultSection
		end

		function Tab:AddToggle(id, eProps)
			return GetDefaultSection():AddToggle(id, eProps)
		end
		function Tab:AddButton(eProps)
			return GetDefaultSection():AddButton(eProps)
		end
		function Tab:AddSlider(id, eProps)
			return GetDefaultSection():AddSlider(id, eProps)
		end
		function Tab:AddDropdown(id, eProps)
			return GetDefaultSection():AddDropdown(id, eProps)
		end
		function Tab:AddInput(id, eProps)
			return GetDefaultSection():AddInput(id, eProps)
		end
		function Tab:AddKeybind(id, eProps)
			return GetDefaultSection():AddKeybind(id, eProps)
		end
		function Tab:AddParagraph(eProps)
			return GetDefaultSection():AddParagraph(eProps)
		end
		function Tab:AddStatRow(id, eProps)
			return GetDefaultSection():AddStatRow(id, eProps)
		end

		table.insert(self.Tabs, Tab)
		if #self.Tabs == 1 then
			self:SelectTab(Tab)
		end

		return Tab
	end

	return Window
end

return ManualUI
