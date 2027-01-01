p='PetKinds.luau'; t=open(p).read()
i=t.index('-- the parts that get a new colour'); j=t.index('local DARK, LIGHT')
t=t[:i]+'''-- the parts that get a new colour: the body blocks ("..._stud"). Not the outline, eyes, nose and mouth
local KEEP = {"line", "eye", "dark", "glow", "white", "pink", "root"}
local function body(p)
	if p.Transparency >= 1 or p.Name == "Root" then return false end
	if p.Name:sub(-5) == "_stud" then return true end
	if p.Name:sub(-6) == "_plain" then return p.Name:sub(1, 4) ~= "Head" end
	local name = p.Name:lower()
	for _, word in ipairs(KEEP) do if name:find(word) then return false end end
	return true
end
local function parts(model)
	local list, lo, hi = {}, math.huge, -math.huge
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and body(p) then
			table.insert(list, p)
			lo, hi = math.min(lo, p.Position.Z), math.max(hi, p.Position.Z)
		end
	end
	return list, lo, math.max(hi - lo, 0.1)
end

'''+t[j:]
t=t.replace('(p.Position.Z - lo) / long * 0.55)','(p.Position.Z - lo) / long * 0.4 + v * 0.35)')
open(p,'w').write(t)
p='TradeServer.luau'; t=open(p).read()
def one(a,b):
    global t
    assert t.count(a)==1,(t.count(a),a); t=t.replace(a,b)
one('''			else
				for _, pet in ipairs(moved[q] and {} or {}) do pet.model:Destroy() end
			end
''','''			end
''')
one('api.addPet(d, model, pet.tier, pet.name)','api.addPet(d, model, pet.tier, pet.name, pet.kind)')
open(p,'w').write(t)
