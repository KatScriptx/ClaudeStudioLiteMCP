-- Builds native editable objects. Existing shops are never overwritten by this file.
local StarterGui=game:GetService("StarterGui")
assert(not StarterGui:FindFirstChild("BubblegumShop"),"BubblegumShop already exists")
local V,D,C=Vector2.new,UDim2.fromOffset,Color3.fromHex
local function make(p,k,n,props)
 local o=Instance.new(k)
 o.Name=n
 for key,value in props or {} do o[key]=value end
 o.Parent=p
 return o
end
local function box(p,n,x,y,w,h,col,z,k)
 local o=make(p,k or "Frame",n,{AnchorPoint=V(.5,.5),Position=D(x,y),Size=D(w,h),BorderSizePixel=0,BackgroundColor3=C(col or "ffffff"),BackgroundTransparency=col and 0 or 1,ZIndex=z or 1})
 if o:IsA("TextButton") then o.Text="" o.AutoButtonColor=false end
 return o
end
local function round(o,r)
 make(o,"UICorner","Corner",{CornerRadius=UDim.new(0,r)})
end
local function edge(o,th,color)
 make(o,"UIStroke","Outline",{Thickness=th,Color=C(color or "260f39"),ApplyStrokeMode=o:IsA("TextLabel") and Enum.ApplyStrokeMode.Contextual or Enum.ApplyStrokeMode.Border})
