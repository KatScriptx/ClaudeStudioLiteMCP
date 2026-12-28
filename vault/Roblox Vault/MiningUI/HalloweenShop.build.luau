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
 o.FontFace=Font.new("rbxasset://fonts/families/Montserrat.json",Enum.FontWeight.Heavy,Enum.FontStyle.Italic) o.Text=str o.TextColor3=C(col or "ffffff") o.TextSize=size
 new(o,"UIStroke","Ink",{Color=C("080b1c"),Thickness=math.max(1.1,size*.085)})
 return o
end
local rect={{13,10,295,300},{320,3,292,320},{642,9,287,306},{968,21,277,283},{44,328,226,303},{316,329,286,301},{619,367,312,240},{932,366,322,196},{0,656,316,269},{332,628,276,309},{651,631,263,300},{958,631,278,299},{21,940,280,314},{308,941,324,313},{678,935,205,311},{931,1005,323,197}}
local function art(p,n,i,x,y,w,h,rot)
 local o=box(p,n,x,y,w,h,nil,"ImageLabel")
 local t=rect[i]
 o.Image="rbxassetid://118864737511413"
 o.ImageRectOffset=V(math.round(t[1]*1024/1254),math.round(t[2]*1024/1254))
 o.ImageRectSize=V(math.floor(t[3]*1024/1254),math.floor(t[4]*1024/1254))
 o.Rotation=rot or 0 return o
end

local function scene(p,n,i,x,y,w,h)
 local o=box(p,n,x,y,w,h,"ffffff","ImageLabel")
 o.Image="rbxassetid://137593271959075" o.ImageRectOffset=V(0,({3,344,686})[i]) o.ImageRectSize=V(1024,333)
 edge(o,1.7,4) return o
end
local function glow(p,n,x,y,w,col)
 local o=box(p,n,x-w/2,y-w/2,w,w)
 for i=1,22 do
 local q=box(o,"Bloom",i*w/50,i*w/50,w-i*w/25,w-i*w/25,col)
 q.BackgroundTransparency=.984-i*.0028 new(q,"UICorner","Round",{CornerRadius=UDim.new(1,0)})
 end
 return o
end
local function button(p,n,x,y,w,h,style)
 local o=box(p,n,x,y,w,h,"ffffff","TextButton") edge(o,1.6,3)
 if style=="red" then grad(o,"ff9692","ff1f25","bd0000") elseif style=="gold" then grad(o,"ffffda","ffda63","ff9813") else grad(o,"eeff97","96ff06","25c500") end
 for j=1,math.floor((w-5)/10) do
 local stud=box(o,"Stud",j*10-6,h-10,5,5,"ffffff") grad(stud,"ffffff","ffffff","303030") stud.BackgroundTransparency=.82 end
 box(o,"Lip",2,h-3,w-4,2,"260012").BackgroundTransparency=.5
 box(o,"Edge",3,1,w-6,2,"ffffff").BackgroundTransparency=.18
 return o
end
local glyph=utf8.char(0xe002)
local function price(p,n,x,y,w,num,caption,count)
 local o=button(p,n,x,y,w,25,num==3499 and "gold")
 o:SetAttribute("Amount",num) o:SetAttribute("Hatches",count)
 local off=#tostring(num)*4
 label(o,"Robux",glyph,w/2-off-10,0,16,24,15)
 local t=label(o,"Price",tostring(num),w/2-off+7,0,off*2+3,24,14)
 t.Font=Enum.Font.GothamBlack
 if caption then label(o,"Quantity",caption,0,18,w,15,11).Font=Enum.Font.GothamBlack end
 return o
