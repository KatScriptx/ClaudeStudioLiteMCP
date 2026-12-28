--!strict
-- Harvest market. Product order, copy, availability and prices come from MarketLogic.
-- The screen only routes requests. The existing controller and server own fulfillment.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Shared.Util.Trove)
local UiTheme = require(ReplicatedStorage.Shared.Config.UiTheme)
local Bindings = require(script.Parent.Parent.Parent.Bindings)
local MarketLogic = require(script.Parent.Parent.Parent.Logic.MarketLogic)
local Button = require(script.Parent.Parent.Parent.Kit.Button)
local CurrencyPill = require(script.Parent.Parent.Parent.Kit.CurrencyPill)
local Motion = require(script.Parent.Parent.Parent.Kit.Motion)
local Style = require(script.Parent.Parent.Parent.Kit.Style)
local Toast = require(script.Parent.Parent.Parent.Kit.Toast)
local UiSound = require(script.Parent.Parent.Parent.Kit.UiSound)

local COLORS = UiTheme.Colors
local CONFIG = table.clone(UiTheme.Shop)
CONFIG.WIDTH = 700
CONFIG.PADDING = 16
CONFIG.GAP = 12
CONFIG.CARD_HEIGHT = 134
CONFIG.FEATURED_HEIGHT = 143
CONFIG.HEADER_HEIGHT = 65
CONFIG.CLOSE_SIZE = 46
CONFIG.SECTION_HEIGHT = 29
CONFIG.TAG_HEIGHT = 20
CONFIG.HOVER_SCALE = 1.014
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
	art: ImageLabel,
	artScale: UIScale,
	shine: UIGradient,
	slot: Frame,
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


local INK = Color3.fromHex("161527")
local WHITE = Color3.new(1,1,1)
local D = UDim2.fromOffset
local UV = Vector2.new
local FONT = Font.new("rbxasset://fonts/families/Montserrat.json",Enum.FontWeight.Heavy,Enum.FontStyle.Italic)
local SHEET = "rbxassetid://114025581242974"
local rects = {
 {0,8,309,304},{313,7,316,305},{630,30,312,279},{946,0,308,314},
 {2,332,307,286},{311,332,318,279},{632,363,306,222},{944,340,310,256},
 {3,630,305,310},{311,625,319,313},{633,635,303,303},{938,625,316,313},{4,951,1246,298}
}
local sprites: {[string]:number} = {FieldCourier=2,DoubleCash=3,MuleCart=4,FastWalk=5,TurboMachines=6,
 CashPackSmall=7,CashPackMedium=8,CashPackLarge=9,HarvestFair=10}
local colors = {
 {"fffcd0","ffb420","ff6622"},{"fff5b2","ffd24c","ff871e"},{"c9ff98","39d475","058b67"},
 {"b6faff","3bceff","1567d4"},{"ffdf99","ff7957","ce234b"},{"fbcaff","bc75fb","6530c6"},
 {"b2ffba","4ed785","078066"},{"fffab0","ffce2d","ee8c06"},{"ffe5a9","ff9a2e","f55317"},{"e2c9ff","b87afe","7741cd"}
}
local function gradient(parent: Instance, a:string,b:string,c:string,angle:number): UIGradient
 return Style.make("UIGradient",{Parent=parent,Rotation=angle,Color=ColorSequence.new({
  ColorSequenceKeypoint.new(0,Color3.fromHex(a)),ColorSequenceKeypoint.new(.55,Color3.fromHex(b)),ColorSequenceKeypoint.new(1,Color3.fromHex(c))})})
end
local function image(parent:Instance,n:string,i:number,x:number,y:number,w:number,h:number,z:number):ImageLabel
 local r=rects[i]
 local f=1024/1254
 return Style.make("ImageLabel",{Name=n,Parent=parent,Image=SHEET,BackgroundTransparency=1,
  ImageRectOffset=UV(math.round(r[1]*f),math.round(r[2]*f)),ImageRectSize=UV(math.floor(r[3]*f),math.floor(r[4]*f)),
  AnchorPoint=UV(.5,.5),Position=D(x,y),Size=D(w,h),ZIndex=z})
