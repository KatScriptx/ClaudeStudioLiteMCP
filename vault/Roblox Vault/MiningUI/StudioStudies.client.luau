local ui=script.Parent
local canvas=ui.Canvas
local mining=ui.Parent:WaitForChild("DeepMine")
local TS=game:GetService("TweenService")
local input=game:GetService("UserInputService")
local D=UDim2.fromOffset
local pages={canvas.SurfShop,canvas.RoyalShop,canvas.Rebirth}
local surf,shop,rebirth=unpack(pages)
local unlock=canvas.Unlock
local preview=canvas.Preview
local blur=Instance.new("BlurEffect") blur.Name="StudiesBlur" blur.Size=0 blur.Parent=workspace.CurrentCamera
local function fit()
 local s=ui.AbsoluteSize canvas.Fit.Scale=math.min(s.X/960,s.Y/540)
end
ui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit) fit()
local function tween(a,d,props,e)
 local t=TS:Create(a,TweenInfo.new(d,e or Enum.EasingStyle.Quart,Enum.EasingDirection.Out),props)
 t:Play() return t
end
local function scale(o)
 local sc=o:FindFirstChildOfClass("UIScale")
 if not sc then sc=Instance.new("UIScale") sc.Parent=o end
 return sc
end
local function cue(i)
 local a=ui["Cue"..i] a:Stop() a.TimePosition=a.PlaybackRegion.Min a:Play()
end
local function copyArt(src,dest)
 dest.Image=src.Image dest.ImageRectOffset=src.ImageRectOffset dest.ImageRectSize=src.ImageRectSize
end
local base={}
local function remember(o)
 base[o]={pos=o.Position,rot=o.Rotation}
end
for _,p in ipairs(pages) do remember(p) end
for _,o in ipairs(canvas:GetDescendants()) do
 if o:IsA("GuiObject") and o:GetAttribute("Order") then remember(o) end
 if o:IsA("TextButton") and o.Name~="Cover" then
 local sc=scale(o)
 o.MouseEnter:Connect(function() cue(1) if o:GetAttribute("Preview") then tween(o,.17,{Rotation=-2}) end tween(sc,.12,{Scale=1.085}) end)
 o.MouseLeave:Connect(function() if o:GetAttribute("Preview") then tween(o,.18,{Rotation=0}) end tween(sc,.13,{Scale=1}) end)
 o.MouseButton1Down:Connect(function() tween(sc,.07,{Scale=.91}) end)
 o.MouseButton1Up:Connect(function() tween(sc,.16,{Scale=1},Enum.EasingStyle.Back) end)
 end
end
local page,epoch,overlay=0,0,0
local float
local function dismiss()
 overlay+=1 unlock.Visible=false preview.Visible=false ui.Charge:Stop()
 if float then float:Cancel() float=nil end
end
local function notice(msg,success)
 local t=canvas.Notice t.Text=msg t.TextColor3=Color3.fromHex(success and "baff42" or "ffffff")
 t.Visible=true t.Position=D(130,8) tween(t,.22,{Position=D(130,38)},Enum.EasingStyle.Back)
 local id=os.clock() t:SetAttribute("Time",id)
 task.delay(1.8,function() if t:GetAttribute("Time")==id then t.Visible=false end end)
end
local Run=game:GetService("RunService")
local pose={}
for _,o in canvas:GetDescendants() do
 if o:IsA("GuiObject") then pose[o]={p=o.Position,r=o.Rotation,s=o.Size} end
end
local function unit(x) return math.clamp(x,0,1) end
local function smooth(x) x=unit(x) return x*x*(3-2*x) end
local function out(x) return 1-(1-unit(x))^4 end
local function pop(x) x=unit(x)-1 return 1+2.25*x^3+1.25*x^2 end
local sin=math.sin
local function enter(o,t,d,x,y,rot,k,curve)
 local v=pose[o] local u=(curve or pop)(t/d)
 o.Visible=t>=0
 o.Position=v.p+D(x*(1-u),y*(1-u))
 o.Rotation=v.r+rot*(1-u)
 if k then scale(o).Scale=math.max(.001,k+(1-k)*u) end
