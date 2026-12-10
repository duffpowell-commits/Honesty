import sys; sys.path.insert(0,'/tmp/tools')
from pck import parse
import os
h,e=parse(sys.argv[1]); out=sys.argv[2]; os.makedirs(out,exist_ok=True)
for p,s,m,f,d in e:
    q=os.path.join(out,p); os.makedirs(os.path.dirname(q),exist_ok=True); open(q,'wb').write(d)
