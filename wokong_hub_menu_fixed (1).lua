--// wokong Hub V2 - Blox Fruit | Rainbow Menu (bố cục giống Banana Cat Hub) //--
--// Chạy SAU khi getgenv().Config đã khai báo. Menu chỉ đọc/ghi vào Config. //--

local Config = getgenv().Config or {}
getgenv().Config = Config

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting         = game:GetService("Lighting")
local TeleportService  = game:GetService("TeleportService")
local HttpService      = game:GetService("HttpService")
local StarterGui       = game:GetService("StarterGui")
local Stats            = game:GetService("Stats")
local LocalPlayer      = Players.LocalPlayer

local LOGO_ID = "rbxassetid://123794436165112"
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

getgenv().WK_Status  = getgenv().WK_Status  or {}   -- ghi trạng thái cho mục Info (vd WK_Status["Quest Progress"] = "3/17")
getgenv().WK_Lists   = getgenv().WK_Lists   or {}   -- ghi đè danh sách dropdown: WK_Lists["Select Boss"] = {...}
getgenv().WK_Buttons = getgenv().WK_Buttons or {}   -- gán hàm cho nút: WK_Buttons["Stop Tween"] = function() end
local Status, Lists, B = getgenv().WK_Status, getgenv().WK_Lists, getgenv().WK_Buttons

------------------------------------------------------------------
-- 1. FIX LAG (Boost FPS) - chạy 1 lần, xử lý theo lô
------------------------------------------------------------------
local fpsDone = false
local function BoostFps()
	if fpsDone then return end
	fpsDone = true
	pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
	Lighting.GlobalShadows = false
	Lighting.FogEnd = 9e9
	for _, v in ipairs(Lighting:GetChildren()) do
		if v:IsA("Atmosphere") then v:Destroy()
		elseif v:IsA("BlurEffect") or v:IsA("SunRaysEffect") or v:IsA("ColorCorrectionEffect")
			or v:IsA("BloomEffect") or v:IsA("DepthOfFieldEffect") then v.Enabled = false end
	end
	local function clean(v)
		if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Smoke") or v:IsA("Fire") or v:IsA("Sparkles") then
			v.Enabled = false
		elseif v:IsA("Decal") or v:IsA("Texture") then
			v.Transparency = 1
		elseif v:IsA("BasePart") then
			v.Material = Enum.Material.SmoothPlastic
			v.CastShadow = false
			v.Reflectance = 0
		end
	end
	task.spawn(function()
		local n = 0
		for _, v in ipairs(workspace:GetDescendants()) do
			pcall(clean, v)
			n += 1
			if n % 400 == 0 then task.wait() end
		end
	end)
	workspace.DescendantAdded:Connect(function(v) pcall(clean, v) end)
end

local parentGui = (gethui and gethui()) or game:GetService("CoreGui")
pcall(function()
	if parentGui:FindFirstChild("WokongHub") then parentGui.WokongHub:Destroy() end
	if parentGui:FindFirstChild("WK_Screen") then parentGui.WK_Screen:Destroy() end
end)

local function SetScreen(mode)
	local old = parentGui:FindFirstChild("WK_Screen")
	if old then old:Destroy() end
	if not mode then return end
	local g = Instance.new("ScreenGui")
	g.Name, g.IgnoreGuiInset, g.DisplayOrder = "WK_Screen", true, -1
	g.Parent = parentGui
	local f = Instance.new("Frame", g)
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = mode == "White" and WHITE or BLACK
	f.BorderSizePixel = 0
end

------------------------------------------------------------------
-- 2. RAINBOW (nhẹ: chỉ cập nhật phần đang hiển thị, ~24 FPS)
------------------------------------------------------------------
local RB_Global = {}
local function Rainbow(inst, prop, group) table.insert(group or RB_Global, {inst, prop}) end

------------------------------------------------------------------
-- 3. UI NỀN
------------------------------------------------------------------
local C = {
	bg   = Color3.fromRGB(13, 13, 17),  side = Color3.fromRGB(17, 17, 22),
	card = Color3.fromRGB(21, 21, 27),  row  = Color3.fromRGB(32, 32, 40),
	box  = Color3.fromRGB(16, 16, 21),  sub  = Color3.fromRGB(150, 150, 165),
	sel  = Color3.fromRGB(70, 60, 130),
}

local Gui = Instance.new("ScreenGui")
Gui.Name, Gui.ResetOnSpawn, Gui.ZIndexBehavior = "WokongHub", false, Enum.ZIndexBehavior.Sibling
Gui.Parent = parentGui

local function New(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function Round(o, r) New("UICorner", {CornerRadius = UDim.new(0, r or 6)}, o) end
local function Stroke(o, th, group)
	local s = New("UIStroke", {Thickness = th or 1.5, Color = WHITE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, o)
	Rainbow(s, "Color", group)
	return s
end

local function Drag(handle, target)
	local dragging, start, startPos
	handle.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging, start, startPos = true, i.Position, target.Position
			i.Changed:Connect(function() if i.UserInputState == Enum.UserInputState.End then dragging = false end end)
		end
	end)
	UserInputService.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - start
			target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
end

-- kéo thanh trượt (1 handler dùng chung)
local activeDrag, lockedPage
UserInputService.InputChanged:Connect(function(i)
	if activeDrag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
		activeDrag(i.Position.X)
	end
end)
UserInputService.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		activeDrag = nil
		if lockedPage then lockedPage.ScrollingEnabled = true; lockedPage = nil end
	end
end)

local cam = workspace.CurrentCamera
local vp = cam and cam.ViewportSize or Vector2.new(900, 420)
local W = math.clamp(vp.X * 0.55, 360, 500)
local H = math.clamp(vp.Y * 0.66, 220, 300)
local SW = math.clamp(W * 0.28, 105, 135)

local Main = New("Frame", {Size = UDim2.fromOffset(W, H), AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = C.bg, BorderSizePixel = 0, Active = true}, Gui)
Round(Main, 10); Stroke(Main, 1.6)
New("UIScale", {Scale = 1.2}, Main)

-- thanh tiêu đề
local Top = New("Frame", {Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1}, Main)
local Logo1 = New("ImageLabel", {Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(8, 4),
	BackgroundTransparency = 1, Image = LOGO_ID}, Top)
Round(Logo1, 14)
local TitleBox = New("Frame", {Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X,
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), BackgroundTransparency = 1}, Top)
New("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
	VerticalAlignment = Enum.VerticalAlignment.Center}, TitleBox)
local T1 = New("TextLabel", {Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1,
	Text = "wokong Hub", Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = WHITE}, TitleBox)
