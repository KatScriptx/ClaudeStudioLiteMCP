--!strict
-- The shop (DECISIONS A49, made plain in A50): a cream board with the title, the player's cash and a close button,
-- over one scrolling list. The popular product is a wide card at the top; the rest are plain white cards in two
-- columns, in sections. Every card is laid out the same way: an icon tile in the product's colour, its name, one
-- short line, and its price button.
--
-- Motion is short and calm: the board pops in over the dimmed world, the cards arrive one after another, a card
-- lifts a little under the pointer, and a purchase flashes its card. Nothing loops.
--
-- The server decides every purchase. The controller sends onBuy and calls Celebrate or Refuse with the answer.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Shared.Util.Trove)
local UiTheme = require(ReplicatedStorage.Shared.Config.UiTheme)
local Bindings = require(script.Parent.Parent.Parent.Bindings)
local MarketLogic = require(script.Parent.Parent.Parent.Logic.MarketLogic)
local Button = require(script.Parent.Parent.Parent.Kit.Button)
local CurrencyPill = require(script.Parent.Parent.Parent.Kit.CurrencyPill)
local Icon = require(script.Parent.Parent.Parent.Kit.Icon)
local Motion = require(script.Parent.Parent.Parent.Kit.Motion)
local Style = require(script.Parent.Parent.Parent.Kit.Style)
local Toast = require(script.Parent.Parent.Parent.Kit.Toast)
local UiSound = require(script.Parent.Parent.Parent.Kit.UiSound)

local COLORS = UiTheme.Colors
local CONFIG = UiTheme.Shop
local TEXT = UiTheme.Text
local MOTION = UiTheme.Motion

export type Handlers = {
	onBuy: (id: string) -> (),
	onClose: () -> (),
}

export type ShopScreen = {
	Gui: ScreenGui,
	Toasts: Toast.Stack,
	Refresh: (self: ShopScreen, view: MarketLogic.ShopView) -> (),
	SetCash: (self: ShopScreen, amount: number) -> (),
	ApplyLayout: (self: ShopScreen, viewport: Vector2, topInset: number) -> (),
	Open: (self: ShopScreen) -> (),
	Close: (self: ShopScreen) -> (),
	IsOpen: (self: ShopScreen) -> boolean,
	Celebrate: (self: ShopScreen, id: string) -> (),
	Refuse: (self: ShopScreen, id: string) -> (),
	ButtonOf: (self: ShopScreen, id: string) -> TextButton?,
	FirstFocus: (self: ShopScreen) -> GuiObject?,
	Destroy: (self: ShopScreen) -> (),
}

-- One product's card and the parts a refresh or a moment touches.
type CardView = {
	root: Frame,
	scale: UIScale,
	stroke: UIStroke,
	button: Button.Button,
	name: TextLabel,
	description: TextLabel,
	tag: Frame,
	tagLabel: TextLabel,
	flash: Frame,
	accent: Color3,
	featured: boolean,
	lastAction: string,
	lastState: string,
}

local CARD_STROKE = 3
local INK_SOFT = Color3.fromRGB(110, 84, 64) -- the description: ink, a step quieter than the name

local ShopScreen = {}

-- How each state is painted: a product to buy is leaf green, one that is owned or not yet on sale is quiet.
local function variantFor(product: MarketLogic.Product): Button.Variant
	if product.state == "Ready" then
		return "Leaf"
	elseif product.state == "Short" then
		return "Cream"
	end
	return "Dim"
end

local function actionText(product: MarketLogic.Product): string
	return product.action
end

local function inkLabel(props: { [string]: any }, size: number): TextLabel
	props.TextColor3 = props.TextColor3 or COLORS.TextDark
	local label = Style.label(props)
	Style.fitText(label, size)
	return label
end

