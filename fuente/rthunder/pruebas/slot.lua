SL=tonumber(os.getenv('SL')); FR=tonumber(os.getenv('FR'))
LOGF=io.open(os.getenv('OUT')..'.slot','w')
local function lg(n,c) return function(o,d) if frame()>=FR-2 and frame()<=FR then local ex='' if d and (c.state['PC'].value==0xb42b or c.state['PC'].value==0x8dea) then local sp=c.state['S'].value for q=sp,sp+11 do ex=ex..string.format('%02x',m2:read_u8(q)) end end LOGF:write(ex..' '..string.format('%s f%d pc%04x %04x=%02x t%.6f\n',n,frame(),c.state['PC'].value,o,d,manager.machine.time:as_double())) LOGF:flush() end end end
t3=m1:install_write_tap(SL-16,SL+15,'a',lg('c1',cpu1)); t4=m2:install_write_tap(SL-0x4000-16,SL-0x4000+15,'b',lg('c2',cpu2))
