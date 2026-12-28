local ui=script.Parent
local root=ui.Canvas
task.spawn(function() game:GetService("ContentProvider"):PreloadAsync({root.Shop.Special,root.Skills.Reef,root.Rebirth.Sunset,ui.Track1,root.HUD.Shop.Icon}) end)
local hud=root.HUD
local reward=root.Reward
local studies=ui.Parent:WaitForChild("StudioStudies")
local selector=studies.Canvas.Selector
local player=game.Players.LocalPlayer
local D,V,C=UDim2.fromOffset,Vector2.new,Color3.fromHex
local TS=game:GetService("TweenService")
local Run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local function fit()
 local a=ui.AbsoluteSize
 root.Fit.Scale=math.min(a.X/960,a.Y/540)
end
ui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit) fit()
local function tween(o,d,t,e)
 local a=TS:Create(o,TweenInfo.new(d,e or Enum.EasingStyle.Quart,Enum.EasingDirection.Out),t)
 a:Play() return a
end
local function cue(j)
 local a=ui["Track"..(j+2)]
 a:Stop() a.TimePosition=a.PlaybackRegion.Min a:Play()
end
local music,waves=true,true
local function audio()
 for j,active in {music,waves} do
 local a=ui["Track"..j]
 if active and ui.Enabled then
 if not a.Playing then a.TimePosition=a.PlaybackRegion.Min a:Play() end
 else a:Stop() end
 end
 hud.Mixer.Music.Caption.Text=music and "Music on" or "Music off"
 hud.Mixer.Waves.Caption.Text=waves and "Waves on" or "Waves off"
end
local base,scales={},{}
local function scale(o)
 if not scales[o] then scales[o]=Instance.new("UIScale",o) end
 return scales[o]
end
local function copy(o,src)
 o.Image=src.Image o.ImageRectSize=src.ImageRectSize o.ImageRectOffset=src.ImageRectOffset
end
local page,epoch=nil,0
local last=0
local floats={}
for _,o in root:GetDescendants() do
 if o:IsA("GuiObject") then
 base[o]={p=o.Position,r=o.Rotation}
 if o.Name=="Icon" and o:IsA("ImageLabel") and o.Size.X.Offset>=42 then table.insert(floats,o) end
 if o:IsA("TextButton") and o~=root.Shade and o~=reward then
 o.MouseEnter:Connect(function()
 if os.clock()-last>.09 then last=os.clock() cue(3) end
 tween(scale(o),.14,{Scale=1.06})
 end)
 o.MouseLeave:Connect(function() tween(scale(o),.16,{Scale=1}) end)
 o.MouseButton1Down:Connect(function() tween(scale(o),.08,{Scale=.91}) end)
 o.MouseButton1Up:Connect(function() tween(scale(o),.22,{Scale=1},Enum.EasingStyle.Back) end)
 end
 end
end
local function later(d,fn)
 local id=epoch
 task.delay(d,function() if epoch==id then fn() end end)
end
local function enter(o,t,x,y,r,d)
 local v=base[o] o.Visible=false
 later(t,function()
 o.Visible=true o.Position=v.p+D(x,y) o.Rotation=v.r+r scale(o).Scale=.02
 tween(o,d or .36,{Position=v.p,Rotation=v.r},Enum.EasingStyle.Back)
 tween(scale(o),d or .36,{Scale=1},Enum.EasingStyle.Back)
 end)
end
local function spark(at,color)
 for i=1,24 do
 local a=i*2.4 local r=math.random(40,142)
 local o=Instance.new("Frame") o.Name="Spray" o.AnchorPoint=V(.5,.5) o.Position=at o.Size=D(5,10) o.BorderSizePixel=0 o.ZIndex=22
 o.BackgroundColor3=C(i%3==1 and "ffffff" or i%3==2 and "ffdb43" or color)
 o.Parent=root
 tween(o,.72,{Position=at+D(math.cos(a)*r,math.sin(a)*r),Rotation=315+i*46,BackgroundTransparency=1,Size=D(1,2)})
 game.Debris:AddItem(o,.76)
 end
