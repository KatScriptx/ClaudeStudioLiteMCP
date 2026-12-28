local ui=script.Parent
local api=game.ReplicatedStorage:WaitForChild("DeepMineAction")
local TS=game:GetService("TweenService")
local input=game:GetService("UserInputService")
local atlas,bank="103297079144592","104019250869530"
local C=Color3.fromHex
local D=UDim2.fromOffset
local mid=Vector2.new(.5,.5)
local function new(k,p,t)
 local o=Instance.new(k)
 for a,b in pairs(t) do o[a]=b end
 o.Parent=p return o
end
local function tw(o,d,t,e)
 local a=TS:Create(o,TweenInfo.new(d,e or Enum.EasingStyle.Quad,Enum.EasingDirection.Out),t)
 a:Play() return a
end
local function rim(o,w,r)
 new("UICorner",o,{CornerRadius=UDim.new(0,r or 9)})
 if w>0 then new("UIStroke",o,{Color=C("100e20"),Thickness=w,ApplyStrokeMode=Enum.ApplyStrokeMode.Border}) end
end
local function box(p,x,y,w,h,a,b,k,line)
 local o=new(k or "Frame",p,{Size=D(w,h),Position=D(x,y),BorderSizePixel=0,BackgroundColor3=C(b and "ffffff" or a or "ffffff"),BackgroundTransparency=a and 0 or 1})
 if a then rim(o,line or 4) end
 if b then new("UIGradient",o,{Rotation=90,Color=ColorSequence.new(C(a),C(b))}) end
 return o
end
local function txt(p,t,x,y,w,h,size,col)
 local o=new("TextLabel",p,{BackgroundTransparency=1,Size=D(w,h),Position=D(x,y),Font=Enum.Font.FredokaOne,Text=t,TextColor3=C(col or "ffffff"),TextSize=size})
 new("UIStroke",o,{Thickness=math.clamp(size*.09,1.6,4),Color=C("130e20")})
 return o
end
local function icon(p,i,x,y,s)
 if atlas=="0" then return txt(p,({"⛏","⛏","⛏","⛏","💰","⭐","🪙","🧪","💎"})[i],x,y,s,s,s*.68,({"ddddff","54eaff","cf68ff","ff8013"})[i]) end
 return new("ImageLabel",p,{Name="Art"..i,BackgroundTransparency=1,Size=D(s,s),Position=D(x,y),Image="rbxassetid://"..atlas,ImageRectOffset=Vector2.new(({1,339,675})[(i-1)%3+1],({1,341,686})[math.ceil(i/3)]),ImageRectSize=Vector2.new(({336,333,348})[(i-1)%3+1],({334,340,337})[math.ceil(i/3)])})
end
local sounds={}
for i=0,5 do
 sounds[i]=new("Sound",ui,{Name="Cue"..i,SoundId=bank=="0" and "rbxasset://sounds/electronicpingshort.wav" or "rbxassetid://"..bank,Volume=i==0 and .16 or .45})
end
if bank~="0" then
 task.spawn(function() game:GetService("ContentProvider"):PreloadAsync({sounds[0]}) end)
end
local function cue(i)
 local o=sounds[i] o:Stop()
 o.PlaybackSpeed=bank=="0" and ({1.8,1.2,.8,1.5,1,.6})[i+1] or 1
 if bank~="0" then
  o.PlaybackRegionsEnabled=true
  o.PlaybackRegion=NumberRange.new(i,i+.995)
 end
 o.TimePosition=bank=="0" and 0 or i
 o:Play()
 local id=(o:GetAttribute("Sequence") or 0)+1 o:SetAttribute("Sequence",id)
 task.delay(i==4 and .99 or .65,function() if o:GetAttribute("Sequence")==id then o:Stop() end end)
