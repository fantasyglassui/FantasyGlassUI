import ctypes as c,sys
L=c.CDLL('liblua5.4.so.0'); L.luaL_newstate.restype=c.c_void_p
for n,args,ret in [('luaL_openlibs',[c.c_void_p],None),('luaL_loadfilex',[c.c_void_p,c.c_char_p,c.c_char_p],c.c_int),('lua_pcallk',[c.c_void_p,c.c_int,c.c_int,c.c_int,c.c_longlong,c.c_void_p],c.c_int),('lua_tolstring',[c.c_void_p,c.c_int,c.c_void_p],c.c_char_p),('lua_close',[c.c_void_p],None)]:
 f=getattr(L,n);f.argtypes=args;f.restype=ret
bad=0
for f in sys.argv[2:]:
 s=L.luaL_newstate();L.luaL_openlibs(s);r=L.luaL_loadfilex(s,f.encode(),None)
 if not r and sys.argv[1]=='run':r=L.lua_pcallk(s,0,-1,0,0,None)
 if r:print(f, L.lua_tolstring(s,-1,None).decode(errors='replace'),file=sys.stderr);bad+=1
 L.lua_close(s)
if bad:sys.exit(1)