end
local function center(o)
 local v=(o.AbsolutePosition+o.AbsoluteSize/2-root.AbsolutePosition)/root.Fit.Scale
 return D(v.X,v.Y)
end
local seq=0
local function toast(s,fail)
 seq+=1 local id=seq
 if fail then cue(5) end
 local o=root.Toast o.Text=s o.Visible=true o.TextColor3=C(fail and "ff9283" or "fff377")
 o.Position=D(480,page and 10 or 80)
 tween(o,.26,{Position=D(480,page and 32 or 109)},Enum.EasingStyle.Back)
 task.delay(1.52,function() if id==seq then o.Visible=false end end)
end
local function celebrate(icon,title,sub)
 reward.Visible=true reward.Title.Text=title reward.Message.Text=sub copy(reward.Icon,icon)
 reward.BackgroundTransparency=1 tween(reward,.21,{BackgroundTransparency=.21})
 enter(reward.Icon,0,0,70,-29,.5) enter(reward.Title,.12,0,-50,0) enter(reward.Message,.27,0,25,0)
 spark(D(480,264),"3bffff") cue(6)
end
local names={"Shop","Upgrades","Skills","Inventory","Rebirth"}
local shop,up,tree,inv,reb=root.Shop,root.Upgrades,root.Skills,root.Inventory,root.Rebirth
local money,tier,found,charge=650,0,0,0
local levels={0,0,0}
local owned,skills={},{}
local equipped,selected,node=0,1,1
local cost={150,325,550}
local perks={10,20,35}
local skill={
 {"Beachcomber","+10 shells per dig",90,{}},
 {"Quick feet","+4 walk speed",115,{1}},
 {"Sea glass","+40 per tide shell",145,{1}},
 {"Rip current","+4 pickup range",115,{1}},
 {"Sun seeker","+20 shells per dig",160,{1}},
 {"Surf rider","+6 walk speed",240,{2,3}},
 {"Island feast","+250 per tide chest",260,{4,5}}
}
local function yieldAmount()
 return (25+levels[1]*10+(skills[1] and 10 or 0)+(skills[5] and 20 or 0)+(perks[equipped] or 0))*(tier+1)
end
local function radius() return 5+levels[3]*2+(skills[4] and 4 or 0) end
local function speed() return 16+levels[2]*2+(skills[2] and 4 or 0)+(skills[6] and 6 or 0) end
local function goal() return 1000*(tier+1) end
local function missing(j)
 for _,k in skill[j][4] do if not skills[k] then return k end end
end
local function pay(n)
 if money<n then toast("Find "..(n-money).." more shells",true) return false end
 money-=n return true
end
local function tint(o,j)
 local colors={{"fff783","ff8708"},{"7ffaff","1477ea"},{"dfff52","16d15b"},{"7796ae","3f5375"}}
 o.Tint.Color=ColorSequence.new(C(colors[j][1]),C(colors[j][2]))
end
local function tag(o,price,ready)
 o.Shell.Visible=type(price)=="number" o.Cost.Text=tostring(price)
 o.Cost.Size=D(o.Size.X.Offset-(o.Shell.Visible and 35 or 4),31)
 o.Cost.Position=D(o.Size.X.Offset/2+(o.Shell.Visible and 14 or 0),15)
 tint(o,ready or 3)