end
local function gleam(parent:Instance,radius:number):UIGradient
 local layer=Style.frame({Name="Sunlight",Parent=parent,Size=UDim2.fromScale(1,1),BackgroundColor3=WHITE,ZIndex=2})
 Style.corner(layer,UDim.new(0,radius))
 return Style.make("UIGradient",{Parent=layer,Rotation=20,Offset=UV(-1.4,0),Transparency=NumberSequence.new({
 NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.37,1),NumberSequenceKeypoint.new(.49,.68),
 NumberSequenceKeypoint.new(.53,.8),NumberSequenceKeypoint.new(.62,1),NumberSequenceKeypoint.new(1,1)})})
end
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
	local prefix = TEXT.SHOP_ROBUX .. " "
 if string.sub(product.action,1,#prefix)==prefix then
  return utf8.char(0xE002) .. " " .. string.sub(product.action,#prefix+1)
 end
 return product.action
end

local function inkLabel(props: { [string]: any }, size: number): TextLabel
	props.TextColor3 = props.TextColor3 or WHITE
 props.FontFace = FONT
	local label = Style.label(props)
	Style.fitText(label, size)
 Style.make('UIStroke',{Parent=label,Thickness=math.clamp(size*.083,1.25,2.8), Color=INK})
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

	
local board:Frame=Style.frame({Name="Board",Parent=gui,Active=true,AnchorPoint=UV(.5,.5),Position=UDim2.fromScale(.5,.5),Size=D(700,558)})
 local boardScale=Style.scale(board,"Layout")
 local body=Style.frame({Parent=board,Name="Body",BackgroundColor3=WHITE,Size=UDim2.fromScale(1,1)})
 Style.corner(body,UDim.new(0,12))
 Style.stroke(body,3,INK)
 gradient(body,"235241","103837","0c2430",78)
 local sprig=image(board,"Wheat",11,0,0,92,94,0)
 local flower=image(board,"Sunflower",12,0,0,93,93,0)
 local header=Style.frame({Name="Header",Parent=board,BackgroundColor3=WHITE,AnchorPoint=UV(.5,.5),Position=UDim2.new(.5,0,0,30),Size=UDim2.new(1,6,0,66),ZIndex=5})
 Style.corner(header,UDim.new(0,9))
 Style.stroke(header,3,INK)
 gradient(header,"fff592","ffbd23","f37610",90)
 local headerScale=Style.scale(header)
 local trim=Style.frame({Name="Awning",Parent=header,Position=D(4,52),Size=UDim2.new(1,-8,0,11),ClipsDescendants=true})
 for i=0,25 do
  local piece=Style.frame({Name="Stripe",Parent=trim,Size=UDim2.new(.04,1,1,0),Position=UDim2.fromScale(i*.04,0),BackgroundColor3=WHITE})
  if i%2==0 then gradient(piece,"ff7050","f73431","b31828",90) else gradient(piece,"fffef6","fff2cc","e3bb7d",90) end
 end
 local basket=image(header,"Basket",1,29,23,84,80,4)
 local basketScale=Style.scale(basket)
 local title=inkLabel({Name="Title",Parent=header,Text=string.upper(TEXT.SHOP_TITLE),TextXAlignment=Enum.TextXAlignment.Left,
  Position=D(77,1),Size=D(124,51),ZIndex=3},35)
 local titleScale=Style.scale(title)
 local close = Button.new({
		Parent = header,
		Name = "Close",
		Text = "",
		Icon = "Close",
		Variant = "Barn",
		Hint = Bindings.CloseMenu,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1,-11,0,27),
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
		Height = 36,
 Size=D(160,36),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1,-73,0,26),
	})
	wallet.Frame.ZIndex = 3
	trove:Add(wallet)
	
 local function tab(n:string,str:string,x:number): TextButton
  local t:TextButton=Style.make("TextButton",{Name=n,Text="",AutoButtonColor=false,Parent=header,Position=D(x,9),Size=D(116,35),BackgroundColor3=WHITE,ZIndex=3})
  Style.corner(t,UDim.new(0,7)) Style.stroke(t,2,INK)
  gradient(t,"69deb6","1c9973","09504e",90)
  inkLabel({Name="Text",Text=str,Size=UDim2.fromScale(1,1),Parent=t},15)
  return t
 end
 local passes=tab("Passes","Passes",202)
 local cash=tab("Packs","Cash & Boost",326)
 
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
		ScrollBarImageColor3 = Color3.fromHex('ffdf68'),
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
		Size = UDim2.fromOffset(UiTheme.Toast.WIDTH, UiTheme.Toast.HEIGHT * 3), ZIndex=10,
	})
	local toasts = Toast.new(toastRoot)

	
 local narrow=false
 local width=CONFIG.WIDTH
 local grids: {UIGridLayout}={}
 local blocks: {Frame}={}
 local function cellWidth():number
  local available=width-2*CONFIG.PADDING-CONFIG.SCROLL_BAR
  return if narrow then available else math.floor((available-CONFIG.GAP)/2)
 end
 local function activeTab()
  local lower=scroll.CanvasPosition.Y>math.max(10,(scroll.AbsoluteCanvasSize.Y-scroll.AbsoluteWindowSize.Y)*.48)
  for _,item in {passes,cash} do
   local active=(item==cash)==lower
   item.BackgroundColor3=if active then WHITE else Color3.fromHex("a0b2be")
   local edge=item:FindFirstChildOfClass("UIStroke")
   if edge then edge.Color=if active then Color3.fromHex("fffac0") else INK end
  end
 end
 activeTab()
 trove:Add(scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(activeTab))
 local function jump(index:number)
  local section=blocks[index]
  local pos=if section and index>1 then section.AbsolutePosition.Y-scroll.AbsolutePosition.Y+scroll.CanvasPosition.Y-3 else 0
  local maxY=math.max(0,scroll.AbsoluteCanvasSize.Y-scroll.AbsoluteWindowSize.Y)
  Motion.tween(scroll,{time=.32,style=Enum.EasingStyle.Quart,direction=Enum.EasingDirection.Out},{CanvasPosition=UV(0,math.clamp(pos,0,maxY))})
 end
 trove:Add(passes.Activated:Connect(function() jump(1) end))
 trove:Add(cash.Activated:Connect(function() jump(2) end))

