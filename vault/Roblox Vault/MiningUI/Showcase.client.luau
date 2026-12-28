local ui=script.Parent
local mining=ui.Parent:WaitForChild("DeepMine")
local TS=game:GetService("TweenService")
local UIS=game:GetService("UserInputService")
local D=UDim2.fromOffset
local V=Vector2.new
local C=Color3.fromHex
local centre=V(.5,.5)
local function make(k,p,t)
 local o=Instance.new(k)
 for a,b in pairs(t) do o[a]=b end
 o.Parent=p return o
end
local function motion(o,d,t,style)
 local m=TS:Create(o,TweenInfo.new(d,style or Enum.EasingStyle.Quart,Enum.EasingDirection.Out),t)
 m:Play() return m
end
local function rect(p,x,y,w,h,color,kind)
 local o=make(kind or "Frame",p,{BackgroundTransparency=color and 0 or 1,BackgroundColor3=C(color or "ffffff"),Position=D(x,y),Size=D(w,h),BorderSizePixel=0})
 return o
end
local function label(p,str,x,y,w,h,s,c)
 local o=rect(p,x,y,w,h,nil,"TextLabel")
 o.Font=Enum.Font.GothamBlack o.Text=str o.TextSize=s o.TextColor3=C(c or "ffffff")
 make("UIStroke",o,{Thickness=math.max(1,s*.09),Color=C("070812")})
 return o
end
local sheets={{"91360638510990",170,66,1.5},{"124581522790753",204,60,1.8},{"132270841836458",0,0,1.5},{"75044311778212",268,150,2}}
local function art(p,n,sx,sy,w,h,x,y,dw,dh)
 local a=sheets[n] local f=a[4]
 local o=rect(p,x,y,dw or w,dh or h,nil,"ImageLabel")
 o.Image="rbxassetid://"..a[1]
 o.ImageRectOffset=V(math.round((sx-a[2])*f),math.round((sy-a[3])*f))
 o.ImageRectSize=V(math.round(w*f),math.round(h*f))
 return o
end
local sounds={}
for i,b in ipairs({{0,.24},{1,2.18},{3,3.95},{4,6.48},{7,9.15}}) do
 local s=make("Sound",ui,{Name="ReferenceCue"..i,SoundId="rbxassetid://99376809067354",Volume=i==1 and .26 or .47,PlaybackRegionsEnabled=true,PlaybackRegion=NumberRange.new(b[1],b[2])})
 sounds[i]=s
end
local function cue(i)
 local s=sounds[i] s:Stop() s.TimePosition=s.PlaybackRegion.Min s:Play()
end
local function target(o,name,fn,grow)
 o.Name=name
 local pos=o.Position local sz=o.Size
 o.AnchorPoint=centre o.Position=pos+D(sz.X.Offset/2,sz.Y.Offset/2)
 local scale=make("UIScale",o,{})
 local b=rect(o,0,0,sz.X.Offset,sz.Y.Offset,nil,"TextButton") b.Text="" b.Name="Press" b.AutoButtonColor=false b.ZIndex=5
 b.MouseEnter:Connect(function() cue(1) motion(scale,.12,{Scale=grow or 1.06}) end)
 b.MouseLeave:Connect(function() motion(scale,.12,{Scale=1}) end)
 b.MouseButton1Down:Connect(function() motion(scale,.065,{Scale=.94}) end)
 b.MouseButton1Up:Connect(function() motion(scale,.13,{Scale=1},Enum.EasingStyle.Back) end)
 b.Activated:Connect(fn)
 return o
end
local function arrive(o,dx,dy,delay,angle)
 local dest=o.Position o.Position=dest+D(dx,dy) o.Rotation=angle or 0
 local t=make("UIScale",o,{Scale=.001})
 task.delay(delay,function()
 if not o.Parent then return end
 motion(t,.24,{Scale=1},Enum.EasingStyle.Back)
 motion(o,.31,{Position=dest,Rotation=0},Enum.EasingStyle.Back)
 end)