end
local function btn(p,name,x,y,w,h,a,b,fn)
 local o=box(p,x+w/2,y+h/2,w,h,a,b,"TextButton",3)
 o.Name=name o.AnchorPoint=mid o.Text="" o.AutoButtonColor=false
 local sc=new("UIScale",o,{})
 local function set(n) tw(sc,.11,{Scale=n*(o:GetAttribute("Base") or 1)}) end
 o.MouseEnter:Connect(function() set(1.045) cue(0) end)
 o.MouseLeave:Connect(function() set(1) end)
 o.MouseButton1Down:Connect(function() set(.92) end)
 o.MouseButton1Up:Connect(function() set(1) end)
 o.Activated:Connect(fn)
 return o
end
local function rays(p,w,h)
 local clip=box(p,0,0,w,h) clip.ClipsDescendants=true
 for j=0,11 do
 local ray=box(clip,math.min(98,w*.45)-9,h*.48-250,18,500,"ffffff",nil,nil,0)
 ray.Rotation=j*15 ray.BackgroundTransparency=.91
 end
end
local function shine(o,w)
 local a=box(o,4,3,w-8,5,"ffffff",nil,nil,0) a.BackgroundTransparency=.52
end
local function action(p,key,label,x,y,w,h,fn,blue)
 local o=btn(p,key,x,y,w,h,blue and "61ecff" or "caff21",blue and "1684ff" or "37c809",fn)
 shine(o,w) txt(o,label,0,0,w,h,24) return o
end
local s=api:InvokeServer("sync")
local page,show,draw,send
local busy=false
local hud=box(ui,0,0,1,1)
local shade=box(ui,0,0,1,1,"08091e",nil,"TextButton",0)
shade.Text="" shade.AutoButtonColor=false shade.Size=UDim2.fromScale(1,1) shade.Visible=false
local panel=box(ui,0,0,780,470,"343356","15162b")
panel.Name="Window" panel.AnchorPoint=mid panel.Visible=false
local scale=new("UIScale",panel,{})
local bar=box(panel,-3,-2,786,85)
local body=box(panel,0,89,780,375)
local wallet=box(hud,0,0,198,54,"383259","151528")
icon(wallet,7,-8,-5,64)
local balance=txt(wallet,"",52,0,140,54,29,"ffdf45")
local nav=box(hud,0,0,100,322)
local mine=btn(hud,"Mine",0,0,210,66,"ffe642","ff7914",function() send("mine") end)
shine(mine,210)
local mineText=txt(mine,"Mine",57,0,148,66,26)
local current
local toast=txt(ui,"",0,0,600,50,32,"ffec56") toast.AnchorPoint=mid toast.Visible=false
local hs=new("UIScale",nav,{}) local ws=new("UIScale",wallet,{}) local ms=mine:FindFirstChildOfClass("UIScale") local ns=new("UIScale",toast,{})
local function resize()
 local v=ui.AbsoluteSize
 local z=math.min(1,(v.X-32)/800,(v.Y-68)/500)
 scale.Scale=math.max(.25,z)
 local a=math.clamp(math.min(v.Y/565,v.X/680),.55,1)
 hs.Scale=a ws.Scale=a ms.Scale=a mine:SetAttribute("Base",a) ns.Scale=math.min(1,v.X/620)
 nav.Position=D(18,(v.Y-320*a)/2)
 wallet.Position=D(v.X-215*a,15)
 mine.Position=D(v.X/2,v.Y-56*a)
end
ui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize) resize()
local names={"Pickaxes","Shop","Rebirth"}
local colors={{"37edff","1373f7"},{"ffde23","ff7810"},{"ff73ff","9233fa"}}
for i,n in ipairs(names) do
 local o=btn(nav,n,0,(i-1)*108,88,86,colors[i][1],colors[i][2],function() show(i) end)
 shine(o,88) icon(o,({2,5,6})[i],5,-8,78) txt(o,n,-13,58,114,35,22)
end
local function refresh()
 balance.Text=tostring(s.cash)
 if current then current:Destroy() end
 current=icon(mine,s.tool,-5,-9,78)
 mineText.Text="Mine  +"..(({25,65,140,350})[s.tool]*(s.level+1)*(s.boost>0 and 2 or 1)+s.bonus)