local function makeCard(product: MarketLogic.Product,cardParent:Instance,featured:boolean,layoutOrder:number): CardView
  local i=sprites[product.style] or 2
  local palette=colors[i]
  local accent=Color3.fromHex(palette[2])
  local height=if featured then CONFIG.FEATURED_HEIGHT else CONFIG.CARD_HEIGHT
  local slot=cardTrove:Add(Style.frame({Name=product.id,Parent=cardParent,LayoutOrder=layoutOrder,Size=UDim2.new(1,0,0,height)}))
  local root=Style.frame({Name="Card",Parent=slot,Active=true,BackgroundColor3=WHITE,AnchorPoint=UV(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(1,1),ZIndex=2})
  Style.corner(root,UDim.new(0,9))
  local stroke=Style.stroke(root,2.3,INK)
  local scale=Style.scale(root)
  gradient(root,palette[1],palette[2],palette[3],64)
  if featured then
   local field=image(root,"Field",13,0,0,1,1,1)
   field.Position=UDim2.fromScale(.5,.5) field.Size=UDim2.fromScale(1,1)
   Style.corner(field,UDim.new(0,9))
   local tint=Style.frame({Parent=root,Name="Contrast",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromHex("402311")})
   Style.corner(tint,UDim.new(0,9))
   Style.make("UIGradient",{Parent=tint,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.37,.55),NumberSequenceKeypoint.new(1,.93)})})
  else
   local mark=image(root,"Watermark",11,0,0,135,119,1)
   mark.Position=UDim2.new(1,-62,.5,2) mark.ImageTransparency=.83
   mark.ImageColor3=WHITE
  end
  local shine=gleam(root,9)
  local art=image(root,"Artwork",i,if featured then 77 else 58,if featured then 73 else 66,if featured then 136 else 104,if featured then 131 else 98,3)
  local artScale=Style.scale(art)
  local tag=Style.frame({Name="Tag",Parent=root,BackgroundColor3=accent,AnchorPoint=UV(0,0),Position=if featured then D(156,11) else D(5,6),Size=D(92,20),Visible=false,ZIndex=5})
  Style.corner(tag,UDim.new(0,5)) Style.stroke(tag,1.5,INK)
  local tagLabel=inkLabel({Name="Text",Parent=tag,Size=UDim2.new(1,-6,1,0),Position=D(3,0)},13)
  local name=inkLabel({Name="ProductName",Parent=root,Text=product.name,Position=D(113,7),Size=UDim2.new(1,-123,0,31),TextXAlignment=Enum.TextXAlignment.Left,ZIndex=4},if featured then 32 else 23)
  local description=inkLabel({Name="Description",Parent=root,Text=product.description,TextWrapped=true,Position=D(113,35),Size=UDim2.new(1,-122,0,40),
   TextXAlignment=Enum.TextXAlignment.Left,ZIndex=4},if featured then 19 else 15)
  local button=Button.new({Parent=root,Name="Buy",Text=actionText(product),Variant=variantFor(product),TextSize=21,FitText=true,
   AnchorPoint=UV(1,1),Position=UDim2.new(1,-12,1,-10),Size=D(166,44),
   OnActivated=function() handlers.onBuy(product.id) end})
  cardTrove:Add(button)
  button.Frame.ZIndex=5
  local bodyPart=button.Frame:FindFirstChild("Body")
  if bodyPart then
   local face=bodyPart:FindFirstChild("Face")
   for _,node in bodyPart:GetDescendants() do
    if node:IsA("UICorner") then node.CornerRadius=UDim.new(0,7)
    elseif node:IsA("UIStroke") then node.Thickness=2.3 node.Color=INK end
   end
   if face then
    local skin=Style.frame({Parent=face,Name="Harvest",Size=UDim2.fromScale(1,1),BackgroundColor3=WHITE})
    Style.corner(skin,UDim.new(0,7))
    gradient(skin,"f1ff82","a1ef13","49c908",90)
    Style.frame({Parent=skin,Name="Glint",Position=D(4,2),Size=UDim2.new(1,-8,0,2),BackgroundColor3=WHITE,BackgroundTransparency=.16})
    for j=1,11 do
     local stud=Style.frame({Parent=skin,Name="Stud",Position=UDim2.new(j/12,-3,1,-12),Size=D(6,6),BackgroundColor3=WHITE,BackgroundTransparency=.84})
     gradient(stud,"ffffff","ffffff","267800",90)
    end
   end
  end
  local flash=Style.frame({Name="Flash",Parent=root,BackgroundColor3=WHITE,BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=6})
  Style.corner(flash,UDim.new(0,9))
  local view:CardView={root=root,scale=scale,stroke=stroke,button=button,name=name,description=description,tag=tag,tagLabel=tagLabel,
   flash=flash,accent=accent,featured=featured,lastAction="",lastState="",art=art,artScale=artScale,shine=shine,slot=slot}
  cardTrove:Add(root.MouseEnter:Connect(function()
   if not Motion.isReduced() then Motion.tween(scale,MOTION.Hover,{Scale=CONFIG.HOVER_SCALE}) end
   stroke.Color=Color3.fromHex("fff58e")
  end))
  cardTrove:Add(root.MouseLeave:Connect(function()
   Motion.tween(scale,MOTION.Release,{Scale=1}) stroke.Color=INK
  end))
  return view
 end
 local function arrange()
  for _,grid in grids do grid.CellSize=D(cellWidth(),CONFIG.CARD_HEIGHT) end
  passes.Visible=not narrow cash.Visible=not narrow
  title.Size=D(if narrow then 86 else 113,51)
  wallet.Frame.Size=D(if narrow then 134 else 160,36)
  sprig.Position=UDim2.new(1,-2,0,15)
  flower.Position=UDim2.new(0,-3,1,-49)
  sprig.Visible=not narrow flower.Visible=not narrow
  for _,v in cards do
   if v.featured then
    v.slot.Size=UDim2.new(1,0,0,if narrow then 195 else 143)
    v.name.Position=D(if narrow then 126 else 156,33)
    v.name.Size=UDim2.new(1,if narrow then -134 else -346,0,39)
    v.description.Position=D(if narrow then 126 else 156,74)
    v.description.Size=UDim2.new(1,if narrow then -136 else -347,0,52)
    v.tag.Position=D(if narrow then 126 else 156,10)
    v.art.Position=D(if narrow then 62 else 77,73)
    v.art.Size=if narrow then D(111,108) else D(136,131)
    v.button.Frame.Position=UDim2.new(1,-13,1,if narrow then -12 else -43)
    v.button.Frame.Size=if narrow then UDim2.new(1,-26,0,47) else D(163,54)
   end
  end
 end