end
local bg=rect(ui,0,0,1,1,"060a1e") bg.Size=UDim2.fromScale(1,1)
local stage=rect(ui,0,0,960,540) stage.AnchorPoint=centre stage.Position=UDim2.fromScale(.5,.5)
local zoom=make("UIScale",stage,{})
local blur=make("BlurEffect",workspace.CurrentCamera,{Size=0,Name="ShowcaseBlur"})
local function resize() local a=ui.AbsoluteSize zoom.Scale=math.min(a.X/960,a.Y/540) end
ui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize) resize()
local view,open,back
local idx=0
local generation=0
local cash,tier=0,1
local function notice(msg,good)
 local old=stage:FindFirstChild("Notice") if old then old:Destroy() end
 local t=label(stage,msg,160,26,640,35,18,good and "adff42" or "ffffff") t.ZIndex=20 t.Name="Notice"
 motion(t,.22,{Position=D(160,46)},Enum.EasingStyle.Back)
 game.Debris:AddItem(t,1.8)
end
local function spotlight(o,msg)
 if stage:FindFirstChild("Focus") then return end
 local s=rect(stage,-1000,-1000,2960,2540,"040418","TextButton") s.Text="" s.AutoButtonColor=false s.ZIndex=10 s.Name="Focus"
 s.BackgroundTransparency=1 motion(s,.16,{BackgroundTransparency=.22})
 local ring=rect(s,1480,1270,20,20) ring.AnchorPoint=centre
 make("UICorner",ring,{CornerRadius=UDim.new(1,0)})
 local line=make("UIStroke",ring,{Color=C("ffe967"),Thickness=4})
 motion(ring,.62,{Size=D(430,430)}) motion(line,.62,{Transparency=1})
 local item=o:Clone() item:ClearAllChildren() item.Parent=s item.AnchorPoint=centre item.Position=D(1480,1260) item.Rotation=-14
 local a=make("UIScale",item,{Scale=.04})
 motion(a,.39,{Scale=math.min(310/item.Size.X.Offset,320/item.Size.Y.Offset)},Enum.EasingStyle.Back)
 motion(item,.41,{Rotation=0})
 label(s,msg,1080,1440,800,32,21,"ffed6d")
 label(s,"Click to return",1080,1475,800,23,14)
 cue(5)
 local function done() if s.Parent then s:Destroy() end end
 s.Activated:Connect(done) task.delay(2.3,done)
end
local function scroll(p,x,y,w,h,cw,ch)
 local f=rect(p,x,y,w,h,nil,"ScrollingFrame") f.CanvasSize=D(cw,ch) f.ScrollBarThickness=0 f.ClipsDescendants=true
 f.ScrollingDirection=cw>w and Enum.ScrollingDirection.X or Enum.ScrollingDirection.Y
 return f
end
local function closeBtn(p,n,x,y,w,h)
 target(art(p,n,x,y,w,h,x,y),"Close",function() back() end)
