local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Library = { Flags = {} }

local Theme = {
	Background = Color3.fromRGB(14, 15, 18),
	Surface = Color3.fromRGB(21, 23, 28),
	SurfaceHover = Color3.fromRGB(28, 31, 37),
	Line = Color3.fromRGB(38, 42, 50),
	Text = Color3.fromRGB(232, 234, 238),
	Muted = Color3.fromRGB(128, 135, 148),
	Accent = Color3.fromRGB(190, 242, 100),
}

local HEADER = 48
local SIDEBAR = 132
local TAB_HEIGHT = 32
local ROW = 40

local function create(className, properties, children)
	local instance = Instance.new(className)
	for key, value in properties do
		if key ~= "Parent" then
			instance[key] = value
		end
	end
	if children then
		for _, child in children do
			child.Parent = instance
		end
	end
	instance.Parent = properties.Parent
	return instance
end

local function tween(instance, goal, duration, style)
	local animation = TweenService:Create(
		instance,
		TweenInfo.new(duration or 0.18, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
		goal
	)
	animation:Play()
	return animation
end

local function corner(radius)
	return create("UICorner", { CornerRadius = UDim.new(0, radius or 6) })
end

local function stroke(color)
	return create("UIStroke", {
		Color = color or Theme.Line,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function padding(left, right, top, bottom)
	return create("UIPadding", {
		PaddingLeft = UDim.new(0, left),
		PaddingRight = UDim.new(0, right or left),
		PaddingTop = UDim.new(0, top or 0),
		PaddingBottom = UDim.new(0, bottom or top or 0),
	})
end

local function text(properties)
	local base = {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}
	for key, value in properties do
		base[key] = value
	end
	return create("TextLabel", base)
end

local function button(properties)
	local base = {
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = "",
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextColor3 = Theme.Text,
	}
	for key, value in properties do
		base[key] = value
	end
	return create("TextButton", base)
end

local function isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

local Window = {}
Window.__index = Window

local Tab = {}
Tab.__index = Tab

function Window:_connect(signal, callback)
	local connection = signal:Connect(callback)
	table.insert(self._connections, connection)
	return connection
end

-- Um único arrasto ativo por vez: serve para a janela, sliders e seletor de cor.
function Window:_draggable(object, onStart, onMove)
	self:_connect(object.InputBegan, function(input)
		if isPress(input) and not self._drag then
			self._drag = { input = input, move = onMove }
			onStart(input)
		end
	end)
end

function Window:_fire(flag, callback, value)
	if flag then
		Library.Flags[flag] = value
	end
	if callback then
		task.spawn(callback, value) -- um erro no seu callback não quebra a interface
	end
end

function Library:CreateWindow(options)
	options = options or {}
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local old = playerGui:FindFirstChild("GrafiteUI")
	if old then
		old:Destroy()
	end

	local self = setmetatable({
		_connections = {},
		_tabs = {},
		_drag = nil,
		_capturing = nil,
		_keybinds = {},
		_visible = true,
		_minimized = false,
		_token = 0,
		accent = options.Accent or Theme.Accent,
		size = options.Size or Vector2.new(520, 340),
		toggleKey = options.ToggleKey or Enum.KeyCode.RightShift,
	}, Window)

	self.gui = create("ScreenGui", {
		Name = "GrafiteUI",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 200,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = playerGui,
	})

	local camera = workspace.CurrentCamera
	local viewport = camera.ViewportSize
	self.baseScale = math.clamp(math.min((viewport.X - 24) / self.size.X, (viewport.Y - 24) / self.size.Y), 0.5, 1)
	self.scale = create("UIScale", { Scale = self.baseScale * 0.92 })

	self.main = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.5, -self.size.Y * self.baseScale / 2),
		Size = UDim2.fromOffset(self.size.X, self.size.Y),
		BackgroundColor3 = Theme.Background,
		ClipsDescendants = true,
		Active = true,
		Parent = self.gui,
	}, { corner(10), stroke(), self.scale })

	-- Cabeçalho
	local header = create("Frame", {
		Size = UDim2.new(1, 0, 0, HEADER),
		BackgroundTransparency = 1,
		Active = true,
		Parent = self.main,
	})
	create("Frame", {
		Position = UDim2.fromOffset(16, 18),
		Size = UDim2.fromOffset(3, 14),
		BackgroundColor3 = self.accent,
		BorderSizePixel = 0,
		Parent = header,
	})
	text({
		Position = UDim2.fromOffset(28, 8),
		Size = UDim2.new(1, -120, 0, 18),
		Text = options.Title or "Grafite",
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		Parent = header,
	})
	text({
		Position = UDim2.fromOffset(28, 26),
		Size = UDim2.new(1, -120, 0, 14),
		Text = options.Subtitle or "",
		Font = Enum.Font.Code,
		TextSize = 11,
		TextColor3 = Theme.Muted,
		Parent = header,
	})
	create("Frame", {
		Position = UDim2.new(0, 0, 1, -1),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Theme.Line,
		BorderSizePixel = 0,
		Parent = header,
	})

	local function headerButton(symbol, offset, hoverColor, onClick)
		local item = button({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, offset, 0.5, 0),
			Size = UDim2.fromOffset(28, 28),
			BackgroundColor3 = Theme.SurfaceHover,
			Text = symbol,
			TextColor3 = Theme.Muted,
			TextSize = 16,
			Parent = header,
		})
		corner(6).Parent = item
		self:_connect(item.MouseEnter, function()
			tween(item, { BackgroundTransparency = 0, TextColor3 = hoverColor })
		end)
		self:_connect(item.MouseLeave, function()
			tween(item, { BackgroundTransparency = 1, TextColor3 = Theme.Muted })
		end)
		self:_connect(item.Activated, onClick)
	end

	headerButton("×", -10, Color3.fromRGB(255, 95, 95), function()
		self:Destroy()
	end)
	headerButton("–", -42, Theme.Text, function()
		self._minimized = not self._minimized
		local height = if self._minimized then HEADER else self.size.Y
		tween(self.main, { Size = UDim2.fromOffset(self.size.X, height) }, 0.3)
	end)

	local dragStart, startPosition
	self:_draggable(header, function(input)
		dragStart, startPosition = input.Position, self.main.Position
	end, function(input)
		local delta = input.Position - dragStart
		self.main.Position = UDim2.new(
			startPosition.X.Scale, startPosition.X.Offset + delta.X,
			startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
		)
	end)

	-- Barra lateral de abas
	local sidebar = create("Frame", {
		Position = UDim2.fromOffset(0, HEADER),
		Size = UDim2.fromOffset(SIDEBAR, self.size.Y - HEADER),
		BackgroundTransparency = 1,
		Parent = self.main,
	})
	create("Frame", {
		Position = UDim2.new(1, -1, 0, 0),
		Size = UDim2.new(0, 1, 1, 0),
		BackgroundColor3 = Theme.Line,
		BorderSizePixel = 0,
		Parent = sidebar,
	})
	self.tabList = create("ScrollingFrame", {
		Position = UDim2.fromOffset(8, 10),
		Size = UDim2.new(1, -16, 1, -20),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 0,
		CanvasSize = UDim2.new(),
		Parent = sidebar,
	})
	self.indicator = create("Frame", {
		Size = UDim2.new(1, 0, 0, TAB_HEIGHT),
		BackgroundColor3 = Theme.Surface,
		Visible = false,
		Parent = self.tabList,
	}, {
		corner(6),
		create("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 0, 0.5, 0),
			Size = UDim2.fromOffset(2, 16),
			BackgroundColor3 = self.accent,
			BorderSizePixel = 0,
		}),
	})

	self.pages = create("Frame", {
		Position = UDim2.fromOffset(SIDEBAR, HEADER),
		Size = UDim2.fromOffset(self.size.X - SIDEBAR, self.size.Y - HEADER),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Parent = self.main,
	})

	-- Botão para reabrir (importante no celular, que não tem tecla).
	self.reopen = button({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 64),
		Size = UDim2.fromOffset(110, 30),
		BackgroundColor3 = Theme.Background,
		BackgroundTransparency = 0,
		Text = options.Title or "Abrir",
		TextTruncate = Enum.TextTruncate.AtEnd,
		Visible = false,
		Parent = self.gui,
	})
	corner(8).Parent = self.reopen
	stroke(self.accent).Parent = self.reopen
	self:_connect(self.reopen.Activated, function()
		self:SetVisible(true)
	end)

	self.notices = create("Frame", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -14, 1, -14),
		Size = UDim2.new(0, 260, 1, -28),
		BackgroundTransparency = 1,
		Parent = self.gui,
	}, {
		create("UIListLayout", {
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})

	self:_connect(UserInputService.InputChanged, function(input)
		local drag = self._drag
		if not drag then
			return
		end
		local isMouse = drag.input.UserInputType == Enum.UserInputType.MouseButton1
			and input.UserInputType == Enum.UserInputType.MouseMovement
		if isMouse or input == drag.input then
			drag.move(input)
		end
	end)
	self:_connect(UserInputService.InputEnded, function(input)
		local drag = self._drag
		if drag and (input == drag.input or input.UserInputType == Enum.UserInputType.MouseButton1) then
			self._drag = nil
		end
	end)
	self:_connect(UserInputService.InputBegan, function(input, processed)
		if input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end
		if self._capturing then
			local capture = self._capturing
			self._capturing = nil
			capture(input.KeyCode)
			return
		end
		if processed then
			return
		end
		if input.KeyCode == self.toggleKey then
			self:SetVisible(not self._visible)
		end
		for _, keybind in self._keybinds do
			if keybind.value == input.KeyCode then
				keybind.press()
			end
		end
	end)

	self.gui.Destroying:Connect(function()
		for _, connection in self._connections do
			connection:Disconnect()
		end
		table.clear(self._connections)
	end)

	tween(self.scale, { Scale = self.baseScale }, 0.35, Enum.EasingStyle.Back)
	return self
end

function Window:SetVisible(visible)
	self._visible = visible
	self._token += 1
	local token = self._token
	if visible then
		self.main.Visible = true
		self.reopen.Visible = false
		tween(self.scale, { Scale = self.baseScale }, 0.3, Enum.EasingStyle.Back)
	else
		self._drag = nil
		tween(self.scale, { Scale = self.baseScale * 0.9 }, 0.12)
		task.delay(0.12, function()
			if self._token == token then
				self.main.Visible = false
				self.reopen.Visible = true
			end
		end)
	end
end

function Window:Destroy()
	self.gui:Destroy()
end

function Window:Notify(options)
	local duration = options.Duration or 4
	self._noticeOrder = (self._noticeOrder or 0) + 1
	local holder = create("Frame", {
		Size = UDim2.new(1, 0, 0, 62),
		BackgroundTransparency = 1,
		LayoutOrder = self._noticeOrder,
		Parent = self.notices,
	})
	local card = create("Frame", {
		Position = UDim2.new(1, 30, 0, 0),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Background,
		ClipsDescendants = true,
		Parent = holder,
	}, { corner(8), stroke() })
	text({
		Position = UDim2.fromOffset(12, 10),
		Size = UDim2.new(1, -24, 0, 16),
		Text = options.Title or "Aviso",
		Font = Enum.Font.GothamBold,
		Parent = card,
	})
	text({
		Position = UDim2.fromOffset(12, 30),
		Size = UDim2.new(1, -24, 0, 22),
		Text = options.Text or "",
		TextSize = 12,
		TextColor3 = Theme.Muted,
		Parent = card,
	})
	local timer = create("Frame", {
		Position = UDim2.new(0, 0, 1, -2),
		Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = self.accent,
		BorderSizePixel = 0,
		Parent = card,
	})
	tween(card, { Position = UDim2.new() }, 0.3)
	TweenService:Create(timer, TweenInfo.new(duration, Enum.EasingStyle.Linear), { Size = UDim2.fromOffset(0, 2) }):Play()
	task.delay(duration, function()
		if not holder.Parent then
			return
		end
		tween(card, { Position = UDim2.new(1, 30, 0, 0) }, 0.25)
		task.delay(0.25, function()
			holder:Destroy()
		end)
	end)
end

function Window:CreateTab(name)
	local tab = setmetatable({ window = self, order = 0 }, Tab)
	local index = #self._tabs + 1

	tab.button = button({
		Position = UDim2.fromOffset(0, (index - 1) * (TAB_HEIGHT + 4)),
		Size = UDim2.new(1, 0, 0, TAB_HEIGHT),
		Text = name,
		TextColor3 = Theme.Muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 2,
		Parent = self.tabList,
	})
	padding(12, 4).Parent = tab.button
	self.tabList.CanvasSize = UDim2.fromOffset(0, index * (TAB_HEIGHT + 4))

	tab.page = create("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = Theme.Line,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Visible = false,
		Parent = self.pages,
	}, {
		padding(12, 12, 12, 12),
		create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	})

	self._tabs[index] = tab
	self:_connect(tab.button.Activated, function()
		self:_select(index)
	end)
	if index == 1 then
		self:_select(1)
	end
	return tab