end
local function notify(t,fx)
 toast.Text=t toast.TextColor3=C(fx==2 and "ff6978" or "fff05c")
 toast.Visible=true toast.Position=UDim2.fromScale(.5,.14)
 tw(toast,.22,{Position=UDim2.fromScale(.5,.09)},Enum.EasingStyle.Back)
 local id=os.clock() toast:SetAttribute("Stamp",id)
 task.delay(1.5,function() if toast:GetAttribute("Stamp")==id then toast.Visible=false end end)
end
local headerCash
local confirm=false
send=function(act,i)
 if busy then return end busy=true
 local ok,result,msg,fx=pcall(function() return api:InvokeServer(act,i) end)
 busy=false
 if not ok then notify("Please try again",2) return end
 s=result refresh() if headerCash then headerCash.Text=tostring(s.cash) end confirm=false
 if page then draw(false) end
 if msg then cue(fx) notify(msg,fx) end
 if fx==3 and msg then
 local badge=icon(ui,act=="pick" and i or act=="boost" and 8 or 9,0,0,104)
 badge.AnchorPoint=mid badge.Position=UDim2.fromScale(.5,.48)
 local pop=new("UIScale",badge,{Scale=.15})
 tw(pop,.22,{Scale=1.25},Enum.EasingStyle.Back)
 task.delay(.36,function() tw(pop,.16,{Scale=.01}) game.Debris:AddItem(badge,.18) end)
 end
 if fx==4 then
 for j=1,36 do
 local a=box(ui,0,0,9,16,({"ffe626","36faff","ff54cf","90ff34"})[j%4+1],nil,nil,0)
 a.Position=UDim2.fromScale(math.random(),-.08)
 tw(a,1+math.random(),{Position=UDim2.fromScale(math.random(),1.2),Rotation=math.random(-480,480)},Enum.EasingStyle.Quad)
 game.Debris:AddItem(a,2.1)
 end end
end
local function card(x,y,w,h,a,b,delay)
 local o=box(body,x,y,w,h,a,b,nil,3)
 rays(o,w,h) shine(o,w)
 if delay then o.Position=D(x,y+28) task.delay(delay,function() if o.Parent then tw(o,.24,{Position=D(x,y)},Enum.EasingStyle.Back) end end) end
 return o