end
local charge=make("Sound",ui,{SoundId="rbxassetid://107500907578900",Volume=.35,Name="Unlock"})
local function unlock(i,n,poster)
 if stage:FindFirstChild("Focus") then return end
 local layer=rect(stage,-1000,-1000,2960,2540,"090d1b","TextButton")
 layer.Text="" layer.AutoButtonColor=false layer.ZIndex=10 layer.Name="Focus"
 local shell=rect(layer,1480,1270,340,336) shell.AnchorPoint=centre
 local function board(parent)
 if i==4 then
 local o=poster:Clone() o:ClearAllChildren() o.Position=D(67,6) o.Size=D(206,324) o.Parent=parent return o
 end
 return make("ImageLabel",parent,{Size=D(340,336),BackgroundTransparency=1,Image="rbxassetid://92190187106232",ImageRectOffset=V((i-1)*340,25),ImageRectSize=V(340,336)})
 end
 local silhouette=board(shell) silhouette.ImageColor3=C("39436a")
 local mask=rect(shell,0,336,340,0) mask.AnchorPoint=V(0,1) mask.ClipsDescendants=true
 local obj=board(mask) obj.AnchorPoint=V(0,1) obj.Position=UDim2.new(0,i==4 and 67 or 0,1,i==4 and -6 or 0)
 local edge=rect(shell,42,334,256,4,"fff3a9")
 make("UIGradient",edge,{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.5,0),NumberSequenceKeypoint.new(1,1)})})
 charge:Play()
 local function finish() if layer.Parent then charge:Stop() layer:Destroy() end end
 layer.Activated:Connect(finish)
 motion(mask,2.1,{Size=D(340,336)},Enum.EasingStyle.Linear)
 motion(edge,2.1,{Position=D(42,0)},Enum.EasingStyle.Linear)
 task.delay(2.08,function()
 if not layer.Parent then return end
 edge:Destroy()
 local flash=rect(layer,0,0,2960,2540,"ffffff") flash.BackgroundTransparency=.23
 motion(flash,.35,{BackgroundTransparency=1})
 local r=rect(layer,1480,1270,40,40) r.AnchorPoint=centre
 make("UICorner",r,{CornerRadius=UDim.new(1,0)})
 local l=make("UIStroke",r,{Color=C("ffffff"),Thickness=3})
 motion(r,.65,{Size=D(570,570)}) motion(l,.65,{Transparency=1})
 label(layer,"NEW BOARD UNLOCKED",1180,1048,600,44,26)
 label(layer,string.upper(n).." BOARD",1180,1440,600,42,32)
 label(layer,"+250% BOOST",1180,1484,600,23,16,"efffa1")
 label(layer,"CLICK TO CONTINUE",1180,1514,600,17,11)
 local sc=make("UIScale",shell,{Scale=.78}) motion(sc,.4,{Scale=1},Enum.EasingStyle.Back)
 TS:Create(shell,TweenInfo.new(1.2,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Position=D(1480,1261),Rotation=3}):Play()
 end)
end
local function surf(p)
 local f=rect(p,208,113,564,311,"202334")
 make("UIStroke",f,{Thickness=2,Color=C("060716")})
 art(p,1,170,322,39,101,170,322)
 art(p,1,772,319,33,70,772,319)
 art(p,1,208,66,565,88,208,66)
 closeBtn(p,1,736,120,28,28)
 local row=scroll(p,214,158,552,259,680,259) row.Name="BoardRail"
 for i,n in ipairs({"Molten","Shark","Kraken","Thunder"}) do
 local x=13+(i-1)*165.5
 local sx=i==4 and 480 or ({227,392.5,558})[i]
 local sy=i==4 and 0 or 163
 local sheet=i==4 and 3 or 1
 local tile=rect(row,x,5,156,246)
 local poster=art(tile,sheet,sx,sy,156,246,0,0)
 local buy=art(tile,1,398.5,361,144,42,6,198)
 target(buy,n,function() unlock(i,n,poster) end,1.045)
 arrive(tile,32,0,.07*i)
 end
 local function move(dx) motion(row,.27,{CanvasPosition=V(math.clamp(row.CanvasPosition.X+dx,0,128),0)}) end
 row.MouseWheelForward:Connect(function() move(-128) end)
 row.MouseWheelBackward:Connect(function() move(128) end)
 local edge=rect(p,773,319,30,66,nil,"TextButton") edge.Text="" edge.Activated:Connect(function() move(128) end)
 local left=rect(p,171,356,37,58,nil,"TextButton") left.Text="" left.Activated:Connect(function() move(-128) end)
end
local deadline=os.clock()+45132
local function royal(p)
 local shell=rect(p,274,70,485,388,"1e2031")
 make("UIStroke",shell,{Thickness=2,Color=C("070812")})
 local list=scroll(p,204,109,554,346,554,950) list.Name="Catalogue"
 local function product(parent,n,sx,sy,w,h,x,y,title,src)
 local b=art(parent,n,sx,sy,w,h,x,y)
 target(b,title,function() spotlight(src or b,title.."   •   Preview") end,1.045)
 end
 local banner=rect(list,0,0,554,181)
 local hero=art(banner,2,204,109,554,181,0,0)
 local patch=rect(banner,80,154,8,9,"1f2030")
 local counter=rect(banner,454,17,77,18,"3a1420")