end
local function grad(o,...)
 local keys={}
 local colors={...}
 for i,v in colors do keys[i]=ColorSequenceKeypoint.new((i-1)/(#colors-1),C(v)) end
 return make(o,"UIGradient","Tint",{Color=ColorSequence.new(keys),Rotation=90})
end
local function label(p,n,str,x,y,w,h,size,col,outline)
 local o=box(p,n,x,y,w,h,nil,6,"TextLabel")
 o.FontFace=Font.new("rbxasset://fonts/families/Montserrat.json",Enum.FontWeight.Heavy,Enum.FontStyle.Italic)
 o.Text=str o.TextSize=size o.TextColor3=C(col or "ffffff")
 edge(o,outline or math.max(1.6,size*.096),"210d31")
 return o
end
local rect={{41,5,242,331},{335,55,267,266},{621,80,315,218},{981,21,223,314},
 {14,367,303,261},{319,379,307,250},{647,335,271,301},{919,370,335,260},
 {2,649,315,275},{319,659,311,266},{634,669,295,253},{962,647,219,287},
 {9,948,306,302},{315,987,298,245},{615,942,286,306},{903,940,344,308}}
local function icon(p,n,id,x,y,w,h,rot,z)
 local o=box(p,n,x,y,w,h,nil,z or 4,"ImageLabel")
 local a=rect[id]
 local function unit(v) return math.round(v*1024/1254) end
 o.Image="rbxassetid://99572173525434"
 o.ImageRectOffset=V(unit(a[1]),unit(a[2]))
 o.ImageRectSize=V(unit(a[3]),unit(a[4]))
 o.ScaleType=Enum.ScaleType.Fit
 o.Rotation=rot or 0
 return o
end
local function scene(p,n,i,x,y,w,h)
 local o=box(p,n,x,y,w,h,({"ec549c","2974bb","fa7d30"})[i],2,"ImageLabel")
 o.Image="rbxassetid://107850951348851"
 o.ImageRectOffset=V(0,({2,344,685})[i])
 o.ImageRectSize=V(1024,336)
 round(o,12) edge(o,3)
 return o
end
local function rays(p,x,y,w)
 local o=box(p,"Sunburst",x,y,w,w,nil,2,"ImageLabel")
 o.Image="rbxassetid://14915609176" o.ImageTransparency=.29
 return o
end
local function shine(p,w)
 local g=box(p,"Reflection",w/2,4,w-14,4,"ffffff",3)
 round(g,2) g.BackgroundTransparency=.23
end
local palettes={
 Lime={"469008","f4ffab","b3ff2d","69de0c"},
 Gold={"c95905","fff5a8","ffcc27","ff8e06"},
 Berry={"a70732","ffb1a5","ff414d","eb0b36"},
 Aqua={"2461ac","a2faff","32daff","149dfd"}}
local function button(p,n,x,y,w,h,tint,caption,size)
 local a=palettes[tint or "Lime"]
 local b=box(p,n,x,y,w,h,a[1],8,"TextButton")
 round(b,10) edge(b,3)
 local f=box(b,"Face",w/2,(h-5)/2,w-2,h-5,"ffffff")
 round(f,9) grad(f,a[2],a[3],a[4])
 if w>80 then
  for i=1,math.floor((w-6)/18) do
   local dot=box(f,"Stud"..i,12+(i-1)*18,h-15,9,8,"ffffff",2)
   dot.BackgroundTransparency=.83 round(dot,2)
  end
 end
 shine(f,w-2)
 if caption then label(b,"TextFace",caption,w/2,h/2-3,w,h,size or 25) end
 return b
end
local function price(p,n,x,y,w,h,cost,tint)
 local b=button(p,n,x,y,w,h,tint)
 b:SetAttribute("Cost",cost)
 icon(b,"Gumball",2,w/2-32,h/2-2,33,33)
 label(b,"Price",tostring(cost),w/2+18,h/2-3,w-42,h,28)
 return b
end
local ui=make(nil,"ScreenGui","BubblegumShop",{ResetOnSpawn=false,DisplayOrder=10,ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
ui:SetAttribute("StartingGum",1250)
ui:SetAttribute("OpenOnSpawn",true)
ui:SetAttribute("ReducedMotion",false)
local dim=box(ui,"Backdrop",0,0,10,10,"ffffff")
dim.Position=UDim2.fromScale(.5,.5) dim.Size=UDim2.new(1,200,1,240)
dim.BackgroundTransparency=.23 dim.Active=true
grad(dim,"280b55","521a72","170f38")
local stage=box(ui,"Stage",0,0,720,550,nil,3)
stage.Position=UDim2.fromScale(.5,.5)
local vp=workspace.CurrentCamera.ViewportSize
make(stage,"UIScale","Fit",{Scale=math.min(vp.X/906,(vp.Y-100)/550,1.65)})
local props=box(stage,"CandyCloud",360,275,720,550)
for i,a in {{4,-3,126,130,188,-31},{3,721,462,146,109,23},{2,688,1,131,131,0},{2,37,528,108,108,0},{2,751,134,54,54,0},{2,-36,360,67,67,0},{2,85,-17,44,44,0},{2,784,78,27,27,0},{2,-51,307,29,29,0},{2,670,553,49,49,0},{3,540,4,102,72,-32}} do
 icon(props,"Candy"..i,table.unpack(a))
end
local panel=box(stage,"Window",360,275,720,550,"ffffff",3)
round(panel,22) edge(panel,5,"1d0a31")
grad(panel,"fa7aca","d23695","741b79")
local body=box(panel,"Body",360,301,704,481,"ffffff")
round(body,16) edge(body,2,"ff9ee7") grad(body,"962176","65155f","421552")
local head=box(panel,"Header",360,35,720,70,"ffffff",5)
round(head,16) edge(head,4) grad(head,"ffb0e3","ff50b4","f8228d","bc1075")
local stripes=box(head,"CandyStripes",360,35,704,60)
stripes.ClipsDescendants=true
for i=1,18 do
 local s=box(stripes,"Stripe"..i,i*43-30,30,19,96,"ffffff")
 s.Rotation=30 s.BackgroundTransparency=.89
end
shine(head,720)
icon(head,"Basket",13,22,31,105,105,-13,7)
local title=label(head,"Title","BUBBLEGUM SHOP",254,34,358,62,36,nil,3.6)
grad(title,"ffffff","fffafa","ffdf79")
local cash=box(head,"Wallet",550,35,183,45,"45134b",5)
round(cash,12) edge(cash,3)
icon(cash,"Token",2,9,22,58,58)
label(cash,"Balance","1,250",87,22,101,42,26)
button(cash,"Refill",161,22,42,42,"Lime","+",36)
button(head,"Close",679,35,53,51,"Berry","X",33)
local hero=scene(panel,"Dispenser",1,360,208,680,239)
local machine=box(hero,"Machine",100,119,190,228,nil,4)
rays(machine,95,114,259)
icon(machine,"Art",1,95,114,181,228,-9)
local offer=box(hero,"Offer",430,119,480,238,nil,5)
local headline=label(offer,"Headline","GUMBALL PETS",240,27,470,48,34,nil,3.3)
grad(headline,"fffffa","ffed7a","ffb11d")
local names={"Mint Kitty","Soda Pup","Candy Bun","Taffy Bat","King Fizz"}
local odds={45,30,15,8,2}
local lucky={35,25,20,15,5}
for i,a in {{"aafffb","18c995"},{"bfefff","2790ff"},{"ffcee9","ff529b"},{"efb8ff","962fff"},{"fffeb7","ff960b"}} do
 local t=box(offer,"Pet"..i,52+(i-1)*94,98,86,90,"ffffff",3)
 t:SetAttribute("PetName",names[i]) t:SetAttribute("Odds",odds[i]) t:SetAttribute("LuckyOdds",lucky[i])
 round(t,10) edge(t,2.6) grad(t,a[1],a[2])
 icon(t,"Portrait",4+i,43,36,78,69,0)
 label(t,"Chance",odds[i].."%",43,79,86,28,20)
end
for i,n in {1,3,5} do
 local b=price(offer,"Spin"..n,84+(i-1)*156,193,144,54,({100,275,425})[i],i==3 and "Gold" or "Lime")
 b:SetAttribute("Count",n)
 label(b,"Quantity",n==1 and "1 SPIN" or n.." SPINS",72,0,140,26,19)
end
local divider=box(panel,"Divider",360,355,680,51,nil,3)
for i,x in {125,555} do
 local s=box(divider,"Rule"..i,x,26,236,3,"ff94d8")
 round(s,2) s.BackgroundTransparency=.48
 icon(divider,"Sweet"..i,3,i==1 and 259 or 421,26,35,26,i==1 and -6 or 19)
end
label(divider,"Heading","BOOSTS",340,25,134,42,26)
for i,a in {{"Lucky","LUCKY SPIN","Better odds for\nrare pets!",12,550},{"Double","DOUBLE GUM","Get twice as much\nfrom refills!",10,750}} do
 local card=scene(panel,a[1],i+1,186+(i-1)*348,455,332,150)
 local shade=box(card,"Shade",166,75,332,150,i==1 and "120a53" or "6a0e32")
 round(shade,12)
 make(shade,"UIGradient","Falloff",{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.52,.41),NumberSequenceKeypoint.new(1,.17)})})
 rays(card,69,76,163)
 icon(card,"Item",a[4],68,74,131,129,i==1 and -15 or 10)
 local heading=label(card,"Heading",a[2],225,24,214,40,25)
 grad(heading,"ffffef","fff389","ffc132")
 label(card,"Benefit",a[3],225,66,210,52,18)
 price(card,"Buy",226,118,172,45,a[5],"Lime")
end
local launch=box(ui,"Launch",0,0,98,112,nil,2,"TextButton")
launch.Position=UDim2.new(0,62,.5,0) launch.Visible=false
icon(launch,"Basket",13,49,45,92,92,-9)
label(launch,"Caption","SHOP",49,91,98,35,25,"ffec94")

-- Secondary panels have the same coordinate system as the shop.
local veil=box(ui,"Curtain",0,0,1,1,"18052f",10)
veil.Size=UDim2.new(1,200,1,240) veil.Position=UDim2.fromScale(.5,.5)
veil.BackgroundTransparency=.14 veil.Visible=false veil.Active=true
local modal=box(ui,"Overlay",0,0,720,550,nil,11)
modal.Position=UDim2.fromScale(.5,.5) modal.Visible=false
make(modal,"UIScale","Fit")
local refill=box(modal,"Refills",360,275,638,323,"ffffff")
round(refill,23) edge(refill,5) grad(refill,"ff69be","be2183","50175f")
label(refill,"Heading","GUM REFILLS",319,41,440,55,38,"fff4a6")
button(refill,"Back",597,41,51,49,"Berry","X",32)
for i,n in {250,500,1250} do
 local card=scene(refill,"Pack"..i,i,117+(i-1)*202,191,186,226)
 card.ImageRectOffset+=V(90,0) card.ImageRectSize=V(302,336)
 card:SetAttribute("Amount",n)
 rays(card,93,90,181)
 icon(card,"Pack",13+i,93,82,141,127,-6)
 label(card,"Amount","+"..n,93,149,180,44,31)
 button(card,"Claim",93,194,160,45,"Lime","FREE",23)
end
refill.Visible=false
local roll=box(modal,"Rewards",360,275,720,550)
label(roll,"Heading","YOU GOT",360,98,670,88,50,"fff39b",4)
for i=1,5 do
 local slot=box(roll,"Slot"..i,360,275,130,206)
 rays(slot,65,80,184)
 icon(slot,"Bubble",2,65,80,125,125)
 icon(slot,"Prize",5,65,80,126,124)
 label(slot,"PetName","Mint Kitty",65,160,154,36,21)
 label(slot,"Total","Owned 1",65,188,150,32,17,"ffd67a")
 slot.Visible=false
end
button(roll,"Collect",360,458,236,63,"Lime","COLLECT",31)
roll.Visible=false
local notice=box(modal,"Shortfall",360,275,510,236,"ffffff")
round(notice,21) edge(notice,4) grad(notice,"bc348c","541450")
label(notice,"Heading","NEED MORE GUM",255,51,480,68,38,"ffed8b")
label(notice,"Detail","You're 50 gumballs short.",255,107,480,50,25)
button(notice,"Back",134,178,185,58,"Aqua","BACK",25)
button(notice,"Refill",365,178,222,58,"Lime","REFILL",25)
notice.Visible=false
local fx=box(ui,"Sparkles",0,0,1,1,nil,14)
fx.Size=UDim2.fromScale(1,1) fx.Position=UDim2.fromScale(.5,.5)
local sounds=make(ui,"Folder","Sounds")
for _,a in {{"Tick",0,.21,.22},{"Press",.26,.49,.36},{"Open",.50,1.33,.45},{"Close",1.38,1.8,.4},{"Low",1.91,2.32,.5},{"Roll",2.4,3.16,.48},{"Reveal",3.2,4.19,.49},{"Refill",4.21,4.96,.42},{"Pop",4.98,5.33,.42}} do
 make(sounds,"Sound",a[1],{SoundId="rbxassetid://106470232934488",PlaybackRegionsEnabled=true,PlaybackRegion=NumberRange.new(a[2],a[3]),Volume=a[4]})
end
-- Controller source
make(ui,"LocalScript","BubblegumMotion",{Source=[====[
-- Local shop preview. Gum, boosts and pet counts last for this play session.
local ui=script.Parent
local TS=game:GetService("TweenService")
local Run=game:GetService("RunService")
local Gui=game:GetService("GuiService")
local D,V=UDim2.fromOffset,Vector2.new
local stage,modal,veil=ui.Stage,ui.Overlay,ui.Curtain
local window,props=stage.Window,stage.CandyCloud
local head,hero=window.Header,window.Dispenser
local wallet,offer=head.Wallet,hero.Offer
local refill,roll,notice=modal.Refills,modal.Rewards,modal.Shortfall
local state="closed"
local balance=ui:GetAttribute("StartingGum")
local owned,boosts={},{}
local rng=Random.new()
local reduced=ui:GetAttribute("ReducedMotion")
pcall(function() reduced=reduced or Gui.ReducedMotionEnabled end)
local function sound(name,speed)
 local s=ui.Sounds[name]
 if not s.IsLoaded then return end
 s:Stop()
 s.PlaybackSpeed=speed or 1
 s.TimePosition=s.PlaybackRegion.Min
 s:Play()
end
local function tween(o,d,values,ease,direction)
 local t=TS:Create(o,TweenInfo.new(reduced and .02 or d,ease or Enum.EasingStyle.Quart,direction or Enum.EasingDirection.Out),values)
 t:Play()
 return t
end
local function zoom(o)
 local s=o:FindFirstChild("Motion")
 if not s then s=Instance.new("UIScale") s.Name="Motion" s.Parent=o end
 return s
end
local function formatAmount(amount)
 local a=string.format("%d",amount)
 return (a:reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,",""))
end
local function fitText(o,width)
 o.TextScaled=true
 local constraint=Instance.new("UITextSizeConstraint")
 constraint.MaxTextSize=o.TextSize constraint.MinTextSize=10 constraint.Parent=o
 o.Size=D(width,o.Size.Y.Offset)
end
fitText(wallet.Balance,90)
wallet.Balance.Text=formatAmount(balance)
local function pulse(o,factor)
 local s=zoom(o)
 s.Scale=reduced and 1 or factor
 tween(s,.3,{Scale=1},Enum.EasingStyle.Back)
end
local function updateBalance(delta)
 balance+=delta
 wallet.Balance.Text=formatAmount(balance)
 pulse(wallet.Balance,1.18)
end

-- Save base poses so idle movement and repeated openings never accumulate offsets.
local poses={}
for _,o in ui:GetDescendants() do
 if o:IsA("GuiObject") then
  poses[o]={pos=o.Position,size=o.Size,angle=o.Rotation}
 end
end
local short=false
local batch=1
local function arrangeRewards()
 local stacked=short and batch==5
 local factor=short and (batch==1 and 1.4 or 1.28) or 1
 zoom(roll).Scale=factor
 roll.Heading.Position=D(360,stacked and 3 or 98)
 roll.Collect.Position=D(360,stacked and 552 or 458)
 for i=1,batch do
  local slot=roll["Slot"..i]
  if stacked then
   slot.Position=i<=3 and D(360+(i-2)*168,151) or D(360+(i-4.5)*168,374)
   zoom(slot).Scale=1.04
  else
   slot.Position=D(360+(i-(batch+1)/2)*(batch==5 and 141 or short and 174 or 212),260)
   zoom(slot).Scale=batch==5 and .96 or batch==3 and (short and 1.1 or 1.26) or 1.46
  end
 end
end
local function place(o,x,y,w,h)
 o.Position=short and D(x,y) or poses[o].pos
 o.Size=short and D(w,h) or poses[o].size
end
local function layout()
 local v=ui.AbsoluteSize
 if math.min(v.X,v.Y)<1 then return end
 short=v.X/v.Y<.87
 local fit=short and math.min(v.X/548,v.Y/904) or math.min(v.X/906,v.Y/(v.Y<440 and 594 or 632))
 stage.Fit.Scale=math.min(fit,2.35)
 modal.Fit.Scale=math.min(v.X/744,v.Y/580,2.35)
 place(stage,0,0,500,846)
 stage.Position=UDim2.fromScale(.5,.5)
 place(window,250,423,500,846)
 place(window.Body,250,440,486,793)
 place(head,250,24,720,70)
 zoom(head).Scale=short and 500/720 or 1
 place(hero,250,267,472,410)
 hero.ImageRectOffset=short and V(95,2) or V(0,2)
 hero.ImageRectSize=short and V(400,336) or V(1024,336)
 place(hero.Machine,236,93,190,228)
 zoom(hero.Machine).Scale=short and .79 or 1
 place(offer,236,295,480,238)
 zoom(offer).Scale=short and .95 or 1
 place(window.Divider,250,495,680,51)
 zoom(window.Divider).Scale=short and .67 or 1
 for i,card in {window.Lucky,window.Double} do
  place(card,250,591+(i-1)*163,472,150)
  place(card.Shade,236,75,472,150)
  place(card.Item,103,74,148,141)
  place(card.Sunburst,103,76,192,192)
  place(card.Heading,318,24,260,40)
  place(card.Benefit,318,66,240,52)
  place(card.Buy,318,118,172,45)
 end
 props.Visible=not short
 arrangeRewards()
 zoom(notice).Scale=short and 1.28 or 1
 zoom(refill).Scale=short and 1.09 or 1
 zoom(ui.Launch).Scale=math.clamp(v.Y/710,.66,1.25)
 ui.Launch.Position=UDim2.new(0,65*zoom(ui.Launch).Scale,.5,0)
end
ui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

local tickTime=0
local function bind(b,fn)
 -- Extend touch targets into the surrounding gap without moving the art.
 if b==wallet.Refill or b==head.Close or b==refill.Back then
  local pad=Instance.new("TextButton")
  pad.Name="TouchArea" pad.BackgroundTransparency=1 pad.Text=""
  pad.AnchorPoint=V(.5,.5) pad.Position=UDim2.fromScale(.5,.5)
  pad.Size=UDim2.new(1,14,1,19) pad.Selectable=false pad.ZIndex=20
  pad.Parent=b
  pad.Activated:Connect(fn)
  pad.MouseButton1Down:Connect(function() tween(zoom(b),.07,{Scale=.91}) end)
  pad.MouseButton1Up:Connect(function() tween(zoom(b),.17,{Scale=1},Enum.EasingStyle.Back) end)
 end
 local over=false
 local s=zoom(b)
 local base=s.Scale
 local function resize(k,d)
  local target=b==ui.Launch and math.clamp(ui.AbsoluteSize.Y/710,.66,1.25) or base
  tween(s,d,{Scale=target*(reduced and 1 or k)},Enum.EasingStyle.Back)
 end
 b.MouseEnter:Connect(function()
  over=true
  resize(1.045,.15)
  if os.clock()-tickTime>.1 and state~="opening" then tickTime=os.clock() sound("Tick") end
 end)
 b.MouseLeave:Connect(function() over=false resize(1,.15) end)
 b.MouseButton1Down:Connect(function() resize(.91,.07) end)
 b.MouseButton1Up:Connect(function() resize(over and 1.045 or 1,.2) end)
 b.Activated:Connect(function()
  resize(1,.18)
  fn()
 end)
end
local function enter(o,delayTime,duration,y,angle,k)
 local s=zoom(o)
 local base=s.Scale
 o.Visible=false
 task.delay(reduced and 0 or delayTime,function()
  local pos,rotation=o.Position,o.Rotation
  o.Visible=true
  if reduced then return end
  o.Position=pos+D(0,y)
  o.Rotation=rotation+angle
  s.Scale=base*k
  tween(o,duration,{Position=pos,Rotation=rotation},Enum.EasingStyle.Back)
  tween(s,duration,{Scale=base},Enum.EasingStyle.Back)
 end)
end
local function particles(source,n,to)
 if reduced then return end
 local origin=source.AbsolutePosition+source.AbsoluteSize*.5-ui.Sparkles.AbsolutePosition
 local target=to and to.AbsolutePosition+to.AbsoluteSize*.5-ui.Sparkles.AbsolutePosition
 local r=stage.Fit.Scale
 for i=1,n do
  local dot=wallet.Token:Clone()
  local a=i*math.pi*2/n
  local offset=V(math.cos(a),math.sin(a))*rng:NextNumber(65,141)*r
  local size=r*rng:NextInteger(11,26)
  dot.Position=D(origin.X,origin.Y) dot.Size=D(size,size)
  dot.Parent=ui.Sparkles
  local endPoint=origin+offset
  tween(dot,.24,{Position=D(endPoint.X,endPoint.Y)})
  task.delay(.15+i*.016,function()
   local goal={Size=D(1,1),ImageTransparency=.85}
   if target then goal.Position=D(target.X,target.Y) end
   tween(dot,.32,goal,Enum.EasingStyle.Quad,Enum.EasingDirection.In)
   task.delay(.34,function() dot:Destroy() end)
  end)
 end
end
local touchBefore
local function restoreTouch()
 if touchBefore~=nil then Gui.TouchControlsEnabled=touchBefore touchBefore=nil end
end
ui.Destroying:Connect(restoreTouch)
local function open()
 if state~="closed" then return end
 state="opening"
 touchBefore=Gui.TouchControlsEnabled
 Gui.TouchControlsEnabled=false
 ui.Launch.Visible=false ui.Backdrop.Visible=true
 ui.Backdrop.BackgroundTransparency=1
 tween(ui.Backdrop,.34,{BackgroundTransparency=.23})
 stage.Visible=true
 sound("Open")
 layout()
 enter(window,0,.42,-60,0,.16)
 enter(head,.09,.32,-24,-3,.69)
 enter(head.Basket,.18,.38,-29,-38,.05)
 enter(head.Close,.23,.36,-5,100,.08)
 for i,o in props:GetChildren() do enter(o,.11+i*.024,.4,40,-29,.1) end
 enter(hero,.22,.33,-18,0,.64)
 enter(hero.Machine,.32,.42,21,-25,.04)
 enter(offer.Headline,.37,.28,-11,0,.3)
 for i=1,5 do enter(offer["Pet"..i],.38+i*.052,.26,15,12,.02) end
 for i,n in {1,3,5} do enter(offer["Spin"..n],.63+i*.045,.28,18,0,.08) end
 enter(window.Divider,.71,.28,10,0,.58)
 for i,card in {window.Lucky,window.Double} do
  enter(card,.71+i*.08,.32,34,-3,.26)
  enter(card.Item,.75+i*.08,.3,0,-26,.1)
  enter(card.Buy,.83+i*.08,.24,14,0,.11)
 end
 task.wait(reduced and .04 or 1.24)
 state="shop"
end
local function close()
 if state~="shop" then return end
 restoreTouch()
 state="closing" sound("Close")
 tween(zoom(window.Double),.15,{Scale=.05})
 tween(zoom(window.Lucky),.19,{Scale=.05})
 for _,o in props:GetChildren() do tween(zoom(o),.21,{Scale=.01}) end
 task.wait(reduced and .03 or .11)
 tween(zoom(window),.25,{Scale=.02},Enum.EasingStyle.Back,Enum.EasingDirection.In)
 tween(ui.Backdrop,.3,{BackgroundTransparency=1})
 task.wait(reduced and .03 or .31)
 stage.Visible=false ui.Backdrop.Visible=false
 zoom(window).Scale=1 zoom(window.Double).Scale=1 zoom(window.Lucky).Scale=1
 for _,o in props:GetChildren() do zoom(o).Scale=1 end
 ui.Launch.Visible=true
 layout()
 state="closed"
end
bind(head.Close,close)
bind(ui.Launch,open)

local function show(o,mode)
 layout()
 state=mode
 for _,v in {roll,notice,refill} do v.Visible=v==o end
 veil.Visible=true modal.Visible=true
 veil.BackgroundTransparency=.48
 tween(veil,.19,{BackgroundTransparency=.15})
 local scale=zoom(o)
 local resting=scale.Scale
 if not reduced then scale.Scale=.65 tween(scale,.29,{Scale=resting},Enum.EasingStyle.Back) end
end
local function back()
 modal.Visible=false veil.Visible=false state="shop" sound("Press")
end
local function refills()
 if state~="shop" and state~="short" then return end
 sound("Pop")
 show(refill,"refill")
 for i=1,3 do
  local card=refill["Pack"..i]
  card.Amount.Text="+"..formatAmount(card:GetAttribute("Amount")*(boosts.Double and 2 or 1))
  pulse(card,.36+i*.15)
 end
end
bind(wallet.Refill,refills)
bind(notice.Refill,refills)
bind(notice.Back,function() if state=="short" then back() end end)
bind(refill.Back,function() if state=="refill" then back() end end)
for i=1,3 do
 local card=refill["Pack"..i]
 bind(card.Claim,function()
  if state~="refill" then return end
  state="credit"
  local delta=card:GetAttribute("Amount")*(boosts.Double and 2 or 1)
  sound("Refill")
  particles(card.Pack,14,wallet.Token)
  task.wait(reduced and .03 or .26)
  modal.Visible=false veil.Visible=false
  task.wait(reduced and .03 or .33)
  updateBalance(delta)
  pulse(wallet.Token,1.36)
  state="shop"
 end)
end
local function spend(b)
 if state~="shop" then return false end
 local cost=b:GetAttribute("Cost")
 if balance<cost then
  sound("Low")
  notice.Detail.Text="You need "..formatAmount(cost-balance).." more gumballs."
  show(notice,"short")
  return false
 end
 updateBalance(-cost)
 return true
end
for _,card in {window.Lucky,window.Double} do
 bind(card.Buy,function()
  if boosts[card.Name] or not spend(card.Buy) then return end
  state="boost"
  boosts[card.Name]=true
  sound("Reveal")
  pulse(card.Item,1.32) particles(card.Item,11)
  card.Buy.Gumball.Visible=false
  card.Buy.Price.Position=D(86,20)
  card.Buy.Price.Size=D(164,42)
  card.Buy.Price.Text="ACTIVE"
  card.Buy.Price.TextSize=22
  card.Buy.Face.Tint.Color=ColorSequence.new(Color3.fromHex("affffc"),Color3.fromHex("2fc6ee"))
  card.Buy.Interactable=false
  if card==window.Lucky then
   for i=1,5 do
    local p=offer["Pet"..i]
    p.Chance.Text=p:GetAttribute("LuckyOdds").."%"
    pulse(p.Chance,1.34)
   end
  end
  task.wait(reduced and .03 or .42)
  state="shop"
 end)
end
local function draw()
 local key=boosts.Lucky and "LuckyOdds" or "Odds"
 local rollValue=rng:NextInteger(1,100)
 for i=1,5 do
  local p=offer["Pet"..i]
  rollValue-=p:GetAttribute(key)
  if rollValue<=0 then return p end
 end
 return offer.Pet5
end
local function spin(b)
 if not spend(b) then return end
 state="rolling"
 local count=b:GetAttribute("Count")
 batch=count
 sound("Roll")
 pulse(hero.Machine.Art,1.18)
 task.wait(reduced and .03 or .22)
 roll.Heading.Text="POPPING..."
 roll.Collect.Visible=false
 show(roll,"rolling")
 local slots={}
 for i=1,5 do
  local slot=roll["Slot"..i]
  slot.Visible=i<=count
  if slot.Visible then
   slots[i]=slot
   slot.Prize.Visible=false slot.PetName.Visible=false slot.Total.Visible=false
   slot.Bubble.Visible=true slot.Sunburst.Visible=false
   pulse(slot.Bubble,.05)
  end
 end
 if not reduced then
  task.wait(.32)
  for _,slot in slots do tween(zoom(slot.Bubble),.31,{Scale=1.21},Enum.EasingStyle.Sine,Enum.EasingDirection.In) end
  task.wait(.32)
 end
 roll.Heading.Text=count==1 and "YOUR PET!" or "YOUR PETS!"
 pulse(roll.Heading,.58) sound("Reveal")
 for i,slot in slots do
  local p=draw()
  local name=p:GetAttribute("PetName")
  owned[name]=(owned[name] or 0)+1
  slot.Prize.ImageRectOffset=p.Portrait.ImageRectOffset
  slot.Prize.ImageRectSize=p.Portrait.ImageRectSize
  slot.PetName.Text=name
  slot.Total.Text="Owned  "..owned[name]
  slot.Bubble.Visible=false
  slot.Prize.Visible=true slot.Sunburst.Visible=true
  slot.PetName.Visible=true slot.Total.Visible=true
  pulse(slot.Prize,.06) pulse(slot.PetName,.5)
  particles(slot.Prize,count==1 and 16 or 6)
  task.wait(reduced and .01 or .087)
 end
 for _,slot in slots do slot.Total.Text="Owned  "..owned[slot.PetName.Text] end
 task.wait(reduced and .02 or .26)
 roll.Collect.Visible=true
 pulse(roll.Collect,.21)
 state="collect"
end
for _,n in {1,3,5} do
 local b=offer["Spin"..n]
 bind(b,function() spin(b) end)
end
bind(roll.Collect,function()
 if state~="collect" then return end
 state="return"
 sound("Pop")
 tween(zoom(roll),.19,{Scale=.32})
 tween(veil,.19,{BackgroundTransparency=1})
 task.wait(reduced and .03 or .2)
 modal.Visible=false veil.Visible=false state="shop"
end)
local floats={hero.Machine.Art,window.Lucky.Item,window.Double.Item}
for i=1,5 do table.insert(floats,offer["Pet"..i].Portrait) end
for _,o in props:GetChildren() do table.insert(floats,o) end
local bursts={hero.Machine.Sunburst,window.Lucky.Sunburst,window.Double.Sunburst}
for i=1,5 do table.insert(bursts,roll["Slot"..i].Sunburst) end
if not reduced then
 Run.RenderStepped:Connect(function()
  if state=="closed" or state=="opening" or state=="closing" then return end
  local t=os.clock()
  for i,o in floats do
   if short and o.Parent==props then continue end
   local phase=t*(1.7+i%4*.27)+i*2.19
   local base=poses[o]
   local origin=short and o.Name=="Item" and D(103,74) or base.pos
   o.Position=origin+D(0,math.sin(phase)*(o.Name=="Portrait" and 1.75 or i>8 and 5 or 3))
   o.Rotation=base.angle+math.cos(phase*.83)*3.5
  end
  for _,o in bursts do if o.Parent.Visible then o.Rotation=(t*19)%360 end end
 end)
end
stage.Visible=false ui.Backdrop.Visible=false
ui.Launch.Visible=true
if ui:GetAttribute("OpenOnSpawn") then open() end
]====]})
ui:SetAttribute("BubblegumBuild",true)
ui.Parent=StarterGui
