from run import *
print('\n'.join(l for l in run('ch.lua',extra=['-debug','-debugger','none'],snap='/tmp/s3').split('\n') if 'CH ' in l or 'ERR' in l))
