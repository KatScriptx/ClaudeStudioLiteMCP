t=open('../TrapServer.luau').read()
assert t.count('GetDataStore("TrapAPet_1")')==1
open('TrapServer_test.luau','w').write(t.replace('GetDataStore("TrapAPet_1")','GetDataStore("TrapAPet_Test14")'))

t=open('../AdminPanel.luau').read()
t+="""
_G.AdminTest = function(what)
	if what == "pets" then page = "Pets" draw()
	elseif what == "pick" then pet, base, mut, world, count = "Frog", "Gold", "Starstruck", 4, 5 repaint() draw()
	elseif what == "events" then page = "Events" draw() end
end
"""
open('AdminPanel_test.luau','w').write(t)