end
local function sheen(o,t,cycle)
 local a=t%cycle
 o.Sheen.Beam.Offset=Vector2.new(-1.4+2.8*unit(a/1.12),0)
end
local boards={surf.BoardRail.Molten,surf.BoardRail.Shark,surf.BoardRail.Kraken,surf.BoardRail.Thunder}
local props={surf.Wave,surf.TropicalDrink,surf.Shell,surf.Ring}
local boosts={}
for i,o in boards do boosts[i]=tonumber(o.Boost.Text:match("%d+")) or 250 end
local function surfMotion(t,prev)
 local h=surf.Header
 if prev<.58 then
 enter(surf,t,.32,0,48,0,.77)
 enter(h,t-.025,.31,0,-62,1,.93)
 enter(h.Emblem,t-.06,.39,-32,-43,-230,.05)
 enter(h.Title,t-.07,.36,22,-39,9,.5)
 enter(h.Close,t-.16,.38,28,-25,245,.01)
 end
 for j,o in props do
 local a=t-({.115,.14,.26,.29})[j]
 local d=j%2==1 and -1 or 1
 if a<.53 then enter(o,a,.49,-d*60,42,-d*170,.01)
 else
 local v=pose[o] local f=smooth((a-.53)/.32)
 o.Position=v.p+D(1.7*sin(1.7*t+j)*f,3.6*sin(2.9*t+j)*f)
 o.Rotation=v.r+(j==4 and 36*(a-.53) or (j==3 and 10 or 6)*sin(2.3*t+j)*f)
 end
 end
 for i,o in boards do
 local u=t-.135-(i-1)*.081
 local a=o.Board local q=pose[a]
 if prev<1.31 then
 o.Visible=u>=0
 local flip=unit(u/.15)
 local w=math.max(.002,sin(flip*math.pi*.5))
 local white=u<.15
 o.BackgroundTransparency=white and 1 or 0 o.Outline.Enabled=not white
 o.Environment.Visible=not white o.Sheen.Visible=not white
 o.Flash.Visible=u<.44 o.Flash.Size=D(153*w,241)
 o.Flash.BackgroundTransparency=smooth((u-.15)/.29)
 o.Rotation=0 o.Flash.Rotation=0
 o.Position=pose[o].p+D(18*(1-out(u/.28)),0)
 enter(o.Title,u-.165,.32,-35,-7,-7,.74)
 o.Title.TextTransparency=1-smooth((u-.16)/.16) o.Title.Ink.Transparency=o.Title.TextTransparency
 local g=smooth((u-.29)/.47)
 o.Boost.Text="+"..math.floor(boosts[i]*g+.5).."%"
 enter(o.Boost,u-.30,.32,0,12,-8,.01)
 enter(o.BoostStrip,u-.30,.29,0,8,0,.01)
 enter(o.Buy,u-.442,.26,0,15,0,.01)
 end
 local k=pop((u-.12)/.36)
 local f=smooth((u-.24)/.22)
 a.Visible=u>=.15
 scale(a).Scale=1.32-.32*k
 a.Position=q.p+D(-26*(1-k)+f*(1.8*sin(t*2.5+i)+.75*sin(t*4+i)),13*(1-k)+f*4.4*sin(t*3.3+i*1.22))
 a.Rotation=q.r-27*(1-k)+f*2.2*sin(t*2.4+i)
 sheen(o,math.max(0,u-.83),2.95)
 end
end
local f=shop.Catalogue
local floats,glints,shines={},{},{}
for _,o in f:GetDescendants() do
 if o:GetAttribute("Float") then table.insert(floats,o) end
 if o.Name=="Gleam" then table.insert(glints,o) end
 if o:FindFirstChild("Sheen") then table.insert(shines,o) end
