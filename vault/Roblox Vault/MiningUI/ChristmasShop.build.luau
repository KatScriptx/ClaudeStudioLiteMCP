local ui=game.StarterGui.StudioStudies
local c=ui.Canvas
local D,V,C=UDim2.fromOffset,Vector2.new,Color3.fromHex
local function new(p,k,n,t)
 local o=Instance.new(k) o.Name=n
 for key,v in pairs(t or {}) do o[key]=v end o.Parent=p return o
end
local function box(p,n,x,y,w,h,col,k)
 local o=new(p,k or "Frame",n,{AnchorPoint=V(.5,.5),Size=D(w,h),Position=D(x+w/2,y+h/2),BorderSizePixel=0,BackgroundTransparency=col and 0 or 1,BackgroundColor3=C(col or "ffffff")})
 if k=="TextButton" then o.Text="" o.AutoButtonColor=false end
 return o
end
local function edge(o,th,rad,col)
 if rad then new(o,"UICorner","Corner",{CornerRadius=UDim.new(0,rad)}) end
 new(o,"UIStroke","Ink",{Color=C(col or "080c1d"),Thickness=th,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
end
local function grad(o,a,b,d,ang)
 new(o,"UIGradient","Tint",{Rotation=ang or 90,Color=ColorSequence.new({ColorSequenceKeypoint.new(0,C(a)),ColorSequenceKeypoint.new(.52,C(b)),ColorSequenceKeypoint.new(1,C(d))})})
end
local function label(p,n,str,x,y,w,h,size,col)
 local o=box(p,n,x,y,w,h,nil,"TextLabel")
 o.Font=Enum.Font.GothamBlack o.Text=str o.TextColor3=C(col or "ffffff") o.TextSize=size
 new(o,"UIStroke","Ink",{Color=C("080b1c"),Thickness=math.max(1.1,size*.085)})
 return o
end
local rect={{12,0,296,350},{312,29,316,291},{629,39,343,287},{976,3,270,338},{14,374,289,292},{324,329,277,349},{607,332,314,344},{922,343,332,307},{13,683,313,272},{329,680,276,271},{609,678,309,277},{925,653,310,300},{2,957,321,292},{324,954,290,300},{617,955,306,296},{934,953,305,301}}
local function art(p,n,i,x,y,w,h,rot)
 local o=box(p,n,x,y,w,h,nil,"ImageLabel")
 local t=rect[i]
 o.Image="rbxassetid://130901217595692"
 o.ImageRectOffset=V(math.round(t[1]*1024/1254),math.round(t[2]*1024/1254))
 o.ImageRectSize=V(math.floor(t[3]*1024/1254),math.floor(t[4]*1024/1254))
 o.Rotation=rot or 0 return o
end
local function stripe(p,w,h,step)
 for x=h*.21+5,w-h*.21-8,step do
 local f=box(p,"Ribbon",x,2,9,h-4,"ffffff") f.Rotation=22 f.BackgroundTransparency=.89
 end
end
local function button(p,n,x,y,w,h,kind)
 local o=box(p,n,x,y,w,h,"ffffff","TextButton") edge(o,2,5)
 if kind=="red" then grad(o,"ff8883","ff2934","b5002b") elseif kind=="gold" then grad(o,"fffaae","ffcf29","ff890e") elseif kind=="blue" then grad(o,"a7ffff","14c6ee","096bd7") else grad(o,"f0ff6b","a7fa05","3acc00") end
 box(o,"Depth",3,h-5,w-6,4,"180924").BackgroundTransparency=.58
 box(o,"Ice",4,2,w-8,2,"ffffff").BackgroundTransparency=.22
 return o
end
local function price(p,x,y,w,num,kind,title,i,caption)
 local o=button(p,"Offer",x,y,w,32,kind)
 for j=1,math.floor((w-8)/13) do local stud=box(o,"Stud",j*13-8,18,6,6,"ffffff") grad(stud,"ffffff","ffffff","292025") stud.BackgroundTransparency=.83 end
 o:SetAttribute("Item",title) o:SetAttribute("Sprite",i)
 local off=#tostring(num)*5
 label(o,"Robux",utf8.char(0xe002),w/2-off-13,-1,21,32,19)
 label(o,"Price",tostring(num),w/2-off+9,-1,off*2+4,32,18)
 if caption then label(o,"Quantity",caption,0,27,w,18,12) end
 return o
end
local root=box(nil,"ChristmasShop",0,0,960,540)
root.ZIndex=40
local launch=button(nil,"Christmas",337,440,286,43,"red")
stripe(launch,286,43,29)
art(launch,"Bells",2,-9,-4,55,51,-13)
label(launch,"Title","CHRISTMAS SHOP",40,0,236,43,20)
local shade=box(root,"Backdrop",-900,-1000,2760,2540,"031226","TextButton") shade.BackgroundTransparency=.38
local p=box(root,"Window",180,43,600,459,"ffffff") edge(p,3,10) grad(p,"144970","07243f","07152c")
local cane=art(root,"CandyCane",4,731,83,99,133,14) cane.ZIndex=1
local gift=art(root,"Present",14,132,398,94,101,-17) gift.ZIndex=1
p.ZIndex=2
local h=box(p,"Header",-3,-3,606,53,"ffffff") h.ZIndex=4 edge(h,2.6,8) grad(h,"ff6551","ef142a","a4022b")
stripe(h,606,53,32)
box(h,"Gold",4,47,598,4,"ffd140")
box(h,"SnowCap",5,1,596,3,"fff8dc")
art(h,"Bells",2,-22,-11,84,77,-14)
label(h,"Title","Christmas Shop",60,0,240,47,28)
local close=button(h,"Close",558,5,40,37,"red") label(close,"X","X",0,0,40,35,24)
for j,n in {"Egg","Passes","Cash","Speed"} do
 local t=button(h,n,305+(j-1)*62,10,57,28,"blue") label(t,"Title",n,0,-1,57,28,12)
end
for j=1,19 do
 local o=box(h,"Bulb",41+j*26,48,7,9,({"fff193","62fff3","faffea","91ff55"})[j%4+1])
 edge(o,.9,6,"4a231a") o:SetAttribute("Light",j)
end
local rail=box(p,"Catalogue",5,54,591,398,nil,"ScrollingFrame")
rail.ScrollBarThickness=4 rail.ScrollBarImageColor3=C("99eaff") rail.CanvasSize=D(0,859) rail.ScrollingDirection=Enum.ScrollingDirection.Y rail.ClipsDescendants=true
local hero=box(rail,"WinterEgg",9,10,568,182,"ffffff","ImageLabel")
hero.Image="rbxassetid://108516387995122" edge(hero,2,7)
local snow=box(hero,"Flurry",0,0,568,182) snow.ClipsDescendants=true
for j=1,39 do
 local size=j%3+1 local fl=box(snow,"Snow",j*143%566,j*31%180,size,size,"f6ffff") fl.Rotation=45
end
local egg=art(hero,"Egg",1,23,12,129,154,-10)
local title=label(hero,"Title","North Pole Egg",150,1,288,36,25) grad(title,"ffffff","fff9a5","ffba20")
for j,n in {"Gingerbread","Snowman","Rudolph","Frost Dragon"} do
 local tile=box(hero,n,157+(j-1)*77,40,69,68,"ffffff") edge(tile,1.85,6)
 local pal=({{"aeffff","24d7fe","0872cb"},{"b8ffa4","3bec8d","039c80"},{"ffb7ff","db55ff","6927da"},{"fffdbb","ffc318","f15311"}})[j]
 grad(tile,pal[1],pal[2],pal[3],55)
 art(tile,"Pet",4+j,6,1,57,55)
 label(tile,"Odds",({"55%","30%","12%","3%"})[j],0,48,69,20,13)
end
for j,num in {99,269,799} do
 local offer=price(hero,156+103*(j-1),123,95,num,j==3 and "gold" or nil,"North Pole Egg",1,({"1 Egg","3 Eggs","10 Eggs"})[j])
 offer:SetAttribute("Count",({1,3,10})[j])
end
for j,v in {{51,36},{112,97},{88,143},{483,27},{533,80},{22,110}} do
 local o=box(hero,"Glimmer",v[1],v[2],1,1) o.ZIndex=6
 box(o,"Ray",-1,-8,2,16,"fffcd3")
 box(o,"Ray",-6,-1,12,2,"fffcd3")
 box(o,"Gem",-2,-2,4,4,"ffffff").Rotation=45
end
local function section(n,str,y)
 local s=box(rail,n,9,y,568,29,"ffffff")
 grad(s,"174c72","237a94","174c72",0)
 s.Tint.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.5,.1),NumberSequenceKeypoint.new(1,1)})
 label(s,"Title",str,0,0,568,29,18)
 for _,x in {185,365} do art(s,"Snowflake",16,x,6,17,17) end