end
local root=box(nil,"HalloweenShop",0,0,960,540) root.ZIndex=50
local launch=button(nil,"Halloween",509,440,244,43,"gold")
art(launch,"Pumpkin",1,-9,-7,54,52,-9) label(launch,"Title","HALLOWEEN SHOP",41,0,200,43,18)
local bg=box(root,"Night",-900,-800,2760,2140,"ffffff","TextButton")
local sky=new(bg,"UIGradient","Sky",{Rotation=90})
local function stop(y,v) return ColorSequenceKeypoint.new((800+y)/2140,C(v)) end
sky.Color=ColorSequence.new({stop(-800,"010014"),stop(0,"070055"),stop(216,"160074"),stop(238,"06002b"),stop(319,"060015"),stop(1340,"020010")})
bg.BackgroundTransparency=.13
local hud=box(root,"Shop",16,241,69,69,nil,"TextButton")
art(hud,"Pumpkin",1,6,0,57,54,-6)
grad(label(hud,"Title","SHOP",0,46,69,23,19),"ffffff","ffd16f","ff7035")
local p=box(root,"Window",281,79,415,316,"ffffff") p.ZIndex=3 edge(p,2,2)
grad(p,"442019","743715","3f180d")
local inner=box(p,"Inlay",2,2,411,312) edge(inner,1,nil,"9d4916")
local h=scene(p,"Header",1,0,0,415,36) h.ZIndex=5
h.ImageRectOffset=V(0,135) h.ImageRectSize=V(1024,152)
for i=1,5 do local t=art(h,"Pattern",16,32+i*53,12,33,20) t.ImageColor3=C("a90000") t.ImageTransparency=.65 end
box(h,"Highlight",2,1,411,3,"ffffff").BackgroundTransparency=.35
glow(h,"Ember",5,15,92,"ff8735")
art(h,"Pumpkin",1,-18,-9,49,47,-8)
grad(label(h,"Title","HALLOWEEN SHOP",31,2,201,31,19),"ffffff","ffe195","ff970d")
local balance=box(h,"Balance",311,6,73,21,"1d0c0a") edge(balance,1,3)
art(balance,"Corn",4,-6,-2,21,23,-12)
label(balance,"Amount","250",14,0,42,21,14)
local plus=button(balance,"Add",54,2,16,17) label(plus,"Plus","+",0,-2,16,19,17)
local close=button(h,"Close",388,6,22,21,"red") label(close,"X","X",0,0,22,20,14).Font=Enum.Font.GothamBlack
for x=6,400,24 do for y=46,309,24 do
 local diamond=box(p,"Trellis",x,y,16,16) diamond.Rotation=45
 edge(diamond,1,nil,"381513") diamond.Ink.Transparency=.77
end end
local rail=box(p,"Catalogue",6,40,403,268,nil,"ScrollingFrame")
rail.ScrollBarThickness=0 rail.ScrollingDirection=Enum.ScrollingDirection.Y rail.CanvasSize=D(0,408) rail.ClipsDescendants=true
local hero=scene(rail,"Block",1,7,7,390,125)
grad(label(hero,"Title","HALLOWEEN BLOCK",76,3,214,25,16),"ffffff","ffdc69","ff8a0e")
glow(hero,"Aura",49,64,120,"ffff9a")
art(hero,"Chest",2,9,16,79,89,-6)
for i=1,5 do
 local o=box(hero,"Tile"..i,96+(i-1)*57,30,53,51,"ffffff") edge(o,1.55,4)
 local col=i==5 and {"fff679","ff9910"} or i==4 and {"9c36b6","3d073f"} or {"2793bc","035083"}
 grad(o,col[1],"242136",col[2],65)
 local widths={54,47,34,44,54}
 local ht=({45,54,56,54,68})[i]
 art(o,"Pet",8+i,(53-widths[i])/2,48-ht,widths[i],ht)
end
label(hero,"OldPrice",glyph.." 5,999",92,78,78,13,11)
box(hero,"Strike",93,84,71,2,"e00019").Rotation=10
for i,n in {3499,799,249,99} do
 price(hero,"Bundle"..i,({95,174,247,316})[i],92,({76,69,65,65})[i],n,({"50 Eggs","3 Eggs","3 Eggs","1 Egg"})[i],({50,3,3,1})[i])
end
local function section(n,y,col)
 local f=box(rail,n,7,y,390,20,"ffffff")
 grad(f,col,col,col,0)
 f.Tint.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.5,.3),NumberSequenceKeypoint.new(1,1)})
 label(f,"Title",n:upper(),0,0,390,20,13)
 for _,x in {111,250} do art(f,"Bat",16,x,4,29,12) end
end
section("Gamepasses",141,"bd1398")
for i,t in {"X2 UPGRADE","X2 MAGNET"} do
 local o=scene(rail,"Pass"..i,2,7+(i-1)*197,165,190,94) o.ImageRectOffset=V(0,344) o.ImageRectSize=V(753,333)
 art(o,"Icon",4+i,8,12,60,72,-12)
 grad(label(o,"Title",t,61,5,124,25,17),"ffffd2","ffdd43","ff980a")
 local info=label(o,"Info","Insert upgrade\ndescription here",67,28,122,36,13)
 info.TextXAlignment=Enum.TextXAlignment.Left
 price(o,"Buy",89,64,94,540)
end
section("Candy",263,"eaaa33")
for i=1,3 do
 local o=scene(rail,"Pack"..i,3,7+(i-1)*132,287,125,108) o.ImageRectOffset=V(306,685) o.ImageRectSize=V(408,334)
 label(o,"Title","500 CANDY",0,2,125,28,16)
 art(o,"Icon",4,34,24,57,62,-8)
 price(o,"Buy",7,90,111,540)
