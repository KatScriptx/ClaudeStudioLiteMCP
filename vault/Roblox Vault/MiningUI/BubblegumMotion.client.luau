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