end
section("Passes","GAMEPASSES",201)
for j,t in {{"Double Cash","Earn twice the cash",9,199,"bcff91","39ea84","0ba690"},{"Lucky Hatch","2x rare pet luck",10,299,"fffbaa","ffbc29","ff7627"},{"Triple Hatch","Open 3 eggs at once",11,399,"ffceff","f783ff","9844ed"},{"Santa’s Sack","+100 pet slots",12,149,"ffcfb4","ff7378","dc2453"}} do
 local o=box(rail,"Pass"..j,9+(j-1)%2*289,237+math.floor((j-1)/2)*115,279,104,"ffffff") edge(o,2,6)
 grad(o,t[5],t[6],t[7],65)
 art(o,"Watermark",16,176,2,99,99,20).ImageTransparency=.75
 art(o,"Icon",t[3],5,10,90,82,-10)
 label(o,"Title",t[1],91,5,180,26,19)
 label(o,"Info",t[2],91,31,180,20,13)
 price(o,118,61,126,t[4],nil,t[1],t[3])
end
for j,n in {"Cash","Speed"} do
 local y=467+(j-1)*202
 section(n,string.upper(n).." PACKS",y)
 for i=1,3 do
 local o=box(rail,n..i,9+193*(i-1),y+36,182,152,"ffffff") edge(o,2,7)
 if j==1 then grad(o,"ffbbec","f650ab","84159f",65) else grad(o,"a4faff","1aacff","384bd0",65) end
 local amount=({"10K","50K","250K"})[i].." "..n
 label(o,"Title",amount,0,4,182,23,17)
 for z=1,i do art(o,"Icon",j==1 and 9 or 13,49+(z-(i+1)/2)*24,30+math.abs(z-(i+1)/2)*5,84,70,(z-(i+1)/2)*16) end
 price(o,31,110,120,({49,199,699})[i],i==3 and "gold" or nil,amount,j==1 and 9 or 13)
 end
