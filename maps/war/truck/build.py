import re
exec(compile(open("../town/kit.py").read(), "kit", "exec")); exec(compile(open("truck.py").read(), "truck", "exec"))
s = open("../town/build.py").read(); exec(compile(s[s.index("def objects"):], "b", "exec"))