end
local function royalMotion(t,prev)
 if prev<1.12 then
 enter(shop,t,.29,0,0,0,.03)
 enter(f.Featured,t-.17,.52,620,0,0,nil,out)
 for j,o in ipairs({f.Passes,f.Growth,f.Money,f.Speed,f.Cash}) do
 enter(o,t-.402-(j-1)*.018,.56,555,0,0,nil,function(x) return 1-(1-unit(x))^2.65 end)
 end
 end
 for i,o in floats do
 local v=pose[o] local phase=t*(2.55+.11*(i%4))+i*.79
 local amp=o.Name=="Miner" and 1.65 or o.Name=="King" and 5 or o.Name=="GoldenEgg" and 5.6 or 3.4
 o.Position=v.p+D(.55*sin(phase*.7),amp*sin(phase))
 o.Rotation=v.r+sin(phase*.74)*1.8
 end
 for j,o in glints do
 o.Rotation=t*23+50*j
 scale(o).Scale=.84+sin(t*2.7+j)*.21
 end
 for j,o in shines do sheen(o,t+j*.23,3.3) end
end

local b=rebirth
local h,comp=b.Header,b.Comparison
local left,right=comp.Current,comp.Next
local cash,tier=0,1
local win,msg=-100,-100
local function money(n)
 return tostring(n):reverse():gsub("(%d%d%d)(%d)","%1,%2"):reverse()
end
local function display()
 b.Progress:SetAttribute("AppliedTier",tier)
 for j,o in ipairs({left,right}) do
 o.Tier.Text="Rebirth "..(tier+j-1)
 o.Badge.Multiplier.Text="x"..(tier+j-1)..".0 Cash"
 end
 b.Progress.Amount.Text="$"..money(cash).." Cash / "..money(tier*10000)
 tween(b.Progress.Fill,.3,{Size=UDim2.fromScale(math.min(1,cash/(10000*tier)),1)})
end
local function typeIn(o,u)
 o.MaxVisibleGraphemes=math.floor(unit(u)*utf8.len(o.Text))
end
local function message(str,ok)
 msg=os.clock()
 b.Result.Message.Text=str
 b.Result.Colour.Color=ColorSequence.new(Color3.fromHex(ok and "d9ff10" or "52ffff"),Color3.fromHex(ok and "18ce25" or "046ff0"))
end
local function rebirthMotion(t,prev)
 if prev<0 then win=-100 msg=-100 display() end
 if prev<1.18 and os.clock()-win>1.5 then
 enter(b,t,.42,-357,-34,-5,.01)
 enter(h,t-.09,.38,0,-65,-14,.65)
 enter(h.Emblem,t-.24,.34,-15,0,-201,.02)
 enter(h.Title,t-.27,.3,-28,0,-12,.02)
 enter(h.Close,t-.36,.35,21,-24,234,.01)
 enter(comp,t-.15,.32,0,20,0,.08)
 for j,o in ipairs({left,right}) do
 local sign=2*j-3
 enter(o,t-.19-.035*j,.35,sign*84,13,sign*23,.04)
 enter(o.Tier,t-.285,.32,0,-12,0,.01)
 enter(o.Badge.Cash,t-.31,.35,0,5,-40,.03)
 end
 enter(comp.Arrow,t-.44,.34,0,0,-255,.01)
 typeIn(b.ResetInfo,(t-.45)/.205) typeIn(b.KeepInfo,(t-.65)/.195)
 enter(b.Progress,t-.49,.35,0,12,0,.02)
 enter(b.Ascend,t-.61,.34,-9,44,-24,.01)
 enter(b.Skip,t-.705,.35,10,41,25,.01)
 enter(b.Skip.Cost,t-.82,.31,8,-5,53,.02)
 end
 if t>.8 then comp.Arrow.Position=pose[comp.Arrow].p+D(3*sin((t-.8)*4),0) end
 local u=os.clock()-win
 b.Flash.BackgroundTransparency=1-.72*(1-out(u/.5))
 if u<.5 then
 scale(left).Scale=math.max(.001,1-out(u/.21))
 local k=smooth(u/.5)
 right.Position=pose[right].p+D(-192*k,-32*sin(k*math.pi))
 right.Rotation=-12*sin(k*math.pi)
 scale(right).Scale=1+.37*sin(k*math.pi)
 elseif u<1.45 then
 if b.Progress:GetAttribute("AppliedTier")~=tier then display() end
 enter(left,u-.5,.34,0,0,0,1.22)
 enter(right,u-.74,.39,40,-9,19,.01)
 end
 for j,o in ipairs({b.Gain,b.Celebration}) do
 local a=u-(j==1 and .33 or .51)
 o.Visible=a>=0 and a<1.55
 if o.Visible then
 scale(o).Scale=math.max(.01,pop(a/.29))
 o.Position=pose[o].p+D(0,-(j==1 and 32 or 53)*out(a/1.35))
 o.TextTransparency=smooth((a-1)/.55) o.Ink.Transparency=o.TextTransparency
 end
 end
 local v=os.clock()-msg
 b.Result.Visible=v>=0 and v<2.27
 if b.Result.Visible then
 b.Result.Position=pose[b.Result].p+D(0,-58*(1-pop(v/.32)+smooth((v-2)/.27)))
 typeIn(b.Result.Message,v/.41)
 end