make("UICorner",counter,{CornerRadius=UDim.new(0,4)})
local clock=label(counter,"",0,0,77,18,15,"ff536a")
task.spawn(function()
 while banner.Parent do
 local secs=math.max(0,math.floor(deadline-os.clock()))
 clock.Text=string.format("%02d:%02d:%02d",math.floor(secs/3600),math.floor(secs/60)%60,secs%60)
 task.wait(.25)
 end
end)
local egg=art(banner,2,299,138,93,107,95,29)
 for j,b in ipairs({{354,100,"50 Eggs"},{459,87,"10 Eggs"},{551,87,"3 Eggs"},{644,87,"1 Egg"}}) do
 product(banner,2,b[1],246,b[2],35,b[1]-204,137,b[3],egg)
 end
 arrive(banner,140,0,.08)
 art(list,2,276,290,482,37,72,181)
 for i,x in ipairs({289,521}) do
 local block=rect(list,x-204,219,224,123)
 local pass=art(block,2,x,328,224,123,0,0)
 product(block,2,x+81,414,130,35,81,86,i==1 and "2x Growth" or "2x Money",pass)
 arrive(block,180,0,.13+.06*i)
 end
 for j=0,1 do
 local yy=350+j*296
 local sect=rect(list,73,yy,480,293)
 local oy=j*440/1.5
 art(sect,3,0,oy,480,40,0,0)
 for i,d in ipairs({{12,42,148,122},{166,42,148,122},{320,42,148,122},{12,169,148,122},{164,169,304,122}}) do
 local x,y,w,h=unpack(d)
 local card=art(sect,3,x,oy+y,w,h,x,y)
 target(card,"Pack"..j..i,function() spotlight(card,j==0 and "Speed pack" or "Cash pack") end,1.025)
 end
 end
 art(p,2,250,60,512,49,250,60)
 closeBtn(p,2,724,75,29,29)
end
local function rebirth(p)
 local shell=rect(p,270,152,419,285,"0b0c10") shell.BackgroundTransparency=.42
 make("UIStroke",shell,{Thickness=2,Color=C("030408")})
 art(p,4,270,151,420,51,270,151)
 closeBtn(p,4,641,151,49,49)
 local detail=rect(p,281,212,398,78,"0a0b0d") detail.BackgroundTransparency=.2
 make("UIStroke",detail,{Thickness=1.5})
 local function tag(str,x,y,w,h,size,col)
 local a=label(p,str,x,y,w,h,size,col) a.Font=Enum.Font.GothamBlack return a
 end
 local lvls,values={},{}
 for j,x in ipairs({321,514}) do
 lvls[j]=tag("",x,219,125,23,14)
 local bar=rect(p,x,243,126,32,"ffffff")
 make("UIGradient",bar,{Rotation=70,Color=ColorSequence.new(C(j==1 and "deff00" or "ffc20a"),C(j==1 and "19ea42" or "fff1aa"))})
 make("UIStroke",bar,{Thickness=1.5})
 art(p,4,x+2,245,29,28,x+2,245)
 values[j]=tag("",x+29,244,94,29,13)
 end
 local arrow=label(p,"▶",467,245,25,32,44,"d9f6ff")
 local loop=TS:Create(arrow,TweenInfo.new(.62,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Position=D(472,245)}) loop:Play()
 tag("Rebirthing will reset all your progress except",285,295,390,21,14)
 tag("(Gamepasses, Rebirth Multi, Index Boost)",285,315,390,21,14)
 local track=rect(p,282,341,395,34,"090b0d")
 make("UIStroke",track,{Thickness=1})
 local fill=rect(track,0,0,0,34,"adf20f")
 make("UIGradient",fill,{Rotation=90,Color=ColorSequence.new(C("ffffff"),C("8ac911"))})
 local progress=tag("",282,341,395,34,15)
 local function update()
 for i=1,2 do lvls[i].Text="Rebirth "..(tier+i-1) values[i].Text="x"..(tier+i-1)..".0 Cash" end
 progress.Text="$"..tostring(cash):reverse():gsub("(%d%d%d)(%d)","%1,%2"):reverse().." Cash / "..(tier*10)..",000"
 motion(fill,.36,{Size=D(395*math.min(1,cash/(tier*10000)),34)})
 end
 local function ascend(skip)
 if not skip and cash<tier*10000 then notice("You need $"..(tier*10000-cash).." more Cash!") cue(1) return end
 tier+=1 cash=0 update() cue(4) notice("REBIRTH "..tier.."!   Now earning x"..tier..".0 Cash",true)
 local flare=tag("REBIRTH "..tier.."!",315,210,330,35,27,"ffdf39")
 motion(flare.UIStroke,.7,{Transparency=1}) motion(flare,.7,{Position=D(315,132),TextTransparency=1}) game.Debris:AddItem(flare,.72)
 for i=1,40 do
 local c=rect(p,i%2==0 and 275 or 680,382,4,8,({"ffd71e","ff489f","24ffeb","bbff24"})[i%4+1])
 motion(c,.54,{Position=D(math.random(100,860),math.random(80,275)),Rotation=math.random(90,450)})
 task.delay(.54,function() if c.Parent then motion(c,1.1,{Position=c.Position+D(0,450),Rotation=720},Enum.EasingStyle.Quad) game.Debris:AddItem(c,1.15) end end)
 end
 end
 for i,d in ipairs({{369,391,106,36},{484,383,119,44}}) do
 local x,y,w,h=unpack(d) local b=art(p,4,x,391,i==2 and 109 or w,36,x,391)
 if i==2 then local price=art(b,4,568,383,35,16,84,-8) end
 target(b,i==1 and "Rebirth" or "Skip",function() ascend(i==2) end)
 end
 update()
 task.spawn(function()
 while p.Parent do
 task.wait(2)
 if not p.Parent then break end
 cash=math.min(tier*10000,cash+1000*tier) update()
 end end)