-- Paints a card with its product's current state.
	local function paint(view: CardView, product: MarketLogic.Product)
		local action = actionText(product)
		local enabled=product.enabled and product.state~="Unavailable" and product.state~="Owned"
 view.button:SetEnabled(enabled)
 local skin=view.button.Frame:FindFirstChild("Harvest",true)
 if skin and skin:IsA("Frame") then skin.Visible=enabled and product.state=="Ready" end
 if action ~= view.lastAction or product.state ~= view.lastState then
			if view.lastAction ~= "" then
				view.button:Pop()
			end
			view.lastAction, view.lastState = action, product.state
			view.button:SetText(action)
			view.button:SetVariant(variantFor(product))
		end
		view.name.Text = product.name
		view.description.Text = product.description
		local tagText = if view.featured and product.tag ~= TEXT.SHOP_OWNED then TEXT.SHOP_FEATURED else product.tag
		view.tag.Visible = tagText ~= nil
		if tagText then
			view.tagLabel.Text = tagText
			view.tag.BackgroundColor3 = if tagText == TEXT.SHOP_OWNED then COLORS.Leaf else view.accent
			view.tag.Size = UDim2.fromOffset(math.clamp(#tagText * 8 + 12,80,98), CONFIG.TAG_HEIGHT)
		end
	end

	local function build(view: MarketLogic.ShopView)
		cardTrove:Clean()
		table.clear(cards) table.clear(blocks) table.clear(grids)
		table.clear(order)
		for _, child in scroll:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		firstFocus = nil

		local cellW = cellWidth()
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
				Text = if sectionIndex==2 then "CASH & BOOST" else string.upper(section.title),
				TextXAlignment = Enum.TextXAlignment.Center,
				Size = UDim2.new(1, 0, 0, CONFIG.SECTION_HEIGHT),
			}, 20)
			local gridFrame: Frame = Style.frame({
				Name = "Cards",
				Parent = block,
				LayoutOrder = 1,
				AutomaticSize = Enum.AutomaticSize.Y,
				Size = UDim2.fromScale(1, 0),
			})
			local grid:UIGridLayout=Style.make("UIGridLayout", {
				Parent = gridFrame,
				SortOrder = Enum.SortOrder.LayoutOrder,
				CellPadding = UDim2.fromOffset(CONFIG.GAP, CONFIG.GAP),
				CellSize = UDim2.fromOffset(cellW, CONFIG.CARD_HEIGHT),
			})
			table.insert(grids,grid) table.insert(blocks,block)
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
			build(view) arrange()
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

	
local startTime=0
 local RunService=game:GetService("RunService")
 local function pose(t:number)
  basket.Rotation=-9+math.sin(t*2.4)*4
  sprig.Rotation=14+math.sin(t*1.8)*6
  flower.Rotation=-14+math.sin(t*1.72)*8
  for j,id in order do
   local v=cards[id]
   local a=t*2.83+j*1.7
   v.art.Position=D(if v.featured then (if narrow then 62 else 77) else 58,(if v.featured then 73 else 66)+3.1*math.sin(a))
   v.art.Rotation=-5+math.sin(a*.89)*4
   v.shine.Offset=UV(-1.35+2.7*math.min(1,((t+j*.23)%4)/1.06),0)
  end
 end
 trove:Add(RunService.RenderStepped:Connect(function()
  if isOpen and not Motion.isReduced() then pose(os.clock()-startTime) end
 end))
 function self:ApplyLayout(viewport:Vector2,topInset:number)
  lastViewport,lastInset=viewport,topInset
  local w=math.max(1,viewport.X-22)
  local h=math.max(1,viewport.Y-topInset-48)
  narrow=w<575 and h>w*.89
  width=if narrow then 410 else CONFIG.WIDTH
  targetScale=math.min(w/width,h/(if narrow then 540 else 558),1.32)
  local height=if narrow then math.clamp(h/targetScale,540,855) else 558
  board.Size=D(width,height)
  board.Position=UDim2.new(.5,0,.5,topInset/2)
  arrange()
  if isOpen then boardScale.Scale=targetScale end
 end