end
draw=function(animate)
 body:ClearAllChildren()
 if page==1 then
 local palettes={{"aabfd9","465882"},{"34f6ff","0955da"},{"ee68ff","6d1ecb"},{"ffaf15","cc2111"}}
 for i,n in ipairs({"Iron","Glacier","Amethyst","Inferno"}) do
 local c=card(17+(i-1)*190,11,176,345,palettes[i][1],palettes[i][2],animate and i*.045)
 txt(c,n,0,8,176,43,30)
 local art=icon(c,i,7,53,162)
 if animate then art.Rotation=-14 tw(art,.4,{Rotation=0},Enum.EasingStyle.Back) end
 txt(c,"+"..({25,65,140,350})[i],0,210,176,39,34,"ffe948")
 txt(c,"coins per hit",0,246,176,26,19)
 action(c,"Item"..i,s.tool==i and "Equipped" or s.owned[i] and "Equip" or tostring(({0,350,950,2800})[i]),10,281,156,52,function() if s.tool~=i then send("pick",i) end end,s.tool==i)
 if not s.owned[i] then icon(c,7,17,292,31) end
 end
 elseif page==2 then
 local c=card(16,10,748,173,"ff9e10","ac1b19",animate and .03)
 icon(c,4,3,-6,185)
 txt(c,"Inferno Pickaxe",180,18,370,60,43,"ffed65")
 txt(c,"350 coins per hit",183,80,350,42,28)
 txt(c,"Highest base power",185,121,345,30,21,"ffecb0")
 action(c,"Inferno",s.tool==4 and "Equipped" or s.owned[4] and "Equip" or "2,800",550,59,177,60,function() if s.tool~=4 then send("pick",4) end end,s.tool==4)
 if not s.owned[4] then icon(c,7,559,72,34) end
 for i=1,2 do
 local boost=i==1
 local a=card(boost and 16 or 397,198,367,158,boost and "42eb70" or "37eaff",boost and "007638" or "2547ca",animate and i*.07)
 icon(a,i+7,3,14,125)
 txt(a,boost and "Double Strike" or "Gem Charm",115,9,246,39,29)
 txt(a,boost and "2x for 20 hits" or "+25 every hit",115,49,246,25,21)
 local owned=not boost and s.bonus>0
 action(a,"Offer"..i,owned and "Active" or boost and "200" or "500",153,90,186,52,function() if not owned then send(boost and "boost" or "rune") end end,owned)
 if not owned then icon(a,7,166,100,33) end
 if boost and s.boost>0 then txt(a,s.boost.." left",0,120,135,27,20) end
 end
 else
 local cost=1000*(s.level+1)
 for i=1,2 do
 local n=s.level+i-1
 local a=card(i==1 and 20 or 420,12,340,130,i==1 and "737cab" or "e467ff",i==1 and "353958" or "7220d1",animate and i*.06)
 icon(a,6,6,8,112)
 txt(a,"Rebirth "..n,114,12,218,46,30)
 txt(a,(n+1).."x coins",113,55,219,55,36,"ffec53")
 end
 txt(body,">",355,30,70,90,55)
 txt(body,"Resets coins, pickaxes, boosts and charms.",0,152,780,41,25)
 local track=box(body,54,201,672,48,"101123")
 local fill=box(track,0,0,0,48,"c5ff28","3fbb0c",nil,0)
 tw(fill,.34,{Size=D(672*math.min(1,s.cash/cost),48)})
 txt(track,s.cash.." / "..cost.." coins",0,0,672,48,26)
 action(body,"Ascend",confirm and "Confirm reset" or "Rebirth",210,271,360,73,function()
 if s.cash<cost then notify("Need "..(cost-s.cash).." more coins",2) cue(2)
 elseif confirm then send("rebirth",s.level)
 else confirm=true cue(1) draw(false) end end)
 end
end
local serial=0
show=function(i)
 serial+=1 local id=serial confirm=false page=i
 if not i then
 hud.Visible=true
 cue(2) tw(panel,.14,{Position=UDim2.fromScale(.5,.57)})
 tw(shade,.14,{BackgroundTransparency=1})
 task.delay(.14,function() if serial==id then panel.Visible=false shade.Visible=false end end) return
 end
 hud.Visible=false cue(1) shade.Visible=true shade.BackgroundTransparency=1
 tw(shade,.18,{BackgroundTransparency=.4})
 bar:ClearAllChildren()
 local h=box(bar,0,0,786,85,colors[i][1],colors[i][2])
 for x=12,762,27 do for y=12,66,27 do
 local stud=box(h,x,y,14,14,"ffffff",nil,nil,0) stud.UICorner.CornerRadius=UDim.new(0,2) stud.BackgroundTransparency=.88
 end end
 shine(h,786) icon(h,({2,5,6})[i],9,-7,96)
 txt(h,names[i],110,1,330,80,49).TextXAlignment=Enum.TextXAlignment.Left
 icon(h,7,500,14,56)
 headerCash=txt(h,tostring(s.cash),554,12,136,58,30,"fff5a7")
 local close=btn(h,"Close",710,10,65,65,"ff646c","e50932",function() show(nil) end)
 txt(close,"X",0,0,65,65,41)
 panel.Position=UDim2.fromScale(.5,.61) panel.Visible=true
 tw(panel,.25,{Position=UDim2.fromScale(.5,.51)},Enum.EasingStyle.Back)
 draw(true)
end
shade.Activated:Connect(function() show(nil) end)
panel.Active=true
input.InputBegan:Connect(function(k,used)
 if used then return end
 if k.KeyCode==Enum.KeyCode.ButtonB or k.KeyCode==Enum.KeyCode.Q then if page then show(nil) end end
end)
refresh()

