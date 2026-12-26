import sys
from PIL import Image
o=sys.argv[1]; s=float(sys.argv[2]); cols=int(sys.argv[3]); f=sys.argv[4:]
im=[Image.open(x).convert('RGB') for x in f]; w,h=im[0].size; w=int(w*s);h=int(h*s)
S=Image.new('RGB',(w*cols,h*((len(f)+cols-1)//cols)))
for i,x in enumerate(im): S.paste(x.resize((w,h),0),((i%cols)*w,(i//cols)*h))
S.save(o)