end
local function refresh()
 for i,t in {{1,2},{1,3},{1,4},{1,5},{2,6},{3,6},{4,7},{5,7}} do
 local path=tree.Reef["Path"..i]
 tween(path,.32,{BackgroundColor3=C(skills[t[1]] and (skills[t[2]] and "90ff42" or "fff338") or "6594bd")})
 end
 hud.Shells.Amount.Text=tostring(money) hud.Suns.Amount.Text=tostring(tier)
 hud.Dig.Yield.Text="+"..yieldAmount().." shells"
 hud.Streak.Caption.Text=charge>=5 and "Chest ready!" or "Tide chest  "..charge.."/5"
 for j=1,5 do tint(hud.Streak["Step"..j],charge>=j and 1 or 4) end
 for _,n in names do root[n].Header.Wallet.Amount.Text=tostring(money) end
 shop.Special.Progress.Text=math.min(5,charge).." / 5 found"
 shop.Special.Claim.Caption.Text=charge>=5 and "Open chest" or "Find shells"
 local count=0
 for j=1,3 do
 if owned[j] then count+=1 end
 tag(shop["Buddy"..j].Buy,owned[j] and (equipped==j and "Equipped" or "Equip") or cost[j],owned[j] and 2 or 3)
 local o=inv["Slot"..j]
 o.Status.Text=owned[j] and (equipped==j and "Equipped" or "Owned") or "Locked"
 o.Icon.ImageColor3=C(owned[j] and "ffffff" or "596680")
 o.Ink.Color=C(selected==j and "fff652" or "091533")
 local l=levels[j] local tr=up["Track"..j]
 tr.Rank.Text="Level "..l.." / 5"
 local a=({yieldAmount(),speed(),radius()})[j]
 tr.Effect.Text=({"Dig   ","Speed   ","Range   "})[j]..a..(l==5 and "   MAX" or "   →   "..(a+({10*(tier+1),2,2})[j]))
 for k=1,5 do tint(tr["Level"..k],k<=l and 3 or 4) end
 tag(tr.Buy,l==5 and "MAX" or 80*(l+1),l==5 and 4 or 3)
 end
 inv.Count.Text=count.." / 3 buddies" inv.Badge.Total.Text=found.." tide shells"
 copy(inv.Detail.Icon,inv["Slot"..selected].Icon)
 inv.Detail.Title.Text=shop["Buddy"..selected].Title.Text
 inv.Detail.Effect.Text="+"..perks[selected].." shells per dig"
 inv.Detail.Action.Caption.Text=not owned[selected] and "View shop" or equipped==selected and "Unequip" or "Equip"
 for j=1,7 do
 local o=tree.Reef["Node"..j]
 tint(o,skills[j] and 3 or missing(j) and 4 or 2)
 o.Ink.Color=C(j==node and "ffdf26" or "041932") o.Ink.Thickness=j==node and 4 or 2
 o.State.Text=skills[j] and "✓" or missing(j) and "?" or ""
 end
 local det=tree.Details local s=skill[node] local need=missing(node)
 copy(det.Icon,tree.Reef["Node"..node].Icon)
 det.Title.Text=s[1] det.Effect.Text=s[2]
 det.Needs.Text=need and "Requires "..skill[need][1] or skills[node] and "Active forever" or "Survives rebirth"
 tag(det.Buy,skills[node] and "Learned" or s[3],need and 4 or skills[node] and 2 or 3)
 for j,o in {reb.Sunset.Now,reb.Sunset.Next} do
 o.Tier.Text="Tide "..(tier+j) o.Boost.Text=(tier+j).."x shells"
 end
 reb.Progress.Amount.Text=money.." / "..goal().." shells"
 tween(reb.Progress.Fill,.33,{Size=D(480*math.min(1,money/goal()),35)})
end
local function pickup()
 found+=1 charge+=1
 local got=(65+(skills[3] and 40 or 0))*(tier+1)
 money+=got cue(7) spark(center(hud.Streak),"ff9a8a")
 toast(charge==5 and "Chest ready! Open the shop" or "+"..got.." shells") refresh()
end
local V3=Vector3.new
local island=Instance.new("Folder") island.Name="TidepoolPreview"
local random=Random.new(417)
local function part(n,size,cf,color,shape)
 local o=Instance.new("Part") o.Name=n o.Size=size o.CFrame=cf o.Color=C(color)
 o.Material=Enum.Material.SmoothPlastic o.Anchored=true o.CanCollide=false o.CanQuery=false o.CanTouch=false o.CastShadow=false
 o.Shape=shape or Enum.PartType.Block
 o.Parent=island return o