Rainbow(T1, "TextColor3")
New("TextLabel", {Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1,
	Text = "V2- Blox Fruit", Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = WHITE}, TitleBox)
Drag(Top, Main)

local function TopBtn(txt, x)
	local b = New("TextButton", {Size = UDim2.fromOffset(26, 22), Position = UDim2.new(1, x, 0, 7),
		BackgroundColor3 = C.row, Text = txt, Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE}, Top)
	Round(b, 5); return b
end
local BtnClose, BtnMin = TopBtn("X", -34), TopBtn("-", -64)

-- sidebar: ô tìm kiếm + danh sách tab
local Side = New("Frame", {Size = UDim2.fromOffset(SW, H - 44), Position = UDim2.fromOffset(6, 38),
	BackgroundColor3 = C.side, BorderSizePixel = 0}, Main)
Round(Side, 8)
local SearchBox = New("TextBox", {Size = UDim2.new(1, -12, 0, 28), Position = UDim2.fromOffset(6, 6), BackgroundColor3 = C.row,
	Text = "", PlaceholderText = "Search section or Function...", PlaceholderColor3 = C.sub, Font = Enum.Font.Gotham,
	TextSize = 10, TextColor3 = WHITE, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left}, Side)
Round(SearchBox, 6); New("UIPadding", {PaddingLeft = UDim.new(0, 8)}, SearchBox)
local TabList = New("ScrollingFrame", {Size = UDim2.new(1, 0, 1, -42), Position = UDim2.fromOffset(0, 40),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y}, Side)
New("UIListLayout", {Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder}, TabList)

-- vùng nội dung
local Content = New("Frame", {Size = UDim2.new(1, -(SW + 18), 1, -44), Position = UDim2.fromOffset(SW + 12, 38),
	BackgroundTransparency = 1}, Main)
local PageTitle = New("TextLabel", {Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = "",
	Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left}, Content)
New("UIPadding", {PaddingLeft = UDim.new(0, 4)}, PageTitle)

-- nút logo bật/tắt menu (ID 123794436165112)
local Logo = New("ImageButton", {Size = UDim2.fromOffset(40, 40), Position = UDim2.new(0, 10, 0.5, -20),
	BackgroundColor3 = C.bg, Image = LOGO_ID, Active = true}, Gui)
Round(Logo, 20); Stroke(Logo, 2); Drag(Logo, Logo)

-- nút Stop Tween nổi
local Float = New("TextButton", {Size = UDim2.fromOffset(92, 32), Position = UDim2.new(1, -112, 0.5, 40),
	BackgroundColor3 = C.card, Text = "Stop Tween", Visible = false, Font = Enum.Font.GothamBold, TextSize = 11,
	TextColor3 = WHITE}, Gui)
Round(Float, 8); Stroke(Float, 1.5); Drag(Float, Float)

local function ToggleMenu() Main.Visible = not Main.Visible end
local function ClickNotDrag(btn, fn)
	local startPos
	btn.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			startPos = btn.AbsolutePosition
		end
	end)
	btn.MouseButton1Click:Connect(function()
		if startPos and (btn.AbsolutePosition - startPos).Magnitude > 6 then return end
		fn()
	end)
end
ClickNotDrag(Logo, ToggleMenu)
BtnMin.MouseButton1Click:Connect(ToggleMenu)
BtnClose.MouseButton1Click:Connect(function() Gui:Destroy() end)
UserInputService.InputBegan:Connect(function(i, gp)
	if not gp and i.KeyCode == Enum.KeyCode.RightControl then ToggleMenu() end
end)

------------------------------------------------------------------
-- 4. TAB + PHẦN TỬ
------------------------------------------------------------------
local Tabs, Index, currentTab = {}, {}, nil
local Used, Painters, Infos = {}, {}, {}

local function Notify(key)   -- getgenv().WK_OnChange = function(key, value) ... end
	local f = getgenv().WK_OnChange
	if type(f) == "function" then task.spawn(f, key, Config[key]) end
end

local function OnToggle(key)
	if key == "Boost Fps" and Config[key] then BoostFps() end
	if key == "White Screen" then
		if Config[key] then Config["Black Screen"] = false; if Painters["Black Screen"] then Painters["Black Screen"]() end end
		SetScreen(Config[key] and "White" or nil)
	elseif key == "Black Screen" then
		if Config[key] then Config["White Screen"] = false; if Painters["White Screen"] then Painters["White Screen"]() end end
		SetScreen(Config[key] and "Black" or nil)
	end
end

local function SelectTab(t)
	if currentTab then
		currentTab.Page.Visible = false; currentTab.Ind.Visible = false
		currentTab.Btn.Font = Enum.Font.Gotham
	end
	currentTab = t
	t.Page.Visible = true; t.Ind.Visible = true; t.Btn.Font = Enum.Font.GothamBold
	PageTitle.Text = t.name
end

local function ApplySearch()
	local q = SearchBox.Text:lower()
	for _, t in ipairs(Tabs) do t.count = 0 end
	for _, e in ipairs(Index) do
		local m = q == "" or e.text:find(q, 1, true) ~= nil or e.tab.lname:find(q, 1, true) ~= nil
		e.row.Visible = m
		if m then e.tab.count += 1 end
	end
	for _, t in ipairs(Tabs) do
		for _, c in ipairs(t.cards) do
			local any = (q == "")
			for _, e in ipairs(c.rows) do if e.row.Visible then any = true break end end
			c.card.Visible = any
		end
		t.Btn.Visible = q == "" or t.count > 0
	end
	if currentTab and not currentTab.Btn.Visible then
		for _, t in ipairs(Tabs) do if t.Btn.Visible then SelectTab(t) break end end
	end
end
SearchBox:GetPropertyChangedSignal("Text"):Connect(ApplySearch)

local function autoMax(v)
	if v <= 10 then return 20 elseif v <= 100 then return 100 elseif v <= 1000 then return 1000 end
	return math.ceil(v * 2 / 1000) * 1000
end

