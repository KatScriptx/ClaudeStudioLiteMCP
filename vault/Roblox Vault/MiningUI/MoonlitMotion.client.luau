local root=script.Parent
local canvas=root.Parent
local selector=canvas.Selector
local win=root.ShopScale.Window
local h,rail=win.Header,win.Catalogue
local block=rail.Block
local stage=root.Hatch
local props=root.ShopScale.Scenery
local intro=root.Intro
local TS=game:GetService("TweenService")
local D=UDim2.fromOffset
local V=Vector2.new
local sin=math.sin
local positions,rotations,scales={},{},{}
local floats,flakes,lights,stars={},{},{},{}
local shimmer={}
local state=0
local opened=0
local function tween(o,d,t,e)
 local a=TS:Create(o,TweenInfo.new(d,e or Enum.EasingStyle.Quart,Enum.EasingDirection.Out),t)
 a:Play()
 return a
end
local function sound(i)
 local a=root["Cue"..i]
 a:Stop() a.TimePosition=a.PlaybackRegion.Min a:Play()
end
local function scale(o)
 if not scales[o] then scales[o]=Instance.new("UIScale",o) end
 return scales[o]
end
local last=0
local function hover(o)
 o.MouseEnter:Connect(function()
 if os.clock()-last>.09 then sound(7) last=os.clock() end
 tween(scale(o),.14,{Scale=1.052})
 end)
 o.MouseLeave:Connect(function() tween(scale(o),.18,{Scale=1}) end)
 o.MouseButton1Down:Connect(function() tween(scale(o),.07,{Scale=.91}) end)
 o.MouseButton1Up:Connect(function() tween(scale(o),.21,{Scale=1},Enum.EasingStyle.Back) end)
end

local Run=game:GetService("RunService")
local C=Color3.fromHex
local mode="idle"
local function delay(t,fn)
 local token=state
 task.delay(t,function() if state==token then fn() end end)
end
for _,o in root:GetDescendants() do
 if o:IsA("GuiObject") then
 positions[o]=o.Position rotations[o]=o.Rotation
 if o:IsA("TextButton") and o~=root.Night and o~=stage.Veil then hover(o) end
 if o.Name=="Icon" or o.Name=="Pet" or o.Name=="Chest" or o==h.Pumpkin or o==props.Moon then table.insert(floats,o) end
 if o.Name=="Cinder" then table.insert(shimmer,o) end
 if o.Name=="Star" then table.insert(stars,o) end
 end
end
hover(selector.Halloween)
local function enter(o,t,d,x,y,r,k)
 o.Visible=false
 delay(t,function()
 o.Visible=true o.Position=positions[o]+D(x,y) o.Rotation=rotations[o]+r scale(o).Scale=k
 tween(o,d,{Position=positions[o],Rotation=rotations[o]},Enum.EasingStyle.Back)
 tween(scale(o),d,{Scale=1},Enum.EasingStyle.Back)
 end)
end
local function flare(color,alpha)
 root.Flash.BackgroundColor3=C(color) root.Flash.BackgroundTransparency=alpha
 tween(root.Flash,.48,{BackgroundTransparency=1})
end
local function particle(p,at,goal,size,col,d)
 local v=Instance.new("Frame") v.Name="Spark" v.BackgroundColor3=C(col) v.BorderSizePixel=0 v.AnchorPoint=V(.5,.5)
 v.Position=at v.Size=D(size,size) v.Rotation=45 v.ZIndex=17 v.Parent=p
 tween(v,d,{Size=D(0,0),Position=goal,BackgroundTransparency=1,Rotation=195},Enum.EasingStyle.Quad)
 game.Debris:AddItem(v,d)
end
local function burst(p,at,col)
 for j=1,28 do local a=j*2.4 local r=math.random(48,132)
 particle(p,at,at+D(math.cos(a)*r,sin(a)*r),math.random(3,10),col,.67)
 end