end

local result=box(root,"Reveal",-900,-1000,2760,2540,"04132b","TextButton")
result.BackgroundTransparency=.18 result.ZIndex=12 result.Visible=false
local stage=box(result,"Stage",900,1000,960,540)
art(stage,"Crystal",16,299,64,362,362).ImageTransparency=.75
label(stage,"Title","",130,49,700,53,32,"ffed82")
label(stage,"Info","",130,405,700,42,20)
label(stage,"Hint","Tap to return",130,459,700,28,15,"a6f7ff")
for i=1,10 do art(stage,"Prize"..i,1,375,133,210,220).Visible=false end
for i=1,32 do art(stage,"Spark"..i,i%2==0 and 16 or 15,470,260,20,20).Visible=false end
for i,t in {{0,1.4},{1.5,1.91},{2,2.94},{3,3.93},{4,5.94},{6,6.91}} do
 local snd=new(root,"Sound","Cue"..i,{SoundId="rbxassetid://102157020795513",Volume=i==2 and .22 or .52})
 snd.PlaybackRegionsEnabled=true snd.PlaybackRegion=NumberRange.new(t[1],t[2])
end
for _,o in {c:FindFirstChild(root.Name),c.Selector:FindFirstChild(launch.Name)} do if o then o:Destroy() end end
root.Parent=c launch.Parent=c.Selector
for _,o in {c.SurfShop,c.RoyalShop,c.Rebirth,c.Selector} do o.Visible=false end
game:GetService("ChangeHistoryService"):SetWaypoint("North Pole catalogue")
-- Restore the controller if rebuilding from the Studio command bar
local motion=new(root,"LocalScript","HolidayMotion")
motion.Source=[====[local root=script.Parent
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
]====]
game:GetService("ChangeHistoryService"):SetWaypoint("Holiday controller")