end
local function clear()
 charge:Stop() generation+=1 for _,o in stage:GetChildren() do if o~=zoom then o:Destroy() end end blur.Size=0
end
local function menu()
 clear() idx=0 mining.Enabled=false
 bg.BackgroundTransparency=.32
 label(stage,"INTERFACE STUDIES",100,90,760,48,32)
 label(stage,"Preview only  •  No Robux purchases",100,139,760,29,16,"b9edff")
 for i,r in ipairs({{1,227,163,156,246,"Surf Shop"},{2,292,120,450,144,"Royal Shop"},{4,270,151,420,51,"Rebirth"}}) do
 local o=rect(stage,105+(i-1)*254,193,238,160,"151729")
 make("UIStroke",o,{Thickness=3})
 local w= i==1 and 72 or 224 local h=w*r[5]/r[4]
 if i==1 then for j=0,2 do art(o,1,227+j*165.5,163,156,246,6+j*77,6,72,114) end
 elseif i==3 then art(o,4,270,151,420,287,36,5,166,114)
 else art(o,2,290,120,455,168,6,20,226,84) end
 label(o,r[6],0,121,238,34,20)
 target(o,"Study"..i,function() open(i) end)
 end
 local b=rect(stage,369,390,222,40,"176aca") label(b,"Return to mining",0,0,222,40,17)
 target(b,"Mining",function() clear() idx=-1 mining.Enabled=true bg.Visible=false
 local tab=rect(stage,399,10,162,31,"192235") label(tab,"UI studies",0,0,162,31,15)
 target(tab,"Studies",function() bg.Visible=true menu() end)
 end)
end
back=function()
 if idx<1 then return end
 cue(3) local id=generation
 motion(view,.16,{Position=D(0,55)}) motion(bg,.16,{BackgroundTransparency=1})
 task.delay(.16,function() if id==generation then menu() end end)
end
open=function(i)
 clear() idx=i cue(2)
 bg.BackgroundTransparency=i==2 and 1 or .47
 if i==3 then motion(blur,.2,{Size=13}) end
 view=rect(stage,0,0,960,540)
 view.Name="Study"..i
 ;({surf,royal,rebirth})[i](view)
 view.Position=D(0,-105) motion(view,.3,{Position=D(0,0)},Enum.EasingStyle.Back)
end
UIS.InputBegan:Connect(function(k,used)
 if used then return end
 if k.KeyCode==Enum.KeyCode.Q and idx>0 then back() end
 if idx>=0 then for i,key in ipairs({Enum.KeyCode.One,Enum.KeyCode.Two,Enum.KeyCode.Three}) do if k.KeyCode==key then open(i) end end end
end)
menu()

