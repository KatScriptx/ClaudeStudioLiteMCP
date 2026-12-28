local root=script.Parent
local canvas=root.Parent
local selector=canvas.Selector
local win=root.Window
local h,rail=win.Header,win.Catalogue
local egg=rail.WinterEgg
local reveal=root.Reveal
local stage=reveal.Stage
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
 if os.clock()-last>.09 then sound(2) last=os.clock() end
 tween(scale(o),.14,{Scale=1.052})
 end)
 o.MouseLeave:Connect(function() tween(scale(o),.18,{Scale=1}) end)
 o.MouseButton1Down:Connect(function() tween(scale(o),.07,{Scale=.91}) end)
 o.MouseButton1Up:Connect(function() tween(scale(o),.21,{Scale=1},Enum.EasingStyle.Back) end)
end
for _,o in root:GetDescendants() do
 if o:IsA("GuiObject") then
 positions[o]=o.Position rotations[o]=o.Rotation
 if o.Name=="Pet" or o.Name=="Icon" or o==egg.Egg or o==h.Bells or o==root.CandyCane or o==root.Present then table.insert(floats,o) end
 if o.Parent==egg.Flurry then table.insert(flakes,o) end
 if o.Name=="Bulb" then table.insert(lights,o) end
 if o.Name=="Glimmer" then table.insert(shimmer,o) end
 if o.Name=="Snowflake" then table.insert(stars,o) end
 if o:IsA("TextButton") and o~=root.Backdrop and o~=reveal then hover(o) end
 end
end
hover(selector.Christmas)
local function entrance(o,delay,duration,x,y,angle,start,slide)
 local id=state
 o.Visible=false
 task.delay(delay,function()
 if id~=state then return end
 o.Visible=true
 o.Position=positions[o]+D(x,y)
 o.Rotation=rotations[o]+angle
 scale(o).Scale=start
 tween(o,duration,{Position=positions[o],Rotation=rotations[o]},slide and Enum.EasingStyle.Quart or Enum.EasingStyle.Back)
 tween(scale(o),duration,{Scale=1},Enum.EasingStyle.Back)
 end)
end
local function open()
 state+=1 opened=os.clock()
 root.Visible=true selector.Visible=false reveal.Visible=false
 rail.CanvasPosition=V(0,0)
 root.Backdrop.BackgroundTransparency=1
 tween(root.Backdrop,.25,{BackgroundTransparency=.38})
 sound(1)
 entrance(win,0,.38,0,60,0,.65)
 entrance(root.CandyCane,.19,.5,-95,74,-88,.08)
 entrance(root.Present,.27,.48,85,-65,114,.05)
 entrance(h,.07,.39,0,-85,-4,.94)
 entrance(h.Title,.17,.32,-46,0,-6,.35)
 entrance(h.Close,.22,.38,10,-24,210,.02)
 entrance(h.Bells,.12,.48,-24,-36,-116,.02)
 entrance(egg,.17,.54,590,0,0,1,true)
 entrance(egg.Egg,.3,.44,0,-85,-48,.01)
 entrance(egg.Title,.32,.34,0,-18,0,.3)
 for i,n in {"Gingerbread","Snowman","Rudolph","Frost Dragon"} do
 entrance(egg[n],.31+i*.057,.33,0,27,15,.01)
 end
 local j=0
 for _,o in egg:GetChildren() do if o.Name=="Offer" then
 j+=1 entrance(o,.54+j*.06,.32,0,28,0,.07)
 end end
 entrance(rail.Passes,.39,.4,0,30,0,.6)
 for i=1,4 do
 local card=rail["Pass"..i]
 entrance(card,.36+i*.065,.54,620,0,0,1,true)
 entrance(card.Icon,.5+i*.064,.36,0,30,-45,.04)
 entrance(card.Offer,.57+i*.064,.33,0,20,0,.1)
 end
end
local function hide()
 state+=1 reveal.Visible=false root.Visible=false
end
local function close()
 if not root.Visible then return end
 if reveal.Visible then reveal.Visible=false sound(3) return end
 state+=1 local id=state
 sound(3)
 tween(scale(win),.19,{Scale=.12},Enum.EasingStyle.Quad)
 tween(win,.19,{Position=positions[win]+D(0,100),Rotation=-5})
 tween(root.Backdrop,.2,{BackgroundTransparency=1})
 task.delay(.2,function() if state==id then hide() selector.Visible=true end end)
end
h.Close.Activated:Connect(close)
root.Backdrop.Activated:Connect(close)
selector.Christmas.Activated:Connect(open)
for _,page in {canvas.RoyalShop,canvas.SurfShop,canvas.Rebirth} do
 page:GetPropertyChangedSignal("Visible"):Connect(function() if page.Visible then hide() end end)