end

function Window:_select(index)
	if self._selected == index then
		return
	end
	self._selected = index
	local y = (index - 1) * (TAB_HEIGHT + 4)
	-- O indicador mora dentro da lista, então rola junto com as abas.
	if self.indicator.Visible then
		tween(self.indicator, { Position = UDim2.fromOffset(0, y) }, 0.25)
	else
		self.indicator.Position = UDim2.fromOffset(0, y)
		self.indicator.Visible = true
	end
	for i, tab in self._tabs do
		local active = i == index
		tab.page.Visible = active
		tween(tab.button, { TextColor3 = if active then Theme.Text else Theme.Muted })
		if active then
			tab.page.Position = UDim2.fromOffset(0, 14)
			tween(tab.page, { Position = UDim2.new() }, 0.25)
		end
	end
end

function Tab:_row(height)
	self.order += 1
	return create("Frame", {
		Size = UDim2.new(1, 0, 0, height or ROW),
		BackgroundColor3 = Theme.Surface,
		ClipsDescendants = true,
		LayoutOrder = self.order,
		Parent = self.page,
	}, { corner(7), stroke() })
end

-- Área clicável no topo da linha, com realce ao passar o mouse.
function Tab:_hit(row, onClick)
	local hit = button({ Size = UDim2.new(1, 0, 0, ROW), Parent = row })
	self.window:_connect(hit.MouseEnter, function()
		tween(row, { BackgroundColor3 = Theme.SurfaceHover })
	end)
	self.window:_connect(hit.MouseLeave, function()
		tween(row, { BackgroundColor3 = Theme.Surface })
	end)
	self.window:_connect(hit.Activated, onClick)
	return hit