function self:Open()
		closeToken += 1
		isOpen = true
		gui.Enabled = true
		-- A ScreenGui that was disabled reports a stale size, so the board is measured on its own layer once shown.
		local camera=workspace.CurrentCamera
  if camera and camera.ViewportSize.X>0 then lastViewport=camera.ViewportSize
  elseif gui.AbsoluteSize.X > 0 and gui.AbsoluteSize.Y > 0 then
			lastViewport = gui.AbsoluteSize
		end
		lastInset = GuiService:GetGuiInset().Y
		self:ApplyLayout(lastViewport, lastInset)
		boardScale.Scale = targetScale * (if Motion.isReduced() then 0.97 else MOTION.OPEN_FROM)
		Motion.tween(boardScale, CONFIG.OPEN, { Scale = targetScale })
		dim.BackgroundTransparency = 1
		Motion.tween(dim, MOTION.BackdropFade, { BackgroundTransparency = CONFIG.DIM })
		scroll.CanvasPosition = Vector2.zero
		startTime=os.clock()
  local token=closeToken
  task.delay(.31,function()
   if isOpen and closeToken==token and gui.AbsoluteSize.X>0 then
    self:ApplyLayout(gui.AbsoluteSize,GuiService:GetGuiInset().Y)
   end
  end)
  local function reveal(sc:UIScale,waitTime:number,from:number)
   if Motion.isReduced() then sc.Scale=1 return end
   sc.Scale=from
   task.delay(waitTime,function()
    if token==closeToken and isOpen and sc.Parent then
     Motion.tween(sc,{time=.36,style=Enum.EasingStyle.Back,direction=Enum.EasingDirection.Out},{Scale=1})
    end
   end)
  end
  reveal(headerScale,.025,.78)
  reveal(titleScale,.082,.2)
  reveal(basketScale,.116,.04)
  for j,id in order do
   local card=cards[id]
   local when=.07+math.min(j-1,5)*.064
   reveal(card.scale,when,.04)
   reveal(card.artScale,when+.092,.03)
  end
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
		Motion.bump(view.scale, 1.025)
  if not Motion.isReduced() then
   Motion.bump(view.artScale, 1.2)
   for i=1,12 do
    local angle=i*math.pi/6
    local dot=Style.frame({Parent=view.root,Name="HarvestSpark",Position=view.art.Position,
     BackgroundColor3=if i%2==0 then WHITE else Color3.fromHex("fff068"),
     AnchorPoint=UV(.5,.5),Rotation=45,Size=D(8,8),ZIndex=7})
    Motion.tween(dot,{time=.53,style=Enum.EasingStyle.Quad,direction=Enum.EasingDirection.Out},
     {Position=view.art.Position+D(math.cos(angle)*65,math.sin(angle)*54),Size=D(1,1),BackgroundTransparency=1})
    game:GetService("Debris"):AddItem(dot,.58)
   end
  end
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
		isOpen=false
 cardTrove:Clean()
 trove:Clean()
	end

	return self
end

return ShopScreen