end
local function disc(n,d,height,col)
 return part(n,V3(.12,d,d),CFrame.new(0,height,0)*CFrame.Angles(0,0,math.pi/2),col,Enum.PartType.Cylinder)
end
part("Sea",V3(1900,.1,1900),CFrame.new(0,.12,0),"0aafdd")
disc("Lagoon",213,.23,"21dcea")
disc("Shallows",155,.33,"71f6ee")
part("Sand base",V3(1900,.08,1900),CFrame.new(0,.06,0),"03addf")
local surf=disc("Foam",124,.44,"e5ffff")
disc("Wet sand",120,.52,"ffcf78")
disc("Sand",113,.63,"ffe398")
disc("Dune",23,1.03,"ffe398")
for i=1,145 do
 local a=i*2.4 local r=random:NextNumber(65,170)
 local shine=part("Ripples",V3(random:NextNumber(1,8),.08,.28),CFrame.new(math.cos(a)*r,.46,math.sin(a)*r),"ddffff")
 shine.Transparency=.38
end
for i=1,85 do
 local a=i*2.4 local r=random:NextNumber(12,54)
 part("Sand fleck",V3(random:NextNumber(.23,1),.04,.25),CFrame.new(math.cos(a)*r,.7,math.sin(a)*r)*CFrame.Angles(0,a,0),i%2==0 and "ffd279" or "fff2bb")
end
local function palm(x,z,s)
 local base=CFrame.new(x,0,z)
 for j=1,7 do
 part("Palm bark",V3(1.45-.06*j,2.5,1.4-.06*j)*s,base*CFrame.new(s*j*j*.058,s*(2*j-1),0)*CFrame.Angles(0,0,-.057*j),j%2==1 and "b3612f" or "de8d3a")
 end
 local top=base*CFrame.new(2.8*s,14*s,0)
 for j=1,9 do
 local cf=top*CFrame.Angles(0,j*.698,0)
 local color=({"2fbc58","75df30","0b9553"})[j%3+1]
 for k=1,4 do
 local width=({1.9,2.75,1.98,.89})[k]
 part("Frond",V3(width,.5,2.52)*s,cf*CFrame.new(0,((j%2)*.8+1.2-(k-2)^2*.55)*s,(k*2-1)*s)*CFrame.Angles((k-2)*.48,0,0),color)
 end
 if j%3==1 then part("Coconut",V3(1.55,1.82,1.55)*s,cf*CFrame.new(0,-.52*s,1.27*s),"813d21",Enum.PartType.Ball) end
 end
end
for i=1,9 do
 local a=i*.698+.27
 palm(49*math.sin(a),49*math.cos(a),random:NextNumber(.78,1.34))
 local v=CFrame.new(math.cos(a)*146,0,math.sin(a)*146)
 part("Islet",V3(46,17,37),v,"68d94a",Enum.PartType.Ball)
 palm(v.X,v.Z,1.6)
 if i%2==0 then
 local center=CFrame.new(39*math.cos(a),0,39*math.sin(a))
 part("Pole",V3(.25,7,.25),center*CFrame.new(0,3.5,0),"99492a")
 for j=1,12 do
 part("Parasol",V3(1.96,.24,4.7),center*CFrame.Angles(0,j*.524,0)*CFrame.new(0,6.8,1.9)*CFrame.Angles(.38,0,0),j%2==0 and "fff6cb" or i%4==0 and "ff5455" or "13bcf5")
 end
 part("Towel",V3(3,.1,6),center*CFrame.new(2,.75,0),"ff8157")
 end
end
for j=1,3 do
 local cf=CFrame.new(-22+j*2.45,3.64,-27)*CFrame.Angles(0,.42,.48-j*.22)
 local board=part("Board",V3(2.2,7.6,.72),cf,({"ff5344","05e3fb","ffb617"})[j]) Instance.new("SpecialMesh",board).MeshType=Enum.MeshType.Sphere
 local stripe=part("Board stripe",V3(.32,7.5,.77),cf,"fff3c5") Instance.new("SpecialMesh",stripe).MeshType=Enum.MeshType.Sphere