end

local handlers={surfMotion,royalMotion,rebirthMotion}
local active
local function animate(i,id)
 if active then active:Disconnect() end
 local start=os.clock() local prev=-1
 handlers[i](0,prev)
 active=Run.RenderStepped:Connect(function()
 if id~=epoch then active:Disconnect() return end
 local t=os.clock()-start handlers[i](t,prev) prev=t
 end)
end

local function open(i)
 dismiss() canvas.WaveExit.Visible=false epoch+=1 local id=epoch page=i
 canvas.Notice.Visible=false canvas.Selector.Visible=i==0
 canvas.Studies.Visible=i==-1 mining.Enabled=i==-1
 ui.Dim.Visible=i~=-1
 ui.Dim.BackgroundTransparency=i==2 and 1 or i==0 and .29 or .48
 tween(blur,.2,{Size=i==3 and 14 or 0})
 for j,p in ipairs(pages) do p.Visible=i==j end
 if i<1 then return end
 cue(2)
 animate(i,id)
end
local function back()
 if unlock.Visible or preview.Visible then dismiss() return end
 if page<1 then return end
 epoch+=1 local id=epoch local p=pages[page] cue(3)
 if page==1 then
 local wipe=canvas.WaveExit wipe.Visible=true
 for _,b in wipe:GetChildren() do
 b.Position=D(b.Position.X.Offset,560)
 task.delay(b:GetAttribute("Phase"),function()
 if epoch~=id then return end
 tween(b,.36,{Position=D(b.Position.X.Offset,-40)},Enum.EasingStyle.Quad)
 end)
 end
 task.delay(.56,function()
 if epoch~=id then return end
 p.Visible=false canvas.Selector.Visible=true
 for _,b in wipe:GetChildren() do
 task.delay(b:GetAttribute("Phase")*.65,function()
 if epoch==id then tween(b,.35,{Position=D(b.Position.X.Offset,-700)},Enum.EasingStyle.Quad) end
 end)
 end
 end)
 task.delay(1.06,function() if epoch==id then open(0) end end)
 return
 end
 if page==3 then tween(scale(p),.17,{Scale=.001},Enum.EasingStyle.Quad) tween(blur,.17,{Size=0}) end
 tween(p,.18,{Position=base[p].pos+D(0,-100)})
 tween(ui.Dim,.16,{BackgroundTransparency=1})
 task.delay(.18,function() if id==epoch then open(0) end end)
end
for i,p in ipairs(pages) do
 canvas.Selector["Page"..i].Activated:Connect(function() open(i) end)
 p.Header.Close.Activated:Connect(back)