end

local function rowTitle(row, name, reserved)
	return text({
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -(reserved or 24), 0, ROW),
		Text = name,
		Parent = row,
	})
end

function Tab:AddSection(name)
	self.order += 1
	text({
		Size = UDim2.new(1, 0, 0, 20),
		Text = string.upper(name),
		Font = Enum.Font.Code,
		TextSize = 11,
		TextColor3 = self.window.accent,
		LayoutOrder = self.order,
		Parent = self.page,
	})
end

function Tab:AddLabel(content)
	local row = self:_row()
	local label = rowTitle(row, content)
	label.TextColor3 = Theme.Muted
	return {
		Set = function(_, value)
			label.Text = value
		end,
	}
end

function Tab:AddButton(options)
	local row = self:_row()
	rowTitle(row, options.Name, 48)
	local arrow = text({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 0),
		Size = UDim2.fromOffset(16, ROW),
		Text = "›",
		TextSize = 20,
		TextColor3 = Theme.Muted,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = row,
	})
	self:_hit(row, function()
		arrow.TextColor3 = self.window.accent
		arrow.Position = UDim2.new(1, -6, 0, 0)
		tween(arrow, { TextColor3 = Theme.Muted, Position = UDim2.new(1, -12, 0, 0) }, 0.35)
		if options.Callback then
			task.spawn(options.Callback)
		end
	end)
