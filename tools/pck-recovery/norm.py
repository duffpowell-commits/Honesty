import sys,re,io,tokenize
def norm(src):
    out=[]
    for line in src.split('\n'):
        # strip comments outside strings (simple)
        res='';q=None;i=0
        while i<len(line):
            c=line[i]
            if q:
                res+=c
                if c=='\\': res+=line[i+1:i+2]; i+=2; continue
                if c==q: q=None
            elif c in '"\'': q=c; res+=c
            elif c=='#': break
            else: res+=c
            i+=1
        out.append(res)
    s=''.join(out)
    s=re.sub(r'\s+','',s)
    s=s.replace("'",'"')
    return s
_n=norm
def norm(src):
    s=_n(src)
    return re.sub(r'(?<![\w"])(\d*\.\d+|\d+\.\d*)', lambda m: repr(float(m.group(1))), s)