end
local function marker(n,i,size)
 local anchor=part(n,V3(.2,.2,.2),CFrame.new(0,3,0),"ffffff")
 anchor.Transparency=1
 local icon=i:Clone() icon.Name=n icon.Position=D(0,0) icon.Size=D(48,44) icon.Rotation=0 icon.Parent=hud icon.ZIndex=0
 return anchor,icon
end
local target,shell=marker("TideShell",hud.Shells.Icon,4.4)
local pet,petArt=marker("Buddy",root.Inventory.Slot1.Icon,2.7)
local spots={V3(9,3,-22),V3(24,3,-26),V3(32,3,4),V3(12,3,29),V3(-16,3,28),V3(-30,3,6),V3(-28,3,-25),V3(6,3,-37)}
local ripple=part("Shore ring",V3(.06,5,5),CFrame.new(0,.85,0)*CFrame.Angles(0,0,math.pi/2),"fffaae",Enum.PartType.Cylinder)
ripple.Material=Enum.Material.Neon
local function spot() return spots[found%#spots+1] end
local function orient(t)
 local character=player.Character
 local hrp=character and character:FindFirstChild("HumanoidRootPart")
 if not hrp then return end
 local pos=spot() local delta=pos-hrp.Position local dist=V3(delta.X,0,delta.Z).Magnitude
 ripple.Position=V3(pos.X,.84,pos.Z) ripple.Transparency=.54+.28*math.sin(t*4)
target.Position=pos+V3(0,.57*math.sin(3.2*t),0) shell.Rotation=math.sin(2*t)*13
 if equipped>0 then pet.Position=hrp.Position+V3(2.9,.7+.35*math.sin(4*t),1.4) end
 local cam=workspace.CurrentCamera
 local function project(o,at,mx)
 local pixel,on=cam:WorldToViewportPoint(at)
 o.Visible=on and pixel.Z>0
 if not o.Visible then return end
 local size=math.clamp(1490/pixel.Z,26,mx)
 local p=(V(pixel.X,pixel.Y)+ui.AbsolutePosition-root.AbsolutePosition)/root.Fit.Scale
 o.Size=D(size,size*.9) o.Position=D(p.X,p.Y)
 end
 project(shell,target.Position,65)
 if equipped>0 then project(petArt,pet.Position,53) else petArt.Visible=false end
 local d=cam.CFrame.LookVector
 local heading=math.deg(math.atan2(d.X,-d.Z))%360
 local bearing=math.deg(math.atan2(delta.X,-delta.Z))
 local diff=(bearing-heading+180)%360-180
 local compass=hud.Compass
 local start=math.floor(heading/45+.5)*4
 for j=-12,12 do
 local tick=compass.Dial["Tick"..j]
 local deg=(start+j)*11.25
 tick.Position=D(153+(deg-heading)*1.16,6)
 local lab=tick:FindFirstChild("Direction")
 if lab then
 local k=start+j
 tick.Position=D(153+(k*11.25-heading)*1.16,6)
 lab.Text=({"N","NE","E","SE","S","SW","W","NW"})[(k/4)%8+1]
 lab.Visible=math.abs(k*11.25-heading)<116
 lab.TextColor3=C(k%32==0 and "ffe240" or "ffffff")
 end
 end
 compass.Pointer.Position=D(161+math.clamp(diff*1.16,-143,143),37+math.sin(t*4)*1.6)
 compass.Tide.Water.Size=D(math.max(3,310*(1-math.clamp(dist/62,0,1))),6)
 for j=1,4 do
 local crest=compass.Tide["Crest"..j]
 crest.Position=D(compass.Tide.Water.Size.X.Offset-j*4,2+1.6*math.sin(t*5+j))
 crest.Visible=compass.Tide.Water.Size.X.Offset>19
 end
 compass.Range.Text=(diff< -110 and "◀  " or "").."Tide shell   •   "..math.floor(dist+.5).." studs"..(diff>110 and "  ▶" or "")
 compass.Rose.Rotation=-heading-42
 surf.Size=V3(.12,125+2*math.sin(t*1.7),125+2*math.sin(t*1.7))
 if dist<=radius() and not page and not reward.Visible then pickup() end
end
local blur=Instance.new("BlurEffect") blur.Name="SaltSpray" blur.Size=0 blur.Parent=workspace.CurrentCamera
local busy=false
local opened=0
local confirming=false
local function hide()
 if busy then return end
 if reward.Visible then reward.Visible=false cue(2) return end
 if not page then return end
 confirming=false reb.Action.Caption.Text="Rebirth" busy=true epoch+=1 cue(2) root.Toast.Visible=false
 tween(scale(page),.2,{Scale=.03},Enum.EasingStyle.Quad)
 tween(page,.2,{Position=base[page].p+D(0,70),Rotation=-4})
 tween(blur,.23,{Size=0}) tween(root.Shade,.22,{BackgroundTransparency=1})
 later(.22,function()
 page.Visible=false page=nil root.Shade.Visible=false hud.Visible=true busy=false
 end)
end
local function open(p)
 if busy or reward.Visible then return end
 if page then page.Visible=false end
 epoch+=1 opened=os.clock() page=p
 hud.Visible=false hud.Mixer.Visible=false root.Toast.Visible=false
 root.Shade.Visible=true root.Shade.BackgroundTransparency=1
 tween(root.Shade,.26,{BackgroundTransparency=.36}) tween(blur,.27,{Size=12})
 cue(1) refresh()
 enter(p,0,0,68,-3,.36)
 enter(p.Header,.055,0,-40,-4,.4)
 enter(p.Header.Emblem,.12,-35,-28,-120,.44)
 enter(p.Header.Close,.18,35,-13,204)
 enter(p.Header.Title,.15,-14,0,-5)
 if p==shop then
 enter(shop.Special,.12,108,0,0,.46)
 enter(shop.Special.Icon,.28,-21,-34,-23)
 enter(shop.Section,.27,0,10,0)
 for j=1,3 do
 local card=shop["Buddy"..j]
 enter(card,.24+j*.077,86,28,12)
 enter(card.Icon,.34+j*.077,0,-20,-28)
 enter(card.Buy,.46+j*.077,0,21,0)
 end
 elseif p==up then
 for j=1,3 do local tr=up["Track"..j]
 enter(tr,.1+j*.09,180,0,0,.43)
 enter(tr.Icon,.2+j*.09,-34,-12,-75)
 for k=1,5 do enter(tr["Level"..k],.24+j*.09+k*.034,0,8,0,.22) end
 end
 elseif p==tree then
 enter(tree.Reef,.11,0,25,0)
 enter(tree.Details,.29,104,0,0)
 for j=1,7 do local o=tree.Reef["Node"..j]
 enter(o,.17+j*.061,199-base[o].p.X.Offset,170-base[o].p.Y.Offset,56)
 end
 elseif p==inv then
 for j=1,3 do enter(inv["Slot"..j],.12+j*.068,-17,41,14) end
 enter(inv.Detail,.24,87,0,0) enter(inv.Badge,.37,0,30,-5)
 else
 enter(reb.Sunset,.12,0,-19,0)
 enter(reb.Sunset.Now,.19,-82,0,-13) enter(reb.Sunset.Next,.26,82,0,13)
 enter(reb.Sunset.Arrow,.36,0,0,-188)
 enter(reb.Progress,.41,0,10,0)
 enter(reb.Action,.59,0,45,-12)
 for j,o in {reb.Reset,reb.Keep} do
 o.MaxVisibleGraphemes=0
 later(.25+j*.13,function() tween(o,.32,{MaxVisibleGraphemes=utf8.len(o.Text)},Enum.EasingStyle.Linear) end)
 end
 end
end
for _,n in names do
 hud[n].Activated:Connect(function() open(root[n]) end)
 root[n].Header.Close.Activated:Connect(hide)
end
root.Shade.Activated:Connect(hide) reward.Activated:Connect(hide)
hud.Shells.Open.Activated:Connect(function() open(shop) end)
hud.Suns.Open.Activated:Connect(function() open(reb) end)
local strike=-1
local function dig()
 if not ui.Enabled or page or os.clock()-strike<.43 then return end
 strike=os.clock()
 money+=yieldAmount()
 cue(8) spark(center(hud.Dig),"ffc05f")
 local v=hud.Shells.Icon:Clone() v.Position=center(hud.Dig) v.Parent=root v.ZIndex=9
 tween(v,.49,{Position=center(hud.Shells.Icon),Rotation=358,Size=D(22,22)},Enum.EasingStyle.Quad)
 game.Debris:AddItem(v,.51)
 refresh()
end
hud.Dig.Activated:Connect(dig)
shop.Special.Claim.Activated:Connect(function()
 if charge<5 then hide() task.delay(.24,function() toast("Follow the pink shell on your compass") end) return end
 charge-=5 local bonus=300+(skills[7] and 250 or 0) money+=bonus
 refresh() celebrate(shop.Special.Icon,"Tide chest","+"..bonus.." shells")
end)
local function equip(j)
 equipped=j
 if j>0 then copy(petArt,inv["Slot"..j].Icon) end
 refresh()
end
for j=1,3 do
 local card=shop["Buddy"..j]
 card.Buy.Activated:Connect(function()
 if owned[j] then equip(j) toast(card.Title.Text.." equipped") cue(4) return end
 if not pay(cost[j]) then return end
 owned[j]=true selected=j equip(j)
 celebrate(card.Icon,card.Title.Text.." joined you!","Equipped   •   +"..perks[j].." shells per dig")
 end)
 local tr=up["Track"..j]
 tr.Buy.Activated:Connect(function()
 if levels[j]>=5 then toast("Already at maximum level") return end
 if not pay(80*(levels[j]+1)) then return end
 levels[j]+=1 refresh() cue(4) spark(center(tr.Icon),"66ff8f")
 local o=tr["Level"..levels[j]] scale(o).Scale=.1 tween(scale(o),.44,{Scale=1},Enum.EasingStyle.Back)
 end)
 inv["Slot"..j].Activated:Connect(function()
 selected=j refresh() cue(8) enter(inv.Detail.Icon,0,-20,0,-35)
 end)
end
inv.Detail.Action.Activated:Connect(function()
 if not owned[selected] then open(shop) return end
 equip(equipped==selected and 0 or selected) cue(4)
 spark(center(inv.Detail.Icon),"64ffff")
end)
for j=1,7 do
 tree.Reef["Node"..j].Activated:Connect(function()
 node=j cue(8) refresh() enter(tree.Details.Icon,0,0,-14,27)
 end)
end
tree.Details.Buy.Activated:Connect(function()
 if skills[node] then toast("Already learned") return end
 if missing(node) then toast("Learn "..skill[missing(node)][1].." first",true) return end
 if pay(skill[node][3]) then
 skills[node]=true refresh() cue(4)
 spark(center(tree.Reef["Node"..node]),"73ff9a")
 toast(skill[node][1].." learned")
 end
end)
reb.Action.Activated:Connect(function()
 if busy then return end
 if money<goal() then toast("Find "..(goal()-money).." more shells",true) return end
 if not confirming then
 confirming=true reb.Action.Caption.Text="Confirm reset"
 task.delay(4,function() confirming=false reb.Action.Caption.Text="Rebirth" end)
 return end
 busy=true confirming=false reb.Action.Caption.Text="Rebirth" cue(4)
 local a,b=reb.Sunset.Now,reb.Sunset.Next
 tween(scale(a),.25,{Scale=.01})
 tween(b,.26,{Position=D(259,21),Rotation=-15},Enum.EasingStyle.Sine)
 tween(scale(b),.26,{Scale=1.26})
 later(.26,function()
 tween(b,.31,{Position=base[a].p,Rotation=0},Enum.EasingStyle.Sine)
 tween(scale(b),.31,{Scale=1})
 end)
 later(.58,function()
 tier+=1 money=0 levels={0,0,0} refresh()
 scale(a).Scale=1 b.Position=base[b].p
 spark(center(a),"79fffa") enter(b,.09,70,0,17)
 end)
 later(1.07,function()
 busy=false celebrate(hud.Suns.Icon,"Tide "..(tier+1).."!","+1 sun   •   "..(tier+1).."x shell yield")
 end)
end)
hud.Audio.Activated:Connect(function() hud.Mixer.Visible=not hud.Mixer.Visible end)
hud.Mixer.Music.Activated:Connect(function() music=not music audio() end)
hud.Mixer.Waves.Activated:Connect(function() waves=not waves audio() end)
local originalSpeed={}
local function updateSpeed()
 local char=player.Character local human=char and char:FindFirstChildOfClass("Humanoid")
 if human then
 originalSpeed[human]=originalSpeed[human] or human.WalkSpeed
 human.WalkSpeed=ui.Enabled and speed() or originalSpeed[human]
 end
end
local function setActive(active)
 studies.Enabled=not active ui.Enabled=active
 island.Parent=active and workspace or nil
 if not active then
 for i=3,10 do ui["Track"..i]:Stop() end
 selector.Visible=true studies.Dim.Visible=true hud.Mixer.Visible=false
 else fit() refresh() end
 audio() updateSpeed()
end
hud.Streak.InputBegan:Connect(function(key)
 if key.UserInputType==Enum.UserInputType.MouseButton1 or key.UserInputType==Enum.UserInputType.Touch then open(shop) end
end)
hud.Exit.Activated:Connect(function() setActive(false) end)
selector.Summer.Activated:Connect(function() setActive(true) end)
input.InputBegan:Connect(function(k,used)
 if used or not ui.Enabled then return end
 if k.KeyCode==Enum.KeyCode.Q or k.KeyCode==Enum.KeyCode.ButtonB then hide() end
 if k.KeyCode==Enum.KeyCode.E then dig() end
end)
local lastSpeed=0
Run.RenderStepped:Connect(function()
 if not ui.Enabled then return end
 local t=os.clock()
 if t-lastSpeed>.3 then updateSpeed() lastSpeed=t end
 orient(t)
 if reward.Visible then reward.Star.Rotation=t*22 end
 if page==tree then for j=1,16 do local b=tree.Reef["Bubble"..j] b.Position=D(base[b].p.X.Offset+math.sin(t+j)*6,326-(t*(10+j%4*5)+j*71)%314) end end
 if page==reb then reb.Sunset.Arrow.Position=base[reb.Sunset.Arrow].p+D(4*math.sin(t*3.5),0) end
 if page and t-opened>1.12 then
 local head=page.Header
 head.Emblem.Rotation=base[head.Emblem].r+math.sin(t*2.4)*4
 for i=1,3 do
 local v=head["Shine"..i]
 local u=math.max(.001,math.sin(math.max(0,((t+.6*i)%3)-2)*math.pi))
 v.Rotation=t*55 scale(v).Scale=u
 end
 end
 for j,o in floats do
 if (not page and o:IsDescendantOf(hud)) or (page and t-opened>1.13 and o:IsDescendantOf(page)) then
 local a=t*2.75+j*1.6
 o.Position=base[o].p+D(0,math.sin(a)*(page and 3.2 or 1.85))
 o.Rotation=base[o].r+math.sin(a*.79)*3.6
 end
 end
end)
setActive(true)
for i,n in names do enter(hud[n],i*.065,i==5 and 62 or -62,8,-23,.39) end
enter(hud.Compass,.1,0,-60,0,.5)
enter(hud.Dig,.31,0,63,0,.47)