end

function Tab:AddToggle(options)
	local window = self.window
	local row = self:_row()
	rowTitle(row, options.Name, 70)
	local track = create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(36, 20),
		BackgroundColor3 = Theme.Line,
		Parent = row,
	}, { corner(10) })
	local knob = create("Frame", {
		Position = UDim2.fromOffset(3, 3),
		Size = UDim2.fromOffset(14, 14),
		BackgroundColor3 = Theme.Muted,
		Parent = track,
	}, { corner(7) })

	local value = false
	local control = {}
	local function render()
		tween(track, { BackgroundColor3 = if value then window.accent else Theme.Line })
		tween(knob, {
			Position = UDim2.fromOffset(if value then 19 else 3, 3),
			BackgroundColor3 = if value then Theme.Background else Theme.Muted,
		}, 0.22, Enum.EasingStyle.Back)
	end
	function control:Set(new, silent)
		value = new == true
		render()
		window:_fire(options.Flag, if silent then nil else options.Callback, value)
	end
	function control:Get()
		return value
	end
	control:Set(options.Default, true)
	self:_hit(row, function()
		control:Set(not value)
	end)
	return control
end

function Tab:AddSlider(options)
	local window = self.window
	local min, max = options.Min or 0, options.Max or 100
	local step = options.Step or 1
	local decimals = if step < 1 then math.ceil(-math.log10(step) - 1e-9) else 0
	local pattern = "%." .. decimals .. "f" .. string.gsub(options.Suffix or "", "%%", "%%%%")

	local row = self:_row(54)
	text({
		Position = UDim2.fromOffset(12, 6),
		Size = UDim2.new(1, -100, 0, 22),
		Text = options.Name,
		Parent = row,
	})
	local readout = text({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 6),
		Size = UDim2.fromOffset(80, 22),
		Font = Enum.Font.Code,
		TextColor3 = Theme.Muted,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = row,
	})
	local zone = create("Frame", {
		Position = UDim2.fromOffset(12, 30),
		Size = UDim2.new(1, -24, 0, 18),
		BackgroundTransparency = 1,
		Active = true,
		Parent = row,
	})
	local track = create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, 0, 0, 4),
		BackgroundColor3 = Theme.Line,
		BorderSizePixel = 0,
		Parent = zone,
	}, { corner(2) })
	local fill = create("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = window.accent,
		BorderSizePixel = 0,
		Parent = track,
	}, { corner(2) })
	create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromOffset(10, 10),
		BackgroundColor3 = Theme.Text,
		Parent = fill,
	}, { corner(5) })

	local value = nil
	local control = {}
	function control:Set(new, silent)
		local snapped = math.clamp(min + math.floor((new - min) / step + 0.5) * step, min, max)
		if snapped == value then
			return
		end
		value = snapped
		local alpha = if max > min then (value - min) / (max - min) else 0
		tween(fill, { Size = UDim2.fromScale(alpha, 1) }, 0.08)
		readout.Text = string.format(pattern, value)
		window:_fire(options.Flag, if silent then nil else options.Callback, value)
	end
	function control:Get()
		return value
	end
	control:Set(options.Default or min, true)

	local function fromInput(input)
		local alpha = math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		control:Set(min + alpha * (max - min))
	end
	window:_draggable(zone, fromInput, fromInput)
	return control