function ShopScreen.new(parent: Instance, handlers: Handlers): ShopScreen
	local trove = Trove.new()
	local isOpen = false
	local closeToken = 0
	local targetScale = 1
	local cards: { [string]: CardView } = {}
	local order: { string } = {}
	local builtKey = ""
	local firstFocus: GuiObject? = nil
	local cardTrove = Trove.new()

	local gui: ScreenGui = trove:Add(Style.make("ScreenGui", {
		Name = "Shop",
		Parent = parent,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		DisplayOrder = CONFIG.DISPLAY_ORDER,
		Enabled = false,
	}))

	-- The world dims behind the board; a press on it closes the shop.
	local dim: TextButton = Style.make("TextButton", {
		Name = "Dim",
		Parent = gui,
		AutoButtonColor = false,
		Selectable = false,
		Text = "",
		BackgroundColor3 = COLORS.Shadow,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, -200), -- reaches under Roblox's top bar too
		Size = UDim2.new(1, 0, 1, 400),
	})
	trove:Add(dim.Activated:Connect(function()
		handlers.onClose()
	end))

	-- The board: cream, with the ink outline and a soft shadow, like every sign in the game.
	local board: Frame = Style.frame({
		Name = "Board",
		Parent = gui,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(CONFIG.WIDTH, CONFIG.MIN_HEIGHT),
		Active = true,
	})
	local boardScale = Style.scale(board, "Layout")
	Style.dropShadow(board, UiTheme.Corners.Panel, UiTheme.Stroke.Outline, 0)
	local body: Frame = Style.frame({
		Name = "Body",
		Parent = board,
		BackgroundColor3 = COLORS.Cream,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 1,
	})
	Style.corner(body, UiTheme.Corners.Panel)
	Style.stroke(body, UiTheme.Stroke.Outline)

	-- Header: the title on the left; the player's cash and the close button on the right.
	local header: Frame = Style.frame({
		Name = "Header",
		Parent = board,
		Position = UDim2.fromOffset(CONFIG.PADDING, 0),
		Size = UDim2.new(1, -2 * CONFIG.PADDING, 0, CONFIG.HEADER_HEIGHT),
		ZIndex = 2,
	})
	Style.label({
		Name = "Title",
		Parent = header,
		Text = TEXT.SHOP_TITLE,
		Font = UiTheme.Fonts.Heading,
		TextColor3 = COLORS.TextDark,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = CONFIG.TITLE_SIZE,
		Size = UDim2.new(0.5, 0, 1, 0),
		ZIndex = 2,
	})
	local close = Button.new({
		Parent = header,
		Name = "Close",
		Text = "",
		Icon = "Close",
		Variant = "Barn",
		Hint = Bindings.CloseMenu,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromOffset(CONFIG.CLOSE_SIZE, CONFIG.CLOSE_SIZE),
		OnActivated = function()
			handlers.onClose()
		end,
	})
	close.Frame.ZIndex = 3
	trove:Add(close)
	local wallet = CurrencyPill.new({
		Parent = header,
		Name = "Cash",
		Icon = "Coin",
		Height = CONFIG.PILL_HEIGHT,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -(CONFIG.CLOSE_SIZE + CONFIG.GAP), 0.5, 0),
	})
	wallet.Frame.ZIndex = 3
	trove:Add(wallet)
	-- A thin rule under the header.
	Style.frame({
		Name = "Rule",
		Parent = board,
		BackgroundColor3 = COLORS.CreamDark,
		Position = UDim2.fromOffset(CONFIG.PADDING, CONFIG.HEADER_HEIGHT),
		Size = UDim2.new(1, -2 * CONFIG.PADDING, 0, 3),
		ZIndex = 2,
	})

	-- Everything for sale scrolls in one list under the header.
	local scroll: ScrollingFrame = Style.make("ScrollingFrame", {
		Name = "Grid",
		Parent = board,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		-- The list reaches EDGE_ROOM past the cards on each side and pads it back, so a lifted card is not clipped.
		Position = UDim2.fromOffset(CONFIG.PADDING - CONFIG.EDGE_ROOM, CONFIG.HEADER_HEIGHT + 6),
		Size = UDim2.new(1, -2 * (CONFIG.PADDING - CONFIG.EDGE_ROOM), 1, -(CONFIG.HEADER_HEIGHT + 6 + CONFIG.PADDING / 2)),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = CONFIG.SCROLL_BAR,
		ScrollBarImageColor3 = COLORS.TextDark,
		VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
		Selectable = false,
		ZIndex = 2,
	})
	Style.make("UIListLayout", {
		Parent = scroll,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, CONFIG.GAP),
	})
	Style.make("UIPadding", {
		Parent = scroll,
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, CONFIG.PADDING),
		PaddingLeft = UDim.new(0, CONFIG.EDGE_ROOM),
		PaddingRight = UDim.new(0, CONFIG.EDGE_ROOM),
	})

	local toastRoot: Frame = Style.frame({
		Name = "Toasts",
		Parent = gui,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 12),
		Size = UDim2.fromOffset(UiTheme.Toast.WIDTH, UiTheme.Toast.HEIGHT * 3),
	})
	local toasts = Toast.new(toastRoot)

	-- The width cards are laid out at, in design pixels: the list less its padding and scroll bar.
	local function listWidth(): number
		return CONFIG.WIDTH - 2 * CONFIG.PADDING - CONFIG.SCROLL_BAR
	end

	-- One product's card. Wide (the popular product): tile left, words beside it, button right. Otherwise: tile top
	-- left with its ribbon across from it, then the name, the line and the button down the card.
	local function makeCard(product: MarketLogic.Product, cardParent: Instance, featured: boolean, layoutOrder: number): CardView
		local look = CONFIG.PRODUCTS[product.style] or CONFIG.PRODUCTS[CONFIG.FEATURED_ID]
		local pad = CONFIG.CARD_PADDING
		-- The layout places an empty slot; the card sits centred in it, so the hover lift grows evenly from the
		-- middle instead of out past the list's right edge.
		local slot: Frame = cardTrove:Add(Style.frame({
			Name = product.id,
			Parent = cardParent,
			LayoutOrder = layoutOrder,
			Size = UDim2.new(1, 0, 0, if featured then CONFIG.FEATURED_HEIGHT else CONFIG.CARD_HEIGHT),
		}))
		local root: Frame = Style.frame({
			Name = "Card",
			Parent = slot,
			BackgroundColor3 = COLORS.TextLight,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			Active = true,
			ZIndex = 2,
		})
		Style.corner(root, UiTheme.Corners.Large)
		local stroke = Style.stroke(root, CARD_STROKE)
		local scale = Style.scale(root)

		-- The icon tile: the product's colour, lighter at the top, with its icon.
		local tileSize = if featured then CONFIG.FEATURED_TILE_SIZE else CONFIG.TILE_SIZE
		local tile: Frame = Style.frame({
			Name = "Tile",
			Parent = root,
			BackgroundColor3 = COLORS.White,
			AnchorPoint = if featured then Vector2.new(0, 0.5) else Vector2.new(0, 0),
			Position = if featured then UDim2.new(0, pad, 0.5, 0) else UDim2.fromOffset(pad, pad),
			Size = UDim2.fromOffset(tileSize, tileSize),
			ZIndex = 3,
		})
		Style.corner(tile, UiTheme.Corners.Medium)
		Style.stroke(tile, CARD_STROKE)
		Style.make("UIGradient", {
			Parent = tile,
			Rotation = 90,
			Color = ColorSequence.new(look.accent:Lerp(COLORS.White, 0.35), look.accent),
		})
		cardTrove:Add(Icon.new({
			Parent = tile,
			Icon = look.icon,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.78, 0.78),
			ZIndex = 4,
		}))

		-- A small ribbon: POPULAR, BEST VALUE or OWNED.
		local tag: Frame = Style.frame({
			Name = "Tag",
			Parent = root,
			BackgroundColor3 = look.accent,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -pad, 0, pad),
			Size = UDim2.fromOffset(110, CONFIG.TAG_HEIGHT),
			Visible = false,
			ZIndex = 4,
		})
		Style.corner(tag, UiTheme.Corners.Round)
		local tagLabel = Style.label({
			Name = "Text",
			Parent = tag,
			Font = UiTheme.Fonts.Heading,
			TextColor3 = COLORS.TextLight,
			Size = UDim2.new(1, -12, 1, 0),
			Position = UDim2.fromOffset(6, 0),
			ZIndex = 4,
		})
		Style.fitText(tagLabel, UiTheme.TextSize.Caption)
		Style.outlineText(tagLabel)

		local wordsLeft = if featured then pad + tileSize + pad else pad
		local nameTop = if featured then pad + 6 else pad + tileSize + 8
		local wordsRight = if featured then CONFIG.FEATURED_BUTTON_WIDTH + 2 * pad else pad
		local name = inkLabel({
			Name = "ProductName",
			Parent = root,
			Font = UiTheme.Fonts.Heading,
			Text = product.name,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(wordsLeft, nameTop),
			Size = UDim2.new(1, -(wordsLeft + wordsRight), 0, if featured then 44 else 34),
			ZIndex = 3,
		}, if featured then UiTheme.TextSize.Number else UiTheme.TextSize.Label)
		local description = inkLabel({
			Name = "Description",
			Parent = root,
			FontFace = UiTheme.FontFaces.BodyBold,
			Text = product.description,
			TextColor3 = INK_SOFT,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Position = UDim2.fromOffset(wordsLeft, nameTop + (if featured then 48 else 36)),
			Size = UDim2.new(1, -(wordsLeft + wordsRight), 0, if featured then 56 else 52),
			ZIndex = 3,
		}, UiTheme.TextSize.Body)

		local button = Button.new({
			Parent = root,
			Name = "Buy",
			Text = actionText(product),
			Variant = variantFor(product),
			TextSize = UiTheme.TextSize.Body,
			AnchorPoint = if featured then Vector2.new(1, 0.5) else Vector2.new(0.5, 1),
			Position = if featured then UDim2.new(1, -pad, 0.5, 0) else UDim2.new(0.5, 0, 1, -pad + 4),
			Size = if featured
				then UDim2.fromOffset(CONFIG.FEATURED_BUTTON_WIDTH, CONFIG.BUTTON_HEIGHT + 4)
				else UDim2.new(1, -2 * pad, 0, CONFIG.BUTTON_HEIGHT),
			OnActivated = function()
				handlers.onBuy(product.id)
			end,
		})
		button.Frame.ZIndex = 5
		cardTrove:Add(button)

		-- A white flash for a purchase that went through.
		local flash: Frame = Style.frame({
			Name = "Flash",
			Parent = root,
			BackgroundColor3 = COLORS.White,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 6,
		})
		Style.corner(flash, UiTheme.Corners.Large)

		local view: CardView = {
			root = root,
			scale = scale,
			stroke = stroke,
			button = button,
			name = name,
			description = description,
			tag = tag,
			tagLabel = tagLabel,
			flash = flash,
			accent = look.accent,
			featured = featured,
			lastAction = "",
			lastState = "",
		}

		-- Under the pointer the card lifts a little and its rim takes the product's colour.
		cardTrove:Add(root.MouseEnter:Connect(function()
			Motion.tween(scale, MOTION.Hover, { Scale = CONFIG.HOVER_SCALE })
			stroke.Color = look.accent
		end))
		cardTrove:Add(root.MouseLeave:Connect(function()
			Motion.tween(scale, MOTION.Release, { Scale = 1 })
			stroke.Color = COLORS.Outline
		end))
		return view
	end

	-- Paints a card with its product's current state.
	local function paint(view: CardView, product: MarketLogic.Product)
		local action = actionText(product)
		if action ~= view.lastAction or product.state ~= view.lastState then
			if view.lastAction ~= "" then
				view.button:Pop()
			end
			view.lastAction, view.lastState = action, product.state
			view.button:SetText(action)
			view.button:SetVariant(variantFor(product))
			view.button:SetEnabled(product.enabled and product.state ~= "Unavailable" and product.state ~= "Owned")
		end
		view.name.Text = product.name
		view.description.Text = product.description
		local tagText = if view.featured and product.tag ~= TEXT.SHOP_OWNED then TEXT.SHOP_FEATURED else product.tag
		view.tag.Visible = tagText ~= nil
		if tagText then
			view.tagLabel.Text = tagText
			view.tag.BackgroundColor3 = if tagText == TEXT.SHOP_OWNED then COLORS.Leaf else view.accent
			view.tag.Size = UDim2.fromOffset(math.max(84, #tagText * 11 + 22), CONFIG.TAG_HEIGHT)
		end
	end

	local function build(view: MarketLogic.ShopView)
		cardTrove:Clean()
		table.clear(cards)
		table.clear(order)
		for _, child in scroll:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		firstFocus = nil

		local cellW = math.floor((listWidth() - CONFIG.GAP) / 2)
		local featured = view.featured
		if featured then
			local card = makeCard(featured, scroll, true, 0)
			cards[featured.id] = card
			table.insert(order, featured.id)
			firstFocus = card.button.Frame
		end
		for sectionIndex, section in view.sections do
			local block: Frame = Style.frame({
				Name = `Section{sectionIndex}`,
				Parent = scroll,
				LayoutOrder = sectionIndex,
				AutomaticSize = Enum.AutomaticSize.Y,
				Size = UDim2.fromScale(1, 0),
			})
			Style.make("UIListLayout", {
				Parent = block,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 6),
			})
			inkLabel({
				Name = "Title",
				Parent = block,
				LayoutOrder = 0,
				Font = UiTheme.Fonts.Heading,
				Text = section.title,
				TextXAlignment = Enum.TextXAlignment.Left,
				Size = UDim2.new(1, 0, 0, CONFIG.SECTION_HEIGHT),
			}, UiTheme.TextSize.Label)
			local gridFrame: Frame = Style.frame({
				Name = "Cards",
				Parent = block,
				LayoutOrder = 1,
				AutomaticSize = Enum.AutomaticSize.Y,
				Size = UDim2.fromScale(1, 0),
			})
			Style.make("UIGridLayout", {
				Parent = gridFrame,
				SortOrder = Enum.SortOrder.LayoutOrder,
				CellPadding = UDim2.fromOffset(CONFIG.GAP, CONFIG.GAP),
				CellSize = UDim2.fromOffset(cellW, CONFIG.CARD_HEIGHT),
			})
			for productIndex, product in section.products do
				local card = makeCard(product, gridFrame, false, productIndex)
				cards[product.id] = card
				table.insert(order, product.id)
				firstFocus = firstFocus or card.button.Frame
			end
		end
	end

	local self = { Gui = gui, Toasts = toasts } :: ShopScreen
	local lastViewport, lastInset = Vector2.new(1280, 720), 0
	trove:Add(gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if isOpen and gui.AbsoluteSize.X > 0 then
			self:ApplyLayout(gui.AbsoluteSize, lastInset)
		end
	end))

	function self:Refresh(view: MarketLogic.ShopView)
		local keyParts = {}
		if view.featured then
			table.insert(keyParts, view.featured.id)
		end
		for _, section in view.sections do
			table.insert(keyParts, "|" .. section.title)
			for _, product in section.products do
				table.insert(keyParts, product.id)
			end
		end
		local key = table.concat(keyParts, ",")
		if key ~= builtKey then
			builtKey = key
			build(view)
		end
		if view.featured then
			paint(cards[view.featured.id], view.featured)
		end
		for _, section in view.sections do
			for _, product in section.products do
				paint(cards[product.id], product)
			end
		end
	end

	-- The wallet, shown in the header.
	function self:SetCash(amount: number)
		wallet:Set(amount)
	end

	-- The board keeps its width in design pixels and takes as much height as the screen gives it.
	function self:ApplyLayout(viewport: Vector2, topInset: number)
		lastViewport, lastInset = viewport, topInset
		local availableW = viewport.X * CONFIG.VIEW_FRACTION
		local availableH = (viewport.Y - topInset) * CONFIG.VIEW_FRACTION
		targetScale = math.min(availableW / CONFIG.WIDTH, availableH / CONFIG.MIN_HEIGHT, CONFIG.MAX_SCALE)
		local height = math.clamp(availableH / targetScale, CONFIG.MIN_HEIGHT, CONFIG.MAX_HEIGHT)
		board.Size = UDim2.fromOffset(CONFIG.WIDTH, height)
		board.Position = UDim2.new(0.5, 0, 0.5, topInset / 2)
		if isOpen then
			boardScale.Scale = targetScale
		end
	end

	function self:Open()
		closeToken += 1
		isOpen = true
		gui.Enabled = true
		-- A ScreenGui that was disabled reports a stale size, so the board is measured on its own layer once shown.
		if gui.AbsoluteSize.X > 0 and gui.AbsoluteSize.Y > 0 then
			lastViewport = gui.AbsoluteSize
		end
		lastInset = GuiService:GetGuiInset().Y
		self:ApplyLayout(lastViewport, lastInset)
		boardScale.Scale = targetScale * (if Motion.isReduced() then 0.97 else MOTION.OPEN_FROM)
		Motion.tween(boardScale, CONFIG.OPEN, { Scale = targetScale })
		dim.BackgroundTransparency = 1
		Motion.tween(dim, MOTION.BackdropFade, { BackgroundTransparency = CONFIG.DIM })
		scroll.CanvasPosition = Vector2.zero
		local scales: { UIScale } = {}
		for _, id in order do
			table.insert(scales, cards[id].scale)
		end
		Motion.stagger(scales)
		UiSound.play("UiOpen")
	end

	function self:Close()
		if not isOpen then
			return
		end
		isOpen = false
		closeToken += 1
		local token = closeToken
		Motion.tween(dim, CONFIG.CLOSE, { BackgroundTransparency = 1 })
		Motion.tween(boardScale, CONFIG.CLOSE, { Scale = targetScale * MOTION.CLOSE_TO }).Completed:Once(function()
			if token == closeToken then
				gui.Enabled = false
			end
		end)
	end

	function self:IsOpen(): boolean
		return isOpen
	end

	-- A purchase went through: the card flashes white and bounces once.
	function self:Celebrate(id: string)
		local view = cards[id]
		if view == nil then
			return
		end
		view.flash.BackgroundTransparency = 0.25
		Motion.tween(view.flash, MOTION.Float, { BackgroundTransparency = 1 })
		Motion.bump(view.scale, 1.06)
	end

	function self:Refuse(id: string)
		local view = cards[id]
		if view then
			Motion.refuse(view.button.Frame, 0)
		end
	end

	function self:ButtonOf(id: string): TextButton?
		local view = cards[id]
		return if view then view.button.Frame else nil
	end

	function self:FirstFocus(): GuiObject?
		return firstFocus
	end

	function self:Destroy()
		closeToken += 1
		cardTrove:Clean()
		trove:Clean()
	end

	return self
end

return ShopScreen

