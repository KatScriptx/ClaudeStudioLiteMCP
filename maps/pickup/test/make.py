t=open('../TrapServer.luau').read()
assert t.count('GetDataStore("TrapAPet_1")')==1
open('TrapServer_test.luau','w').write(t.replace('GetDataStore("TrapAPet_1")','GetDataStore("TrapAPet_Test17")'))