end

function Tab:AddDropdown(options)
	local window = self.window
	local row = self:_row()
	rowTitle(row, options.Name, 170)
	local readout = text({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -30, 0, 0),
		Size = UDim2.fromOffset(130, ROW),
		TextColor3 = Theme.Muted,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = row,
	})
	local chevron = text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -16, 0, ROW / 2),
		Size = UDim2.fromOffset(14, 14),
		Text = "›",
		TextSize = 18,
		TextColor3 = Theme.Muted,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = row,
	})
	local holder = create("Frame", {
		Position = UDim2.fromOffset(8, ROW),
		Size = UDim2.new(1, -16, 0, 0),
		BackgroundTransparency = 1,
		Parent = row,
	}, { create("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local list = table.clone(options.Options or {})
	local value = nil
	local open = false
	local items = {} -- { button, option, connection }
	local control = {}

	local function resize()
		local height = if open then ROW + #list * 30 + 6 else ROW
		tween(row, { Size = UDim2.new(1, 0, 0, height) }, 0.25)
		tween(chevron, { Rotation = if open then 90 else 0 }, 0.25)
		holder.Size = UDim2.new(1, -16, 0, #list * 30)
	end
	local function paint()
		readout.Text = if value == nil then "—" else tostring(value)
		for _, item in items do
			item.button.TextColor3 = if item.option == value then window.accent else Theme.Muted
		end
	end
	function control:Set(new, silent)
		value = new
		paint()
		window:_fire(options.Flag, if silent then nil else options.Callback, value)
	end
	function control:Get()
		return value
	end
	function control:Refresh(new)
		for _, item in items do
			item.connection:Disconnect()
			item.button:Destroy()
		end
		table.clear(items)
		list = table.clone(new)
		for i, option in list do
			local choice = button({
				Size = UDim2.new(1, 0, 0, 28),
				BackgroundColor3 = Theme.Background,
				BackgroundTransparency = 0,
				Text = tostring(option),
				TextColor3 = Theme.Muted,
				LayoutOrder = i,
				Parent = holder,
			})
			corner(5).Parent = choice
			local connection = choice.Activated:Connect(function()
				open = false
				resize()
				control:Set(option)
			end)
			items[i] = { button = choice, option = option, connection = connection }
		end
		if value ~= nil and not table.find(list, value) then
			value = nil
		end
		if options.Flag then
			Library.Flags[options.Flag] = value
		end
		paint()
		resize()
	end

	control:Refresh(list)
	control:Set(options.Default, true)
	self:_hit(row, function()
		open = not open
		resize()
	end)
	return control
end

function Tab:AddInput(options)
	local window = self.window
	local row = self:_row()
	rowTitle(row, options.Name, 190)
	local box = create("TextBox", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(160, 26),
		BackgroundColor3 = Theme.Background,
		Text = options.Default or "",
		PlaceholderText = options.Placeholder or "",
		PlaceholderColor3 = Theme.Muted,
		TextColor3 = Theme.Text,
		Font = Enum.Font.Code,
		TextSize = 12,
		ClearTextOnFocus = false,
		ClipsDescendants = true,
		Parent = row,
	}, { corner(5), padding(8) })
	local outline = stroke()
	outline.Parent = box

	local control = {}
	function control:Set(new, silent)
		box.Text = tostring(new)
		window:_fire(options.Flag, if silent then nil else options.Callback, box.Text)
	end
	function control:Get()
		return box.Text
	end
	if options.Flag then
		Library.Flags[options.Flag] = box.Text
	end
	window:_connect(box.Focused, function()
		tween(outline, { Color = window.accent })
	end)
	window:_connect(box.FocusLost, function()
		tween(outline, { Color = Theme.Line })
		window:_fire(options.Flag, options.Callback, box.Text)
	end)
	return control
end

function Tab:AddKeybind(options)
	local window = self.window
	local row = self:_row()
	rowTitle(row, options.Name, 110)
	local chip = text({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(86, 26),
		BackgroundColor3 = Theme.Background,
		BackgroundTransparency = 0,
		Font = Enum.Font.Code,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = row,
	})
	corner(5).Parent = chip

	local keybind = { value = nil }
	local control = {}
	function control:Set(key)
		keybind.value = key
		chip.Text = if key then key.Name else "nenhuma"
		if options.Flag then
			Library.Flags[options.Flag] = key
		end
	end
	function control:Get()
		return keybind.value
	end
	keybind.press = function()
		if options.Callback then
			task.spawn(options.Callback, keybind.value)
		end
	end
	control:Set(options.Default)
	table.insert(window._keybinds, keybind)

	self:_hit(row, function()
		chip.Text = "..."
		window._capturing = function(key)
			-- Backspace remove a tecla.
			control:Set(if key == Enum.KeyCode.Backspace then nil else key)
			if options.Changed then
				task.spawn(options.Changed, keybind.value)
			end
		end
	end)
	return control
end

function Tab:AddColorPicker(options)
	local window = self.window
	local row = self:_row()
	rowTitle(row, options.Name, 70)
	local swatch = create("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 10),
		Size = UDim2.fromOffset(36, 20),
		Parent = row,
	}, { corner(5), stroke() })

	local hue, saturation, brightness = (options.Default or window.accent):ToHSV()
	local bars = {}
	local control = {}
	local render

	local function addBar(index, set)
		local bar = create("Frame", {
			Position = UDim2.fromOffset(12, ROW + 4 + (index - 1) * 22),
			Size = UDim2.new(1, -24, 0, 14),
			BackgroundColor3 = Color3.new(1, 1, 1),
			Active = true,
			Parent = row,
		}, { corner(4) })
		local gradient = create("UIGradient", { Parent = bar })
		local marker = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(4, 18),
			BackgroundColor3 = Color3.new(1, 1, 1),
			Parent = bar,
		}, { corner(2), stroke(Theme.Background) })
		bars[index] = { gradient = gradient, marker = marker }
		local function fromInput(input)
			set(math.clamp((input.Position.X - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1))
			render()
			window:_fire(options.Flag, options.Callback, control:Get())
		end
		window:_draggable(bar, fromInput, fromInput)
	end

	addBar(1, function(alpha)
		hue = alpha
	end)
	addBar(2, function(alpha)
		saturation = alpha
	end)
	addBar(3, function(alpha)
		brightness = alpha
	end)

	function render()
		swatch.BackgroundColor3 = Color3.fromHSV(hue, saturation, brightness)
		local rainbow = {}
		for i = 0, 6 do
			table.insert(rainbow, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1)))
		end
		bars[1].gradient.Color = ColorSequence.new(rainbow)
		bars[2].gradient.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHSV(hue, 1, 1))
		bars[3].gradient.Color = ColorSequence.new(Color3.new(0, 0, 0), Color3.fromHSV(hue, saturation, 1))
		for i, alpha in { hue, saturation, brightness } do
			bars[i].marker.Position = UDim2.fromScale(alpha, 0.5)
		end
	end

	function control:Set(color, silent)
		hue, saturation, brightness = color:ToHSV()
		render()
		window:_fire(options.Flag, if silent then nil else options.Callback, self:Get())
	end
	function control:Get()
		return Color3.fromHSV(hue, saturation, brightness)
	end
	control:Set(control:Get(), true)

	local open = false
	self:_hit(row, function()
		open = not open
		tween(row, { Size = UDim2.new(1, 0, 0, if open then ROW + 72 else ROW) }, 0.25)
	end)
	return control
end

return Library