end
local function ring(p,at,col)
 local q=Instance.new("Frame") q.BackgroundTransparency=1 q.Position=at q.Size=D(18,18) q.AnchorPoint=V(.5,.5) q.Parent=p
 Instance.new("UICorner",q).CornerRadius=UDim.new(1,0)
 local line=Instance.new("UIStroke",q) line.Color=C(col) line.Thickness=3
 tween(q,.53,{Size=D(174,174)}) tween(line,.53,{Transparency=1}) game.Debris:AddItem(q,.55)
end
local function open()
 if mode~="idle" then return end
 state+=1 mode="opening" opened=os.clock()
 props.Moon.Visible=true props.Halo.Visible=true selector.Visible=false root.Visible=true stage.Visible=false
 root.Parent.Parent.Dim.Visible=false
 rail.CanvasPosition=V(0,0)
 root.Night.BackgroundTransparency=1
 intro.Visible=true intro.Aura.Visible=false
 local pumpkin=intro.Pumpkin
 pumpkin.Visible=true pumpkin.Position=D(480,-136) pumpkin.Rotation=-28 scale(pumpkin).Scale=1
 sound(1)
 local drop=TS:Create(pumpkin,TweenInfo.new(.43,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{Position=D(480,254),Rotation=6})
 drop:Play()
 delay(.43,function()
 ring(intro,D(480,312),"ffbd75")
 for j=1,20 do particle(intro,D(480,304),D(480+math.random(-190,190),math.random(272,330)),14,"ca996c",.47) end
 tween(pumpkin,.38,{Position=D(480,231),Rotation=-8},Enum.EasingStyle.Back)
 tween(root.Night,.46,{BackgroundTransparency=.11})
 enter(intro.Aura,.33,.34,0,0,0,.1)
 end)
 delay(1.11,function()
 flare("ffad54",.33)
 for _,sign in {-1,1} do
 local half=pumpkin:Clone() half.Parent=intro
 tween(half,.41,{Position=D(480+sign*206,232),Rotation=sign*38,ImageTransparency=1})
 game.Debris:AddItem(half,.46)
 end
 pumpkin.Visible=false intro.Aura.Visible=false
 end)
 enter(win,1.14,.43,0,-58,0,.18)
 enter(h,1.18,.29,0,-11,0,.82)
 enter(props,1.32,.66,0,0,0,.45)
 enter(h.Pumpkin,1.47,.38,-20,-27,-144,.01)
 enter(block,1.32,.31,0,-32,0,.56)
 enter(block.Chest,1.53,.36,-22,0,-41,.02)
 enter(block.Aura,1.44,.28,0,0,0,.01)
 enter(rail.Gamepasses,1.45,.27,0,0,0,.1)
 for i=1,5 do enter(block["Tile"..i],1.52+i*.055,.27,0,26,13,.03) end
 for i=1,4 do enter(block["Bundle"..i],1.77+i*.043,.21,0,12,0,.03) end
 for i=1,2 do enter(rail["Pass"..i],1.89+i*.09,.35,-66,-19,-3,.04) end
 delay(2.36,function() intro.Visible=false mode="shop" end)
end
local function reset()
 state+=1 mode="idle" root.Visible=false stage.Visible=false
 for j=1,8 do root["Cue"..j]:Stop() end
end
local function close()
 if mode~="shop" then return end
 state+=1 mode="closing" sound(6)
 for j=1,2 do tween(scale(rail["Pass"..j]),.23,{Scale=.01}) end
 tween(scale(props),.33,{Scale=.02})
 delay(.17,function() tween(scale(win),.41,{Scale=.01},Enum.EasingStyle.Quad) end)
 delay(.43,function()
 intro.Visible=true intro.Pumpkin.Visible=true intro.Pumpkin.Position=D(480,253)
 scale(intro.Pumpkin).Scale=.1 tween(scale(intro.Pumpkin),.31,{Scale=1},Enum.EasingStyle.Back)
 tween(root.Night,.44,{BackgroundTransparency=1})
 end)
 delay(1.11,function()
 ring(intro,D(480,300),"ffcf79")
 tween(intro.Pumpkin,.31,{Position=D(480,-120),Rotation=32})
 end)
 delay(1.48,function() reset() selector.Visible=true canvas.Parent.Dim.Visible=true end)
end
local function art(o,s)
 o.Image=s.Image o.ImageRectSize=s.ImageRectSize o.ImageRectOffset=s.ImageRectOffset
end
local function screen(o)
 local mid=o.AbsolutePosition+o.AbsoluteSize/2
 local v=(mid-canvas.AbsolutePosition)/canvas.Fit.Scale
 return D(v.X,v.Y)
end
local total=250
local number=Instance.new("NumberValue") number.Value=total
number.Changed:Connect(function(v) h.Balance.Amount.Text=tostring(math.floor(v+.5)) end)
local function buy(o)
 if mode~="shop" then return end
 sound(4)
 if o.Name:sub(1,4)=="Pack" then
 total+=500
 local target=screen(h.Balance.Corn)
 for j=1,14 do
 delay(j*.028,function()
 local v=o.Icon:Clone() v.Size=D(27,29) v.Position=screen(o.Icon)+D(math.random(-48,48),math.random(-43,35)) v.ZIndex=10 v.Parent=root
 tween(v,.58,{Position=target,Rotation=360,Size=D(11,12)},Enum.EasingStyle.Quad)
 game.Debris:AddItem(v,.59)
 end)
 end
 local gain=h.Balance.Amount:Clone() gain.Text="+500" gain.TextColor3=C("ffde4f") gain.Position=target+D(14,42) gain.ZIndex=9 gain.Parent=root
 tween(gain,1.2,{Position=target+D(14,15),TextTransparency=1}) tween(gain.Ink,1.2,{Transparency=1}) game.Debris:AddItem(gain,1.21)
 tween(number,1.29,{Value=total},Enum.EasingStyle.Sine)
 else
 ring(root,screen(o.Icon),"bbff69") burst(root,screen(o.Icon),"cbff47")
 scale(o.Icon).Scale=1.48 tween(scale(o.Icon),.53,{Scale=1},Enum.EasingStyle.Back)
 end
end
h.Balance.Add.Activated:Connect(function()
 if mode=="shop" then sound(5) tween(rail,.45,{CanvasPosition=V(0,rail.AbsoluteCanvasSize.Y-rail.AbsoluteWindowSize.Y)}) end
end)
for _,n in {"Pass1","Pass2","Pack1","Pack2","Pack3"} do
 local o=rail[n] o.Buy.Activated:Connect(function() buy(o) end)
end

local function tint(o,color)
 for _,v in o:GetDescendants() do if v:IsA("Frame") and v.BackgroundTransparency<1 then v.BackgroundColor3=C(color) end end
end
local function hatch(count)
 if mode~="shop" then return end
 state+=1 mode="roll"
 local single=count==1
 local lanes=single and {2} or {1,2,3}
 local start=os.clock()
 local moon=stage.Moon
 local token=state
 stage.Visible=true stage.Batch.Visible=false stage.Hint.Visible=false
 stage.Veil.BackgroundTransparency=1
 props.Moon.Visible=false props.Halo.Visible=false
 moon.Position=screen(props.Moon) moon.Rotation=14 scale(moon).Scale=.5
 stage.Halo.Visible=false
 tint(stage.Halo,"ffd26b")
 for j=1,3 do stage["Lane"..j].Visible=false end
 sound(single and 3 or 2)
 delay(.12,function()
 tween(moon,.41,{Position=positions[moon],Rotation=0})
 tween(scale(moon),.45,{Scale=1},Enum.EasingStyle.Back)
 tween(stage.Veil,.5,{BackgroundTransparency=.18})
 enter(stage.Halo,.2,.4,0,0,0,.02)
 end)
 delay(2.68,function() tint(stage.Halo,"c23bff") end)
 delay(3.24,function() burst(stage,moon.Position,"ffdb6c") ring(stage,moon.Position,"ff9e4f") end)
 local final=single and 5.46 or 6.21
 local began=single and 4.05 or 4.13
 for _,j in lanes do
 local lane=stage["Lane"..j] local prize=lane.Prize
 local x=480+(j-2)*202
 local offset=(single and 0 or j-1)*.105
 lane.Title.Visible=false lane.Rarity.Visible=false lane.Burst.Visible=false
 art(prize,block.Chest) prize.Position=D(0,0) prize.Rotation=0
 scale(prize).Scale=.72
 delay(.71+offset,function()
 lane.Visible=true lane.Position=D(x,-95)
 local fall=TS:Create(lane,TweenInfo.new(.34,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{Position=D(x,346)})
 fall:Play()
 end)
 delay(1.05+offset,function() ring(stage,D(x,367),"ffda85") burst(stage,D(x,356),"ffc144") end)
 task.spawn(function()
 local lastTrail=0 local lastTile=0
 while token==state do
 local t=os.clock()-start
 if t>=final+offset then break end
 if t>=1.08+offset and t<began then
 local u=math.clamp((t-2.04-offset)/.84,0,1)
 local a=u*u
 lane.Position=D(x+(480-x)*a+sin(u*math.pi)*((j-2)*68+sin(u*5)*46),346-236*a)
 prize.Rotation=sin(t*26)*9+u*338
 scale(prize).Scale=.72*(1-a)
 if t-lastTrail>.033 and u<1 then
 lastTrail=t particle(stage,lane.Position,lane.Position+D(math.random(-38,38),math.random(10,49)),7,"ffce69",.44)
 end
 if u==1 and t>began-.46 then
 local f=(t-began+.46)/.46
 local point=D(480+(x-480)*f,109+171*f-68*sin(f*math.pi))
 particle(stage,point,point+D(0,14),6,"adf5ff",.23)
 end
 elseif t>=began then
 lane.Position=D(x,280) lane.Burst.Visible=true
 prize.Rotation=0
 local step=math.floor((t-began)*7.7)+1
 if lastTile~=step then
 lastTile=step
 local i=(step+2*j)%5+1
 art(prize,block["Tile"..i].Pet)
 tint(lane.Burst,i==5 and "ffd037" or i==4 and "d52eff" or "51d9ff")
 scale(prize).Scale=.47 tween(scale(prize),.12,{Scale=.69})
 end
 end
 Run.RenderStepped:Wait()
 end
 if state~=token then return end
 local idx=j==2 and not single and 2 or 1
 art(prize,block["Tile"..idx].Pet)
 tint(stage.Halo,"32cfff") tint(lane.Burst,"46cbff")
 burst(stage,lane.Position,"88f7ff") ring(stage,lane.Position,"89eaff")
 scale(prize).Scale=.42 tween(scale(prize),.43,{Scale=1.07},Enum.EasingStyle.Back)
 lane.Title.Text=idx==1 and "Pumpkin Crawler" or "Candy Grump"
 enter(lane.Title,.04,.31,0,16,0,.1)
 enter(lane.Rarity,.13,.3,0,13,0,.1)
 end)
 end
 delay(final+.64,function()
 if count==50 then
 for j=1,3 do stage["Lane"..j].Visible=false end
 stage.Batch.Visible=true
 for j=1,50 do
 local v=stage.Batch["Item"..j]
 art(v,block["Tile"..(1+(j*3)%5)].Pet)
 enter(v,j*.009,.25,0,18,12,.05)
 end
 end
 enter(stage.Hint,0,.3,0,14,0,.1)
 mode="collect"
 end)
end
local function collect()
 if mode~="collect" then return end
 state+=1 mode="return"
 stage.Hint.Visible=false
 root.Cue2:Stop() root.Cue3:Stop()
 sound(8)
 for j=1,3 do
 local lane=stage["Lane"..j]
 lane.Title.Visible=false lane.Rarity.Visible=false lane.Burst.Visible=false
 delay(.095*j,function()
 tween(lane,.44,{Position=D(480,110)})
 tween(lane.Prize,.44,{Rotation=290})
 tween(scale(lane.Prize),.42,{Scale=.01})
 end)
 end
 stage.Batch.Visible=false
 delay(.45,function()
 stage.Halo.Visible=false
 tween(stage.Moon,.39,{Position=screen(props.Moon),Rotation=15})
 tween(scale(stage.Moon),.39,{Scale=.52})
 tween(stage.Veil,.48,{BackgroundTransparency=1})
 end)
 delay(.93,function()
 props.Moon.Visible=true props.Halo.Visible=true stage.Visible=false mode="shop"
 burst(root,screen(props.Moon),"ffc553")
 end)
end
for j=1,4 do local o=block["Bundle"..j] o.Activated:Connect(function() hatch(o:GetAttribute("Hatches")) end) end
stage.Veil.Activated:Connect(collect)
selector.Halloween.Activated:Connect(open)
root.Shop.Activated:Connect(close)
h.Close.Activated:Connect(close)
root.Night.Activated:Connect(close)
for _,page in {canvas.RoyalShop,canvas.SurfShop,canvas.Rebirth,canvas.ChristmasShop} do
 page:GetPropertyChangedSignal("Visible"):Connect(function() if page.Visible then reset() end end)
end
game:GetService("UserInputService").InputBegan:Connect(function(k,used)
 if used then return end
 if k.KeyCode==Enum.KeyCode.Q or k.KeyCode==Enum.KeyCode.ButtonB then
 if mode=="shop" then close() elseif mode=="collect" then collect() end
 end
end)
Run.RenderStepped:Connect(function()
 if not root.Visible then return end
 local t=os.clock()-opened
 if stage.Visible then
 for j,v in stars do v.BackgroundTransparency=.51+.47*sin(j*8+t*3) end
 for j=1,3 do
 local lane=stage["Lane"..j]
 lane.Burst.Rotation=t*18
 if mode=="collect" then
 lane.Prize.Position=D(0,4*sin(t*3+j))
 lane.Prize.Rotation=3*sin(t*2+j)
 end
 end
 if mode=="collect" then stage.Moon.Position=positions[stage.Moon]+D(0,4*sin(t*2.5)) end
 end
 if t>2.36 then
 for i,v in floats do
 local a=i*2.76+t*3
 v.Position=positions[v]+D(0,sin(a)*(v.Name=="Pet" and 1.65 or 3))
 v.Rotation=rotations[v]+sin(a*.83)*3.3
 end
 for j,v in shimmer do v.Position=positions[v]+D(5*sin(t+j),-((t*19+j*33)%66)) v.BackgroundTransparency=.57+.37*sin(j+3*t) end
 props.Bat.Position=positions[props.Bat]+D(sin(t*2)*11,sin(t*4)*16)
 props.Bat.Rotation=20+14*sin(t*3)
 props.Bat.Size=D(69,25+12*sin(t*12))
 props.Lantern.Rotation=sin(t*2.6)*12
 local y=sin(t*2.1)*16
 props.Spider.Position=positions[props.Spider]+D(0,y)
 props.Web.Size=D(1,86+y) props.Web.Position=positions[props.Web]+D(0,y/2)
 scale(props.Halo).Scale=1+sin(t*3)*.17
 scale(props.Fire).Scale=1+.14*sin(t*6)
 for j=1,8 do
 local arc=props["Arc"..j] arc.Rotation=rotations[arc]+sin(t*3+j)*3
 arc.Visible=(t*1.6+j*.28)%1>.08
 end
 end
end)
task.spawn(function()
 game:GetService("ContentProvider"):PreloadAsync({root.Cue1,block.Chest,block})
end)
task.defer(open)