end
canvas.Selector.Mining.Activated:Connect(function() open(-1) end)
canvas.Studies.Activated:Connect(function() open(0) end)
input.InputBegan:Connect(function(k,used)
 if used or page<0 then return end
 if k.KeyCode==Enum.KeyCode.Q or k.KeyCode==Enum.KeyCode.ButtonB then back() end
 for i,key in ipairs({Enum.KeyCode.One,Enum.KeyCode.Two,Enum.KeyCode.Three}) do if k.KeyCode==key then open(i) end end
end)
local function pulse(parent)
 local ring=Instance.new("Frame") ring.Name="Shockwave" ring.BackgroundTransparency=1 ring.Size=D(40,40) ring.AnchorPoint=Vector2.new(.5,.5) ring.Position=UDim2.fromScale(.5,.5) ring.Parent=parent
 Instance.new("UICorner",ring).CornerRadius=UDim.new(1,0)
 local line=Instance.new("UIStroke") line.Thickness=3 line.Color=Color3.new(1,1,1) line.Parent=ring
 tween(ring,.62,{Size=D(540,540)}) tween(line,.62,{Transparency=1}) game.Debris:AddItem(ring,.67)
end
local function award(card)
 dismiss() local id=overlay
 unlock.Visible=true
 local a=unlock.Display local mask=a.RevealMask
 copyArt(card.Board,a.Silhouette) copyArt(card.Board,mask.Prize) copyArt(card.Environment,a.Aura)
 unlock.Item.Text=card.Title.Text:gsub("\n"," ") unlock.Boost.Text=card.Boost.Text.." BOOST"
 for _,t in ipairs({unlock.Item,unlock.Title,unlock.Boost,unlock.Hint}) do t.Visible=false end
 unlock.Flash.BackgroundTransparency=1 a.Position=D(480,265) a.Rotation=0 scale(a).Scale=1
 a.Aura.ImageTransparency=1 a.Energy.Visible=true a.Energy.Position=D(0,352)
 mask.Size=D(298,0) ui.Charge:Play()
 tween(mask,2.12,{Size=D(298,354)},Enum.EasingStyle.Linear)
 tween(a.Energy,2.12,{Position=D(0,0)},Enum.EasingStyle.Linear)
 task.spawn(function()
 local started=os.clock()
 while id==overlay and os.clock()-started<2.12 do
 local t=(os.clock()-started)/2.12
 local sp=a.Spark:Clone()
 sp.Position=D(38+215*t+math.random(-38,38),352*(1-t))
 sp.Visible=true sp.Parent=a
 tween(sp,.32,{Position=sp.Position+D(math.random(-25,25),-math.random(16,55)),BackgroundTransparency=1,Rotation=225})
 game.Debris:AddItem(sp,.35)
 task.wait(.026)
 end
 end)
 task.delay(2.12,function()
 if overlay~=id then return end
 a.Energy.Visible=false
 a.Aura.ImageTransparency=.44 tween(a.Aura,.8,{ImageTransparency=.88})
 pulse(unlock)
 local flash=unlock.Flash flash.BackgroundTransparency=.12 tween(flash,.34,{BackgroundTransparency=1})
 for _,t in ipairs({unlock.Item,unlock.Title,unlock.Boost,unlock.Hint}) do t.Visible=true end
 scale(a).Scale=.78 tween(scale(a),.44,{Scale=1},Enum.EasingStyle.Back)
 float=TS:Create(a,TweenInfo.new(1.4,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Position=D(480,254),Rotation=5}) float:Play()
 end)