local function Tab(name)
	local t = {name = name, lname = name:lower(), cards = {}, count = 0, group = {}}
	local Btn = New("TextButton", {Size = UDim2.new(1, -6, 0, 28), BackgroundTransparency = 1, Text = name,
		Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = WHITE, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = #Tabs + 1}, TabList)
	New("UIPadding", {PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 4)}, Btn)
	local Ind = New("Frame", {Size = UDim2.fromOffset(3, 18), Position = UDim2.new(0, -12, 0.5, -9),
		BackgroundColor3 = WHITE, Visible = false, BorderSizePixel = 0}, Btn)
	Round(Ind, 2); Rainbow(Ind, "BackgroundColor3", t.group)
	local Page = New("ScrollingFrame", {Size = UDim2.new(1, 0, 1, -24), Position = UDim2.fromOffset(0, 24),
		BackgroundTransparency = 1, Visible = false, ScrollBarThickness = 3, BorderSizePixel = 0,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y}, Content)
	New("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, Page)
	New("UIPadding", {PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 10)}, Page)
	t.Btn, t.Ind, t.Page = Btn, Ind, Page
	Btn.MouseButton1Click:Connect(function() SelectTab(t) end)
	table.insert(Tabs, t)
	if #Tabs == 1 then SelectTab(t) end

	local card, cardEntry
	local pageOrder, rowOrder = 0, 0

	function t:Section(title)
		pageOrder += 1; rowOrder = 0
		card = New("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = C.card, BorderSizePixel = 0, LayoutOrder = pageOrder}, Page)
		Round(card, 8)
		New("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center}, card)
		New("UIPadding", {PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8),
			PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)}, card)
		cardEntry = {card = card, rows = {}}
		table.insert(t.cards, cardEntry)
		if title then
			rowOrder += 1
			New("TextLabel", {Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Text = title,
				Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE, LayoutOrder = rowOrder}, card)
			rowOrder += 1
			local ln = New("Frame", {Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = WHITE, BorderSizePixel = 0,
				LayoutOrder = rowOrder}, card)
			Rainbow(ln, "BackgroundColor3", t.group)
		end
	end

	local function AddRow(h, text)
		if not card then t:Section(nil) end
		 += 1
		local r = New("Frame", {Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = C.row, BorderSizePixel = 0,
			LayoutOrder = rowOrder}, card)
		Round(r, 6)
		local e = {tab = t, row = r, text = (text or ""):lower()}
		table.insert(Index, e); table.insert(cardEntry.rows, e)
		return r
	end

	local function RowLabel(r, text, desc, rightW)
		local l = New("TextLabel", {Size = UDim2.new(1, -((rightW or 60) + 14), 0, desc and 18 or 32),
			Position = UDim2.fromOffset(12, desc and 4 or 0), BackgroundTransparency = 1, Text = text,
			Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd}, r)
		if desc then
			New("TextLabel", {Size = UDim2.new(1, -((rightW or 60) + 14), 0, 20), Position = UDim2.fromOffset(12, 22),
				BackgroundTransparency = 1, Text = desc, Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = C.sub,
				TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top}, r)
		end
		return l
	end

	-- ô tích (ghi vào Config[key])
	function t:Toggle(text, key, desc)
		Used[key] = true
		if Config[key] == nil then Config[key] = false end
		local r = AddRow(desc and 46 or 32, text)
		RowLabel(r, text, desc, 50)
		local box = New("Frame", {Size = UDim2.fromOffset(20, 20), AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0), BackgroundColor3 = C.box}, r)
		Round(box, 5); Stroke(box, 2, t.group)
		local fill = New("Frame", {Size = UDim2.fromOffset(12, 12), Position = UDim2.fromOffset(4, 4),
			BackgroundColor3 = WHITE, Visible = false, BorderSizePixel = 0}, box)
		Round(fill, 3); Rainbow(fill, "BackgroundColor3", t.group)
		local function paint() fill.Visible = Config[key] == true end
		Painters[key] = paint
		local hit = New("TextButton", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 2}, r)
		hit.MouseButton1Click:Connect(function() Config[key] = not Config[key]; paint(); OnToggle(key); Notify(key) end)
		paint()
	end

	-- nút "Click" (gán hàm: WK_Buttons["Tên nút"])
	function t:Button(text, desc)
		local r = AddRow(desc and 46 or 32, text)
		RowLabel(r, text, desc, 100)
		local b = New("TextButton", {Size = UDim2.fromOffset(70, 22), AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0), BackgroundColor3 = WHITE, Text = "Click", Font = Enum.Font.GothamBold,
			TextSize = 11, TextColor3 = BLACK}, r)
		Round(b, 6); Rainbow(b, "BackgroundColor3", t.group)
		b.MouseButton1Click:Connect(function() local f = B[text]; if f then task.spawn(f) end end)
	end

	-- ô nhập số + thanh trượt
	function t:Input(text, key, min, max)
		Used[key] = true
		local v = tonumber(Config[key]) or 0
		Config[key] = v
		min = min or 0; max = max or autoMax(v)
		local r = AddRow(54, text)
		New("TextLabel", {Size = UDim2.new(1, -110, 0, 22), Position = UDim2.fromOffset(12, 4), BackgroundTransparency = 1,
			Text = text, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = WHITE,
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd}, r)
		local tb = New("TextBox", {Size = UDim2.fromOffset(80, 22), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 4),
			BackgroundColor3 = C.box, Text = tostring(v), Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = WHITE,
			ClearTextOnFocus = false}, r)
		Round(tb, 5)
		local hit = New("TextButton", {Size = UDim2.new(1, -24, 0, 20), Position = UDim2.fromOffset(12, 30),
			BackgroundTransparency = 1, Text = ""}, r)
		local track = New("Frame", {Size = UDim2.new(1, 0, 0, 6), Position = UDim2.new(0, 0, 0.5, -3),
			BackgroundColor3 = Color3.fromRGB(55, 55, 66), BorderSizePixel = 0}, hit)
		Round(track, 3)
		local fill = New("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0}, track)
		Round(fill, 3); Rainbow(fill, "BackgroundColor3", t.group)
		local function show() fill.Size = UDim2.fromScale(math.clamp((Config[key] - min) / math.max(max - min, 1), 0, 1), 1) end
		local function setFromX(x)
			local f = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
			local nv = math.floor(min + (max - min) * f + 0.5)
			local changed = nv ~= Config[key]
			Config[key] = nv
			tb.Text = tostring(nv); show()
			if changed then Notify(key) end
		end
		hit.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				Page.ScrollingEnabled = false; lockedPage = Page
				setFromX(i.Position.X); activeDrag = setFromX
			end
		end)
		tb.FocusLost:Connect(function()
			local n = tonumber(tb.Text)
			if n then Config[key] = n; show(); Notify(key) else tb.Text = tostring(Config[key]) end
		end)
		show()
	end

	-- chỉ ô nhập số (không thanh trượt)
	function t:Number(text, key)
		Used[key] = true
		Config[key] = tonumber(Config[key]) or 0
		local r = AddRow(32, text); RowLabel(r, text, nil, 110)
		local tb = New("TextBox", {Size = UDim2.fromOffset(100, 22), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
			BackgroundColor3 = C.box, Text = tostring(Config[key]), PlaceholderText = "0", Font = Enum.Font.Gotham,
			TextSize = 11, TextColor3 = WHITE, ClearTextOnFocus = false}, r)
		Round(tb, 5)
		tb.FocusLost:Connect(function()
			local n = tonumber(tb.Text)
			if n then Config[key] = n; Notify(key) else tb.Text = tostring(Config[key]) end
		end)
	end

	-- ô nhập chữ ("Type here")
	function t:Text(text, key, placeholder)
		Used[key] = true
		Config[key] = tostring(Config[key] or "")
		local r = AddRow(32, text); RowLabel(r, text, nil, 160)
		local tb = New("TextBox", {Size = UDim2.fromOffset(150, 22), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
			BackgroundColor3 = C.box, Text = Config[key], PlaceholderText = placeholder or "Type here", PlaceholderColor3 = C.sub,
			Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = WHITE, ClearTextOnFocus = false}, r)
		Round(tb, 5)
		tb.FocusLost:Connect(function() Config[key] = tb.Text; Notify(key) end)
	end

	-- dòng thông tin (đọc từ WK_Status)
	function t:Info(text, statusKey, default)
		local r = AddRow(26, text)
		local l = New("TextLabel", {Size = UDim2.new(1, -20, 1, 0), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1,
			Text = text, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd}, r)
		table.insert(Infos, {l, text, statusKey or text, default or "-"})
	end

	-- chọn kỹ năng Z/X/C/V/F
	function t:Keys(text, key, list)
		Used[key] = true
		if type(Config[key]) ~= "table" then Config[key] = {} end
		local r = AddRow(54, text)
		New("TextLabel", {Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(12, 3), BackgroundTransparency = 1, Text = text,
			Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left}, r)
		local holder = New("Frame", {Size = UDim2.new(1, -24, 0, 22), Position = UDim2.fromOffset(12, 27), BackgroundTransparency = 1}, r)
		New("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6)}, holder)
		for _, k in ipairs(list) do
			local b = New("TextButton", {Size = UDim2.fromOffset(32, 22), BackgroundColor3 = C.box, Text = k,
				Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = WHITE}, holder)
			Round(b, 5)
			local function paint() b.BackgroundColor3 = Config[key][k] and C.sel or C.box end
			b.MouseButton1Click:Connect(function() Config[key][k] = (not Config[key][k]) or nil; paint(); Notify(key) end)
			paint()
		end
	end

	-- dropdown (">"): chọn 1 hoặc nhiều. Danh sách: list hoặc WK_Lists[key] (có thể là hàm)
	function t:Dropdown(text, key, list, multi, onPick)
		Used[key] = true
		local function getList()
			local l = Lists[key] or list or {}
			if type(l) == "function" then local ok, res = pcall(l); l = ok and res or {} end
			return l
		end
		if multi then
			if type(Config[key]) ~= "table" then Config[key] = {} end
		elseif Config[key] == nil then Config[key] = getList()[1] or "" end

		local r = AddRow(32, text)
		r.AutomaticSize = Enum.AutomaticSize.Y
		New("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center}, r)
		local pad = New("UIPadding", {}, r)
		local head = New("TextButton", {Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, Text = "", LayoutOrder = 0}, r)
		local lbl = New("TextLabel", {Size = UDim2.new(1, -44, 1, 0), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1,
			Text = text, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd}, head)
		local arrow = New("TextLabel", {Size = UDim2.fromOffset(20, 32), Position = UDim2.new(1, -26, 0, 0), BackgroundTransparency = 1,
			Text = ">", Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = WHITE}, head)
		local function shown()
			if not multi then return tostring(Config[key]) end
			local names = {}
			for k, v in pairs(Config[key]) do if v then table.insert(names, tostring(k)) end end
			table.sort(names)
			return #names == 0 and "None" or table.concat(names, ", ")
		end
		local function refreshText() lbl.Text = text .. " " .. shown() end
		refreshText()

		local listF = New("ScrollingFrame", {Size = UDim2.new(1, -16, 0, 100), BackgroundColor3 = C.box, Visible = false,
			ScrollBarThickness = 3, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
			LayoutOrder = 1}, r)
		Round(listF, 6)
		New("UIListLayout", {Padding = UDim.new(0, 2)}, listF)
		New("UIPadding", {PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 3)}, listF)

		local function build()
			for _, c in ipairs(listF:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
			local items = getList()
			listF.Size = UDim2.new(1, -16, 0, math.clamp(#items * 24 + 6, 30, 120))
			for _, name in ipairs(items) do
				local b = New("TextButton", {Size = UDim2.new(1, 0, 0, 22), BackgroundColor3 = C.row, Text = tostring(name),
					Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left}, listF)
				Round(b, 4); New("UIPadding", {PaddingLeft = UDim.new(0, 8)}, b)
				local function paint()
					local on = multi and Config[key][name] or ((not multi) and Config[key] == name)
					b.BackgroundColor3 = on and C.sel or C.row
				end
				paint()
				b.MouseButton1Click:Connect(function()
					if multi then Config[key][name] = (not Config[key][name]) or nil; paint()
					else
						Config[key] = name
						for _, o in ipairs(listF:GetChildren()) do if o:IsA("TextButton") then o.BackgroundColor3 = C.row end end
						paint()
						if onPick then onPick(name) end
					end
					refreshText(); Notify(key)
				end)
			end
		end
		head.MouseButton1Click:Connect(function()
			if not listF.Visible then build() end
			listF.Visible = not listF.Visible
			arrow.Text = listF.Visible and "v" or ">"
			pad.PaddingBottom = UDim.new(0, listF.Visible and 8 or 0)
		end)
		if onPick and not multi then onPick(Config[key]) end
	end

	return t
end

local function List(tab, items, fn)
	for _, e in ipairs(items) do
		if type(e) == "string" then fn(tab, (e:gsub("%s+$", "")), e) else fn(tab, e[1], e[2] or e[1], e[3], e[4]) end
	end
end
local function Toggles(tab, items) List(tab, items, function(t, label, key, desc) t:Toggle(label, key, desc) end) end
local function Sliders(tab, items) List(tab, items, function(t, label, key, mn, mx) t:Input(label, key, mn, mx) end) end
local function Buttons(tab, items) for _, n in ipairs(items) do tab:Button(n) end end

local function PlayerList()
	local t = {}
	for _, p in ipairs(Players:GetPlayers()) do if p ~= LocalPlayer then table.insert(t, p.Name) end end
	return t
end
local Weapons = {"Melee", "Sword", "Gun", "Blox Fruit"}

------------------------------------------------------------------
-- 5. NÚT MẶC ĐỊNH (bạn có thể ghi đè bằng WK_Buttons)
------------------------------------------------------------------
local function HopServer()
	task.spawn(function()
		local ok, body = pcall(function()
			return game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100")
		end)
		if not ok then return end
		for _, sv in ipairs(HttpService:JSONDecode(body).data or {}) do
			if sv.id ~= game.JobId and sv.playing < sv.maxPlayers then
				return TeleportService:TeleportToPlaceInstance(game.PlaceId, sv.id, LocalPlayer)
			end
		end
	end)
end
B["Copy Job Id"]       = B["Copy Job Id"]       or function() if setclipboard then setclipboard(game.JobId) end end
B["Join Job Id"]       = B["Join Job Id"]       or function()
	if Config["Join Job Id"] and Config["Join Job Id"] ~= "" then
		TeleportService:TeleportToPlaceInstance(game.PlaceId, Config["Join Job Id"], LocalPlayer) end end
B["Hop Server (Less Players)"] = B["Hop Server (Less Players)"] or HopServer
B["Rejoin"]            = B["Rejoin"]            or function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end
B["Stop Tween"]        = B["Stop Tween"]        or function()
	getgenv().WK_StopTween = true; task.delay(0.3, function() getgenv().WK_StopTween = false end) end
B["Show/Hide Floating Stop Tween"] = B["Show/Hide Floating Stop Tween"] or function() Float.Visible = not Float.Visible end
B["Fix UI Button Game"] = B["Fix UI Button Game"] or function()
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, true) end) end
ClickNotDrag(Float, function() B["Stop Tween"]() end)

---------------- Setting Farm ----------------
local SF = Tab("Setting Farm")
SF:Section("Setting Farm")
SF:Dropdown("Select Weapon:", "Select Weapon", Weapons, true)
Toggles(SF, {{"Use Skills + M1 (Blox Fruit)", "Use Skills + M1"}, "Double Damage (Blox Fruit)", "Attack No Animation",
	{"Kill Aura Only Volcano", "Kill Aura Only Raid And Volcano"}})
SF:Input("Time Delay Kill", "Time Delay Kill", 0, 20)
Toggles(SF, {"Auto Click", "Kill Aura With DragonStorm", "Fast Kill Aura Dragon Storm (RISK)", "Auto Turn On Buso",
	"Auto Turn On Observation", "Auto Turn On V3", "Auto Turn On V4", {"Teleport Y if Low Health", "Teleport Y"}})
SF:Input("% Health Player", "% Health Player", 0, 100)
SF:Input("Distance Teleport Y", "Distance Teleport Y", 0, 2000)
Toggles(SF, {"Tween Safe if have Items", "Use Portal Teleport", "Use Home Teleport", "Bring Mob"})
SF:Input("Bring Mob Count", "Bring Mob Count", 0, 20)
SF:Toggle("FastTween (risk)", "FastTween (risk)")
SF:Input("FastTween Speed", "FastTween Speed", 0, 1000)

---------------- Hold and Select Skill ----------------
local HS = Tab("Hold and Select Skill")
HS:Section("Select Skill")
HS:Keys("Select Skills Melee", "Select Skills Melee", {"Z", "X", "C"})
HS:Keys("Select Skills Sword", "Select Skills Sword", {"Z", "X"})
HS:Keys("Select Skills Gun", "Select Skills Gun", {"Z", "X"})
HS:Keys("Select Skills Blox Fruit", "Select Skills Blox Fruit", {"Z", "X", "C", "V", "F"})
HS:Section("Hold")
Toggles(HS, {"Use skill fast dont hold", "Auto Dodge Skill Mobs"})

---------------- Farming ----------------
local Farm = Tab("Farming")
local MethodFlags = {"Level Farm", "Farm Bones", "Farm Katakuri", "Farm Tyrant of the Skies", "Aura Farm"}
for _, f in ipairs(MethodFlags) do Used[f] = true end
-- nếu Config chưa có kiểu farm nhưng có cờ nào đang true thì lấy cờ đó
if Config["Select Method Farm"] == nil then
	for _, f in ipairs(MethodFlags) do if Config[f] == true then Config["Select Method Farm"] = f break end end
end

-- Hàm tiện cho vòng farm của bạn: local F = getgenv().WK_Farm()
getgenv().WK_Farm = function()
	return {
		Method   = Config["Select Method Farm"],            -- "Level Farm" / "Farm Bones" / ...
		Running  = Config["Start Farm"] == true,
		Quest    = Config["Auto Quest [Katakuri/Bone/Tyrant]"] == true,
		AuraDist = Config["Distance Farm Aura"],
		MaxMissingTyrantEyes = Config["Max Missing Tyrant Eyes"],
		Level = Config["Level Farm"], Bones = Config["Farm Bones"], Katakuri = Config["Farm Katakuri"],
		Tyrant = Config["Farm Tyrant of the Skies"], Aura = Config["Aura Farm"],
	}
end

Farm:Section("Farming")
Farm:Dropdown("Select Method Farm:", "Select Method Farm", MethodFlags, false, function(n)
	for _, f in ipairs(MethodFlags) do Config[f] = (f == n) end   -- chỉ 1 cờ true, đồng bộ với ô chọn
end)
Farm:Input("Distance Farm Aura", "Distance Farm Aura", 0, 1000)
Farm:Input("Max Missing Tyrant Eyes", "Max Missing Tyrant Eyes", 0, 4)
Toggles(Farm, {{"Ignore Summon and Attack Katakuri", "Ignore Attack Katakuri"},
	"Ignore Summon and Attack Tyrant of the sky", "Hop Find Katakuri"})
Farm:Toggle("Hop Find Less Eyes for Tyrant", "Hop Find Less Eyes for Tyrant",
	"Random hop until the Tyrant eyes still missing are at or below the slider.")
Farm:Section(nil)
Toggles(Farm, {{"Auto Quest (Katakuri/Bone/Tyrant)", "Auto Quest [Katakuri/Bone/Tyrant]"}, "Start Farm"})
Farm:Section("Secret Quest")
Toggles(Farm, {"Auto Secret Quest", {"Auto Eat Fruit", "Auto Eat Fruit To Do Quest"}})
Farm:Info("Quest Progress", "Quest Progress", "0/17")
Farm:Info("Current Quest", "Current Quest", "Waiting")
Farm:Section("Other Quest")
Toggles(Farm, {"Auto Quest Dragon Hunter", "Auto Quest Dojo Trainer"})
Farm:Section("Mastery Farm")
Farm:Dropdown("Select Method Farm Mastery:", "Select Method Farm Mastery", Weapons)
Farm:Input("Health %", "Health %", 0, 100)
Farm:Toggle("Farm Mastery", "Farm Mastery")
Farm:Toggle("Auto Farm Mastery 600 Melees", "Auto Farm Mastery 600 Melees")
Farm:Toggle("Auto Farm Mastery 600 Sword In Inventory", "Auto Farm Mastery 600 Sword In Inventory")
Farm:Section("Material")
Farm:Dropdown("Select Material:", "Select Material", {"Scrap Metal", "Leather", "Angel Wings", "Fish Tail", "Magma Ore",
	"Mystic Droplet", "Radioactive Material", "Vampire Fang", "Conjured Cocoa", "Mini Tusk", "Demonic Wisp", "Dragon Scale", "Gunpowder", "Bones"})
Toggles(Farm, {"Farm Material", "Ignore Collect Bone"})

---------------- Stack Farming ----------------
local Stack = Tab("Stack Farming")
Stack:Section("Stack Farming")
Toggles(Stack, {"Auto New World", "Auto Third World", "Teleport To Fruit", "Instant Collect Fruit (RISK)",
	"Teleport To Fruit Natural Only", "Teleport To Fruit [ Hop Server ]", "Auto Factory", "Auto Pirate Raid",
	"Auto Elite Hunter", "Hop Server Elite Hunter", "Auto Touch Pad Haki", "Auto Summon Rip Indra", "Attack Rip Indra",
	"Attack Soul Reaper", "Summon Soul Reaper", "Attack Dough King", "Summon Dough King", "Attack Darkbeard",
	"Summon Darkbeard", "Hop Find Darkbeard", "Hop Find Dough King", "Auto Sharkman Master", "Auto Yoru Mini",
	"Auto Yoru Mini (Hop Server)"})

---------------- Farming Other ----------------
local FO = Tab("Farming Other")
FO:Section("Chest")
FO:Input("Value Collect Chest to Hop", "Value Collect Chest to Hop", 0, 100)
Toggles(FO, {"Auto Chest Hop", "Use Method Teleport", "Auto Chest", "Auto Open Chest",
	{"Collect Chest When Server Spawn God's Chalice or Fist of Darkness", "Collect Chest When Server Spawn God's Chalice or Fist of Darkness"}})
FO:Section("Observation")
Toggles(FO, {"Auto Buy Chip and Attack Law", "Auto UP Observation V2", "Farm Observation", "Farm Observation [ Hop Server ]"})
FO:Input("Farm Observation Hop Delay", "Farm Observation Hop Delay", 0, 20)
FO:Section("Boss")
FO:Dropdown("Select Boss:", "Select Boss", {"Saber Expert", "The Gorilla King", "Bobby", "Yeti", "Mob Leader", "Vice Admiral",
	"Warden", "Chief Warden", "Swan", "Magma Admiral", "Fishman Lord", "Wysper", "Thunder God", "Cyborg", "Ice Admiral",
	"Greybeard", "Diamond", "Jeremy", "Fajita", "Don Swan", "Smoke Admiral", "Awakened Ice Admiral", "Tide Keeper", "Stone",
	"Island Empress", "Kilo Admiral", "Captain Elephant", "Beautiful Pirate", "Cake Queen", "Longma", "Soul Reaper"})
FO:Button("Refresh Boss")
Toggles(FO, {"Kill Boss", {"Auto Get Boss Quest", "Auto Boss Quest"}, "Kill All Boss", "Auto Attack All Mob and Boss", "Hop Server Find Boss"})
FO:Section("Other")
Toggles(FO, {"Hop Find Berry", "Auto Collect Berry", "Hop Server [ Haki color or Legendary Sword]"})

---------------- Fruit and Raid, Dungeon ----------------
local FR = Tab("Fruit and Raid, Dungeon")
FR:Section("Fruit")
Toggles(FR, {"Random Devil Fruit", "Auto Store Fruit", "Auto Close Gacha UI", "Get Fruit In Inventory Low Beli",
	"Auto Awake Fruit", "Drop Fruit When Inv Full", "Auto Spooky Gacha"})
FR:Section("Raid")
FR:Dropdown("Select Raid:", "Select Raid", {"Flame", "Ice", "Quake", "Light", "Dark", "String", "Rumble", "Magma", "Human: Buddha",
	"Sand", "Bird: Phoenix", "Dough"})
Toggles(FR, {"Auto Raid", "Auto Multi Raid", "Hop Sever Raid", "InstantKill Island 4-5 Raid", "Account Buy Chip",
	"Account Pick Slot Raid", "Ignore Ship Raid Sea 2"})
FR:Section("Dungeon")
Toggles(FR, {"Auto Join Dungeon", "Auto Attack Dungeon", "Auto Pick Card Dungeon", "Instant Kill Boss Dungeon (RISK)",
	"Account Start Dungeon"})
FR:Input("Min Player Join Dungeon", "Min Player Join Dungeon", 1, 10)

---------------- Sea Event ----------------
local Sea = Tab("Sea Event")
Sea:Section("Sea Event")
Sea:Dropdown("Select Zone:", "Select Zone", {"Zone 1", "Zone 2", "Zone 3", "Zone 4", "Zone 5", "Zone 6"})
Sea:Dropdown("Select Sea Events:", "Select Sea Events", {"Terrorshark", "Piranha", "Fish Crew Member", "Shark", "Seabeast",
	"Ghost Ship", "Pirate Brigade", "Pirate Grand Brigade", "Leviathan"}, true)
Sea:Dropdown("Select Boat:", "Select Boat", {"Beast Hunter", "Sloop", "Brigade", "Miracle", "Guardian", "The Sentinel", "Pirate Sloop"})
Sea:Dropdown("Select Weapons Use Skill:", "Select Weapons Use Skill", Weapons, true)
Toggles(Sea, {"Use Dragonstorm For Sea Event", "Use Click M1 Skull Guitar For Sea Event", "Auto Change Dragonstorm With Skull Guitar",
	"Use Click M1 Fruit For Sea Event", "Auto Change Dragonstorm When Kill Boat", "Reset Character Buy Boat",
	"Auto Dodge Skill Terrorshark", "Auto Dodge Skill Seabeast", "Teleport Boat Other CFrame if Rough Sea",
	"Tween Until Have Sea Event", "Will Back When over 10km"})
Sea:Section("Friend")
Sea:Dropdown("Select Friend:", "Select Friend", PlayerList)
Sea:Button("Refresh Player")
Toggles(Sea, {"Auto Sea Event With Friend", "Auto Repair Ur Ship", "Auto Sea Event", "Auto Find Mirage",
	"Teleport To Kitsune Island", "Auto Spawn Kitsune Island", "Hop Server Kitsune Island"})
Sea:Section("Kitsune / Ember")
Toggles(Sea, {"Auto Summon Soul Ember", "Auto Collect Soul Ember"})
Sea:Input("Values Azure Ember", "Values Azure Ember", 0, 100)
Toggles(Sea, {"Auto Trade Azure Ember", "Auto Buy Spy"})
Buttons(Sea, {"Teleport Your Boat To Current Position"})
Sea:Section("Leviathan")
Toggles(Sea, {"Auto Buy Boat Beast Hunter", "Use Your Boat Beast Hunter"})
Sea:Dropdown("Select Owner Boat Find Leviathan:", "Select Owner Boat Find Leviathan", PlayerList)
Sea:Button("Refresh Player")
Toggles(Sea, {"Multi Find Leviathan", "Auto Find Leviathan", "Destroy Rocks", "Auto Destroy IDK", "Auto Start Leviathan",
	"Attack Multi Segments Leviathan"})
Sea:Input("Value Damage Multi Segments", "Value Damage Multi Segments", 0, 100000)
Toggles(Sea, {"Auto Attack Leviathan", "Use Click M1 Fruit Leviathan", "Use DragonStorm Leviathan",
	"Use Click M1 Skull Guitar Leviathan", "Auto Fire Shoot Heart Leviathan", "Teleport Frozen Dimension",
	"Tween Boat To Frozen Dimension"})
Sea:Section("Boat")
Toggles(Sea, {"Drive Boat To Tiki", "Drive Boat To Hydra", "Fly Boat", "Protect Boat", "Change Speed Boat", "FastTweenBoat (risk)"})
Sliders(Sea, {{"Speed Boat Auto Drive", "Speed Boat Auto Drive", 0, 1000}, {"Value Speed Boat", "Value Speed Boat", 0, 1000},
	{"Value Speed Fly Boat", "Value Speed Fly Boat", 0, 1000}, {"Fly Height", "Fly Height", 0, 500},
	{"Protect Height", "Protect Height", 0, 500}, {"FastTweenBoat Speed", "FastTweenBoat Speed", 0, 1000}})

---------------- Upgrade Race ----------------
local Race = Tab("Upgrade Race")
Race:Section("Draco")
Toggles(Race, {"Auto Upgrade Race V2-V3 Draco", "Auto Trial Draco", "Fully Trial Draco", "Auto Buy Gear Draco",
	"Auto Finish Train Draco Quest", "Ignore Craft Volcanic Magnet Draco"})
Race:Section("Race V2-V3 / V4")
Toggles(Race, {"Auto Upgrade Race V2-V3", "Auto Get Fully Cyborg", "Auto Get Cyborg Hop Collect Chest", "Auto Get Cyborg",
	"Auto Get Ghoul", "Hop Server Get Ghoul", "No Frog", "Auto Buy Gear", "Teleport Acient Clock"})
Race:Dropdown("Select Gear V4:", "Select Gear V4", {"Omega", "Alpha", "Beta", "Gamma"})
Toggles(Race, {"Auto Choose Gears", "Auto Finish Train Quest", "Stack Train With Trial Race", "Auto Pull Lever",
	"Hop Server [Trial Or Pull Lever]"})
Race:Section("Trial")
Race:Dropdown("Select Players Multi:", "Select Players Multi", PlayerList, true)
Race:Button("Refresh Player")
Toggles(Race, {"Multi Trial", "Auto Reset Character", "Auto Trial", "Auto Turn On V3 Near Door"})
Race:Dropdown("Select Weapon Attack Trial:", "Select Weapon Attack Trial", Weapons)
Toggles(Race, {"Kill players When complete Trial", "Use Skill when Kill Player", "Teleport Y when Low Health Trial",
	"Just Use Skill when Player Active Ken"})

---------------- Get and Upgrade Items ----------------
local Get = Tab("Get and Upgrade Items")
Get:Section("Get and Upgrade Items")
Toggles(Get, {"Auto Trade Bone", "Auto Buy Legendary Sword", "Auto Buy Haki Color", "Auto Get Rainbow Haki", "Auto Soul Guitar",
	"Auto Yama", "Auto Tushita", "Auto CDK", "Auto TTK", "Auto Saber", "Auto Dark Blade V3", "Auto Craft Item Shark Anchor",
	"Start Craft Haki Skin", "Craft All Haki Skins", "Auto Upgrade Sword Inventory", "Auto Upgrade Gun Inventory"})

---------------- Volcano Event ----------------
local Vol = Tab("Volcano Event")
Vol:Section("Volcano Event")
Vol:Dropdown("Select Weapon Kill Golem:", "Select Weapon Kill Golem", Weapons)
Vol:Dropdown("Select Weapons Fix Lava:", "Select Weapons Fix Lava", Weapons)
Vol:Dropdown("Select Method Kill Golem:", "Select Method Kill Golem", {"Skills", "M1", "Skills + M1"})
Toggles(Vol, {"Auto Crafting Volcanic Magnet", "Ignore Craft Volcanic Magnet", "Auto Find Prehistoric Island",
	"Auto Event Prehistoric Island", "Auto Collect Bone", "Auto Collect Egg", "Fully Event Prehistoric Island",
	"Use Cannon to Break Vases"})

---------------- ESP ----------------
local Esp = Tab("ESP")
Esp:Section("ESP")
Toggles(Esp, {"ESP Berry", "ESP Island", "ESP Fruit", "ESP Player", "ESP Boat", "ESP NPC"})

---------------- PVP ----------------
local Pvp = Tab("PVP")
Pvp:Section("PVP")
Pvp:Dropdown("Select Player PVP:", "Select Player PVP", PlayerList)
Pvp:Dropdown("Select Method Aimbot:", "Select Method Aimbot", {"Camera", "Mouse", "Silent"})
Pvp:Button("Refresh Player")
Toggles(Pvp, {"Teleport Player", "Auto Aimbot", "Auto Aimbot Gun", "Aim Soru Body"})
Pvp:Section("Movement")
Pvp:Input("Input WalkSpeed", "Input WalkSpeed", 16, 500)
Pvp:Input("Input JumpPower", "Input JumpPower", 50, 500)
Toggles(Pvp, {"Change JumpPower", "Change WalkSpeed", "Walk On Water "})

---------------- Fishing ----------------
local Fish = Tab("Fishing")
Fish:Section("Fishing")
Toggles(Fish, {"Auto Fishing", "Auto Sell Fishing", "Auto Craft Rod", "Auto Accept Quest Fishing",
	"Auto Tween To Event Fishing Spot", "No Fishing Animations", "Change Size Reel"})
Fish:Dropdown("Select Fishing Rod to Craft:", "Select Fishing Rod to Craft", {"Gold Rod", "Fisherman Rod", "Silver Rod", "Bronze Rod"})

------------------------------------------------------------------
-- 6. NỘI DUNG CÁC TAB (thứ tự giống Banana Cat Hub)
------------------------------------------------------------------

---------------- Shop ----------------
local Shop = Tab("Shop")
Shop:Section("Shop")
Shop:Number("Input Number / ID", "Number Input")
Buttons(Shop, {"Redeem Code", "Buy Dual Flintlock", "Buy Cannon", "Reroll Race", "Buy Race Cyborg", "Buy Race Ghoul"})
Shop:Section("Fighting Styles")
Buttons(Shop, {"Black Leg", "Electro", "Fishman Karate", "Dragon Breath", "Superhuman", "Death Step",
	"Electric Claw", "Sharkman Karate", "Dragon Talon", "Godhuman", "Sanguine Art"})
Shop:Section("Abilities Shop")
Buttons(Shop, {"Skyjump ($10,000 Buy)", "Buso Haki ($25,000 Buy)", "Soru ($100,000 Beli)", "Observation Haki ($750,000 Buy)"})
Shop:Toggle("Buy Blox Fruit Sniper Shop", "Buy Blox Fruit Sniper Shop")

---------------- Status And Server ----------------
local Srv = Tab("Status And Server")
Srv:Section("Server Info")
Srv:Info("Players", "Players")
Srv:Info("Ping", "Ping")
Srv:Info("FPS", "FPS")
Srv:Info("Job Id", "JobId")
Srv:Section("Type here")
Srv:Text("Type here", "Join Job Id", "Job Id")
Srv:Toggle("Spam Join", "Spam Join")
Buttons(Srv, {"Copy Job Id", "Join Job Id", "Hop Server (Less Players)", "Rejoin"})
Srv:Toggle("Hop Less Players Server", "Hop Less Players")
Srv:Section("Hop Server")
Srv:Input("Time Hop Server", "Time Hop Server", 0, 60)
Srv:Dropdown("Hop Server Region:", "Hop Server Region", {"Any", "Singapore", "United States", "Germany", "Australia", "Brazil", "India", "Japan", "France", "United Kingdom"})
Toggles(Srv, {"Random Hop No Web", "Auto rejoin Disconnect"})

---------------- LocalPlayer ----------------
local LP = Tab("LocalPlayer")
LP:Section("Local Player")
LP:Dropdown("Change Team:", "Change Team", {"Pirates", "Marines"})
LP:Toggle("Noclip", "Noclip")
LP:Dropdown("Select Npc:", "Select Npc", {
	"Ice Cream Quest Giver", "Barista", "Cake Quest Giver 2", "Chocolate Quest Giver 1", "Chocolate Quest Giver 2",
	"Candy Cane Quest Giver", "Tiki Quest Giver 1", "Tiki Quest Giver 2", "Tiki Quest Giver 3",
	"Submerged Quest Giver 1", "Submerged Quest Giver 2"})
LP:Dropdown("Select Island:", "Select Island", {
	"Mansion", "Port Town", "Great Tree", "Floating Turtle", "Room Enma/Yama & Secret Temple", "CakeLoaf",
	"Castle on the sea", "Hydar Island", "Peanut Island", "Ice Cream Island", "House Hydar Island", "Tiki", "Haunted Castle"})
Toggles(LP, {"Teleport To Npc", "Teleport To Island", "Teleport Mirage", "Teleport Prehistoric Island"})
LP:Dropdown("Select Team:", "Select Team", {"Pirates", "Marines"})
LP:Toggle("Auto Translate", "Auto Translate", "It may take a bit longer to translate the first time.")
Buttons(LP, {"Stop Tween", "Show/Hide Floating Stop Tween", "Fix UI Button Game", "Load config in Web"})
LP:Button("Push Data To Web", "Just push when join game, if push again it will overwrite.")
Toggles(LP, {"Use Tween", "Show Items", "Noti Profile", "Auto Load Script"})
LP:Section("Performance (Fix Lag)")
Toggles(LP, {"Boost Fps", "White Screen", "Black Screen", "Remove Notifications"})
LP:Section("Shortcuts")
Buttons(LP, {"Open Devil Fruit Shop", "Open Devil Fruit Shop Mirage"})
LP:Dropdown("Select Stats:", "Select Stats", {"Melee", "Defense", "Sword", "Gun", "Blox Fruit"}, true)
LP:Toggle("Auto Stats", "Auto Stats")

------------------------------------------------------------------
-- 7. VÒNG LẶP NHẸ: rainbow + Info + WalkSpeed/JumpPower
------------------------------------------------------------------
do
	local acc, hue, fps = 0, 0, 60
	RunService.Heartbeat:Connect(function(dt)
		fps = fps * 0.9 + (1 / math.max(dt, 1e-3)) * 0.1
		acc += dt
		if acc < 1 / 24 then return end
		hue = (hue + acc * 0.2) % 1
		acc = 0
		local c = Color3.fromHSV(hue, 0.8, 1)
		local function run(g)
			for i = #g, 1, -1 do
				local o = g[i]
				if o[1].Parent then o[1][o[2]] = c else table.remove(g, i) end
			end
		end
		run(RB_Global)
		if currentTab and Main.Visible then run(currentTab.group) end
		Status["FPS"] = math.floor(fps + 0.5)
	end)
end

task.spawn(function()
	while Gui.Parent do
		Status["Players"] = #Players:GetPlayers() .. "/" .. Players.MaxPlayers
		Status["JobId"] = game.JobId
		pcall(function() Status["Ping"] = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) .. " ms" end)
		if Main.Visible then
			for _, i in ipairs(Infos) do i[1].Text = i[2] .. ": " .. tostring(Status[i[3]] or i[4]) end
		end
		local h = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if h then
			if Config["Change WalkSpeed"] then h.WalkSpeed = Config["Input WalkSpeed"] or 16 end
			if Config["Change JumpPower"] then h.UseJumpPower = true; h.JumpPower = Config["Input JumpPower"] or 50 end
		end
		task.wait(0.5)
	end
end)

if Config["Boost Fps"] then BoostFps() end
if Config["White Screen"] then SetScreen("White") elseif Config["Black Screen"] then SetScreen("Black") end
