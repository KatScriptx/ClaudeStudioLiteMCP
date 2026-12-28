local api=game.ReplicatedStorage:WaitForChild("DeepMineAction")
local states={}
game.Players.PlayerRemoving:Connect(function(p) states[p]=nil end)
api.OnServerInvoke=function(p,act,i)
 local s=states[p] or {cash=1250,level=0,tool=1,owned={true,false,false,false},bonus=0,boost=0,last=0}
 states[p]=s
 local msg,fx=nil,3
 local now=workspace:GetServerTimeNow()
 local function pay(price)
  if s.cash<price then msg="Need "..(price-s.cash).." more coins" fx=2 return false end
  s.cash-=price return true
 end
 if act=="sync" then return s end
 if now-s.last<.09 then return s end
 s.last=now
 if act=="mine" then
  local n=({25,65,140,350})[s.tool]*(s.level+1)*(s.boost>0 and 2 or 1)+s.bonus
  s.boost=math.max(0,s.boost-1) s.cash+=n msg="+"..n.." coins" fx=5
 elseif act=="pick" and type(i)=="number" and ({0,350,950,2800})[i] then
  if s.owned[i] or pay(({0,350,950,2800})[i]) then s.owned[i]=true s.tool=i msg="Pickaxe equipped" end
 elseif act=="boost" and pay(200) then s.boost+=20 msg="20 double strikes added"
 elseif act=="rune" and s.bonus==0 and pay(500) then s.bonus=25 msg="Gem charm activated"
 elseif act=="rebirth" and i==s.level and pay(1000*(s.level+1)) then
  s.level+=1 s.cash=0 s.boost=0 s.bonus=0 s.owned={true,false,false,false} s.tool=1 msg="Rebirth "..s.level.."  •  "..(s.level+1).."x coins!" fx=4
 end
 return s,msg,fx
end