end
game:GetService("UserInputService").InputBegan:Connect(function(k,used)
 if not used and (k.KeyCode==Enum.KeyCode.Q or k.KeyCode==Enum.KeyCode.ButtonB) then close() end
end)
for i,n in {"Egg","Passes","Cash","Speed"} do
 h[n].Activated:Connect(function()
 sound(6)
 local maximum=math.max(0,rail.AbsoluteCanvasSize.Y-rail.AbsoluteWindowSize.Y)
 local goal=math.min(maximum,({0,195,461,663})[i]*canvas.Fit.Scale)
 tween(rail,.48,{CanvasPosition=V(0,goal)})
 if i>1 then
 local target=rail[n].Title
 target.TextColor3=Color3.fromHex("ffdb30")
 scale(target).Scale=1.24
 tween(scale(target),.85,{Scale=1})
 tween(target,1.5,{TextColor3=Color3.new(1,1,1)})
 end
 end)
end
local which=0
local function copy(o,src)
 o.ImageRectSize=src.ImageRectSize o.ImageRectOffset=src.ImageRectOffset
end
local function preview(button)
 if reveal.Visible then return end
 which+=1 local token=which
 local count=button:GetAttribute("Count")
 local num=count or 1
 local source=count and egg.Egg or button.Parent.Icon
 reveal.Visible=true reveal.BackgroundTransparency=1
 tween(reveal,.22,{BackgroundTransparency=.14})
 stage.Title.Text=count and "Hatching..." or button:GetAttribute("Item")
 stage.Info.Text="Preview only • No Robux spent"
 stage.Hint.Visible=false
 sound(count and 4 or 6)
 entrance(stage.Title,0,.35,0,-50,0,.4)
 for j=1,32 do stage["Spark"..j].Visible=false end
 for j=1,10 do
 local prize=stage["Prize"..j]
 prize.Visible=j<=num
 if j<=num then
 copy(prize,source)
 local side=num==10 and 120 or num==3 and 185 or 224
 local cols=math.min(5,num)
 prize.Size=D(side,side)
 prize.Position=D(480+((j-1)%cols-(cols-1)/2)*(side+22),250+(num==10 and (j>5 and 66 or -66) or 0))
 prize.Rotation=0 scale(prize).Scale=.02
 tween(scale(prize),.31,{Scale=1},Enum.EasingStyle.Back)
 end
 end
 local function alive() return which==token and reveal.Visible and root.Visible end
 if count then
 local start=os.clock()
 while os.clock()-start<.77 and alive() do
 local t=os.clock()-start
 for j=1,num do stage["Prize"..j].Rotation=(7+15*t)*sin(t*35+j*.4) end
 task.wait()
 end
 end
 if not alive() then return end
 sound(5)
 for j=1,num do
 local o=stage["Prize"..j]
 if count then
 local v=math.random(100)
 local pet=v<=55 and "Gingerbread" or v<=85 and "Snowman" or v<=97 and "Rudolph" or "Frost Dragon"
 copy(o,egg[pet].Pet)
 stage.Title.Text=num==1 and pet or num.." pets hatched!"
 end
 if count and num>1 then task.wait(.035) if not alive() then return end end
 o.Rotation=-18 scale(o).Scale=.04
 tween(o,.4,{Rotation=0},Enum.EasingStyle.Back)
 tween(scale(o),.41,{Scale=1},Enum.EasingStyle.Back)
 end
 for j=1,32 do
 local fl=stage["Spark"..j]
 local a=j*2.4 local r=math.random(240,455)
 fl.Visible=true fl.ImageTransparency=0 fl.Position=D(480,250)
 tween(fl,.94,{Position=D(480+r*math.cos(a),250+.69*r*sin(a)),Rotation=j*47,ImageTransparency=1})
 end
 stage.Hint.Visible=true
end
reveal.Activated:Connect(function() which+=1 reveal.Visible=false sound(3) end)
for _,b in rail:GetDescendants() do
 if b:GetAttribute("Item") then b.Activated:Connect(function() preview(b) end) end
end
game:GetService("RunService").RenderStepped:Connect(function()
 if not root.Visible then return end
 local t=os.clock()-opened
 for j,o in shimmer do
 local phase=(t+j*.57)%3.37
 o.Visible=phase<.78 and t>.78
 if o.Visible then scale(o).Scale=math.max(.01,1.14*sin(phase*4.02)^2) o.Rotation=phase*93 end
 end
 if reveal.Visible then stage.Crystal.Rotation=t*23 end
 for i,o in lights do o.BackgroundTransparency=.27+.25*sin(i*1.5-t*6) end
 for i,o in flakes do
 o.Position=D((i*143+sin(t+i)*12)%568,(i*31+t*(12+i%5*4))%182)
 o.BackgroundTransparency=.32+sin(i+2*t)*.24
 end
 for i,o in stars do o.Rotation=t*19*(i%2==0 and 1 or -1) end
 if t>1.14 then
 local f=math.min(1,(t-1.14)*3)
 for i,o in floats do
 local phase=t*2.7+i*1.42
 local bell=o==h.Bells
 o.Position=positions[o]+D(0,f*sin(phase)*(bell and 1.2 or o==egg.Egg and 4 or 2.45))
 o.Rotation=rotations[o]+f*(bell and 9 or 3.3)*sin(phase*.88)
 end
 end
end)
task.defer(open)

