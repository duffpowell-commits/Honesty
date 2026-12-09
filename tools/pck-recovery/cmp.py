import sys; sys.path.insert(0,'/tmp/tools')
from pck import parse
a=dict((p,(s,m)) for p,s,m,f,_ in parse(sys.argv[1])[1])
b=dict((p,(s,m)) for p,s,m,f,_ in parse(sys.argv[2])[1])
for p in sorted(set(a)|set(b)):
    if p not in a: print('+',p,b[p][0])
    elif p not in b: print('-',p,a[p][0])
    elif a[p]!=b[p]: print('~',p,a[p][0],'->',b[p][0])