end
local props=box(root,"Scenery",0,0,960,540)
art(props,"Branch",14,194,123,106,89)
box(props,"Web",215,154,1,86,"a78ac7")
art(props,"Spider",7,195,223,42,36)
glow(props,"Fire",241,189,83,"ff7618")
art(props,"Lantern",15,227,163,29,44)
art(props,"Bat",8,673,329,69,38,21)
glow(props,"Halo",730,77,113,"ffe981")
art(props,"Moon",3,705,46,55,60,11)
local rand=Random.new(34)
for i=1,8 do
 local arc=box(props,"Arc"..i,489,237,0,0) arc.Rotation=({-25,25,71,109,155,205,252,293})[i]
 
 local radius=(i==3 or i==4 or i==7 or i==8) and 199 or 145
 local pos=V(-33,-radius)
 for j=1,10 do
 local to=V(-33+j*8,-radius-42*math.sin(j*math.pi/10)+rand:NextInteger(-9,8))
 local mid=(pos+to)*.5
 local line=box(arc,"Bolt",mid.X-(to-pos).Magnitude/2,mid.Y-1.5,(to-pos).Magnitude+2,3,"ffcca5")
 line.BackgroundTransparency=.26
 new(line,"UIStroke","Fire",{Color=C("ff7039"),Thickness=2,Transparency=.76})
 line.Rotation=math.deg(math.atan2(to.Y-pos.Y,to.X-pos.X))
 pos=to
 end
end

for j=1,25 do
 local v=box(props,"Cinder",rand:NextInteger(194,748),rand:NextInteger(105,406),2,2,"ffd087")
 v.Rotation=45
end
local intro=box(root,"Intro",0,0,960,540) intro.Visible=false intro.ZIndex=9
glow(intro,"Aura",480,252,257,"ff921a")
art(intro,"Pumpkin",1,418,183,124,133)
local flash=box(root,"Flash",-900,-800,2760,2140,"ffbe72") flash.BackgroundTransparency=1 flash.ZIndex=20
local stage=box(root,"Hatch",0,0,960,540) stage.ZIndex=12 stage.Visible=false
box(stage,"Veil",-900,-800,2760,2140,"100021","TextButton").BackgroundTransparency=.2
for i=1,55 do
 local o=box(stage,"Star",rand:NextInteger(-110,1070),rand:NextInteger(0,540),2,2,"fffad7") o.Rotation=45
end
glow(stage,"Halo",480,109,281,"ffd268")
art(stage,"Moon",3,426,49,108,117)
for i=1,3 do
 local lane=box(stage,"Lane"..i,480+(i-2)*202,280,0,0)
 local burst=box(lane,"Burst",0,0,0,0)
 glow(burst,"Aura",0,0,188,"40dfff")
 for j=1,24 do
 local a=j*math.pi/12
 local ray=box(burst,"Ray",39*math.cos(a)-41,39*math.sin(a)-3,82,6,"68eaff")
 ray.Rotation=math.deg(a)
 new(ray,"UIGradient","Fade",{Transparency=NumberSequence.new(.48,1)})
 end
 art(lane,"Prize",2,-48,-48,96,96)
 label(lane,"Title","Pumpkin Crawler",-102,85,204,26,18)
 label(lane,"Rarity","RARE",-97,111,194,20,13,"42ddff")
end
label(stage,"Hint","TAP TO COLLECT",303,446,354,24,12)
local batch=box(stage,"Batch",105,172,750,280) batch.Visible=false
for j=1,50 do art(batch,"Item"..j,9,(j-1)%10*75,math.floor((j-1)/10)*55,55,53) end
for i,t in {{.49,2.97},{4.53,14.39},{22.54,30.08},{15.95,17.45},{14.45,15.55},{30.52,32.03},{.19,.39},{13.25,14.4}} do
 local a=new(root,"Sound","Cue"..i,{SoundId="rbxassetid://103664758738129",Volume=.53})
 a.PlaybackRegionsEnabled=true a.PlaybackRegion=NumberRange.new(t[1],t[2])
end
local old=c:FindFirstChild("HalloweenShop") if old then old:Destroy() end
local prev=c.Selector:FindFirstChild("Halloween") if prev then prev:Destroy() end
root.Parent=c launch.Parent=c.Selector
c.Selector.Christmas.Position=D(340,461)
c.ChristmasShop.Visible=false c.Selector.Visible=false
local other=c.ChristmasShop.HolidayMotion
other.Source=other.Source:gsub("task%.defer%(open%)","root.Visible=false")
game:GetService("ChangeHistoryService"):SetWaypoint("Moonlit shop elements")
local group=Instance.new("Frame") group.Name="ShopScale" group.BackgroundTransparency=1 group.Size=UDim2.fromOffset(960,540) group.AnchorPoint=Vector2.new(.5,.5) group.Position=UDim2.fromOffset(480,306) group.ZIndex=3 group.Parent=root
local size=Instance.new("UIScale",group) size.Scale=1.24
root.Window.Parent=group root.Scenery.Parent=group
local motion=new(root,"LocalScript","MoonlitMotion")
motion.Source=[====[local root=script.Parent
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
]====]