end
unlock.Cover.Activated:Connect(dismiss) preview.Cover.Activated:Connect(dismiss)
local rail=surf.BoardRail
for _,o in ipairs(rail:GetChildren()) do if o:FindFirstChild("Buy") then o.Buy.Activated:Connect(function() award(o) end) end end
rail.MouseWheelForward:Connect(function() tween(rail,.28,{CanvasPosition=Vector2.zero}) end)
rail.MouseWheelBackward:Connect(function() tween(rail,.28,{CanvasPosition=Vector2.new(128,0)}) end)
local catalog=shop.Catalogue
local function focus(b)
 dismiss() local id=overlay local p=b.Parent
 local src=p:FindFirstChild("Icon") or p:FindFirstChild("Reward1") or catalog.Featured.Vault.GoldenEgg
 copyArt(src,preview.Product)
 preview.Nameplate.Text=b:FindFirstChild("Quantity") and b.Quantity.Text or p:FindFirstChild("Title") and p.Title.Text or "1 Egg"
 preview.Visible=true cue(5) preview.Burst.Rotation=0 tween(preview.Burst,1.6,{Rotation=80},Enum.EasingStyle.Linear)
 preview.Product.Rotation=-15 scale(preview.Product).Scale=.05
 tween(preview.Product,.35,{Rotation=0}) tween(scale(preview.Product),.35,{Scale=1},Enum.EasingStyle.Back)
 preview.Ring.Size=D(30,30) preview.Ring.Outline.Transparency=0
 tween(preview.Ring,.6,{Size=D(390,390)}) tween(preview.Ring.Outline,.6,{Transparency=1})
 task.delay(1.6,function() if id==overlay then dismiss() end end)
end
for _,o in catalog:GetDescendants() do if o:GetAttribute("Preview") then o.Activated:Connect(function() focus(o) end) end end
local counter=catalog.Featured.Vault.Countdown
local hh,mm,ss=counter.Text:match("(%d+):(%d+):(%d+)")
local deadline=os.clock()+(tonumber(hh) or 12)*3600+(tonumber(mm) or 32)*60+(tonumber(ss) or 12)
task.spawn(function() while ui.Parent do
 local n=math.max(0,math.ceil(deadline-os.clock()))
 counter.Text=string.format("%02d:%02d:%02d",math.floor(n/3600),math.floor(n/60)%60,n%60)
 task.wait(.5)
end end)

local function ascend(skip)
 if page~=3 or os.clock()-win<1.5 then return end
 if not skip and cash<10000*tier then cue(1) message("You need $"..money(tier*10000-cash).." more Cash!",false) return end
 win=os.clock() msg=-100
 local id=epoch
 tier+=1 cash=0 cue(4)
 b.Celebration.Text="REBIRTH "..tier.."!"
 for i=1,3 do
 local ring=preview.Ring:Clone()
 ring.AnchorPoint=Vector2.new(.5,.5) ring.Position=D(i==3 and 113 or 305,107)
 ring.Size=D(8,8) ring.Visible=false ring.Parent=b ring.ZIndex=7
 ring.Outline.Transparency=0 ring.Outline.Color=Color3.fromHex(i==2 and "ffffff" or "ffda29")
 task.delay(({0,.085,.48})[i],function()
 ring.Visible=epoch==id
 tween(ring,.54,{Size=D(225,225)}) tween(ring.Outline,.54,{Transparency=1})
 game.Debris:AddItem(ring,.56)
 end)
 end
 task.delay(.86,function() if epoch==id then message("Rebirth "..tier.."! You now earn x"..tier..".0 Cash!",true) end end)
 for i=1,64 do
 task.delay(.52+math.random()*.25,function()
 if id~=epoch then return end
 local c=b.ConfettiTemplate:Clone() c.Visible=true c.Name="Confetti"
 c.BackgroundColor3=Color3.fromHSV(math.random(),.8,1)
 local x=i%2==0 and 0 or 419
 c.Position=D(x,245) c.Parent=b c.ZIndex=8
 tween(c,.47,{Position=D(x+math.random(-210,210),math.random(-135,85)),Rotation=math.random(-280,280)},Enum.EasingStyle.Quad)
 task.delay(.47,function()
 TS:Create(c,TweenInfo.new(1.15,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{Position=c.Position+D(math.random(-85,85),510),Rotation=690,BackgroundTransparency=1}):Play()
 end)
 game.Debris:AddItem(c,1.66)
 end)
 end
end
b.Ascend.Activated:Connect(function() ascend(false) end)
b.Skip.Activated:Connect(function() ascend(true) end)
open(0)
while ui.Parent do
 task.wait(2)
 if page==3 and os.clock()-win>1.6 then cash=math.min(10000*tier,cash+1000*tier) display() end
end
