import struct,sys
T="""EMPTY ANNOTATION IDENTIFIER LITERAL < <= > >= == != and or not && || ! & | ~ ^ << >> + - * ** / % = += -= *= **= /= %= <<= >>= &= |= ^= if elif else for while break continue pass return match when as assert await breakpoint class class_name const enum extends func in is namespace preload self signal static super trait var void yield [ ] { } ( ) , ; . .. ... : $ -> _ NEWLINE INDENT DEDENT PI TAU INF NAN VCS ` ? ERROR EOF""".split()
def rv(b,o):
    t=struct.unpack_from('<I',b,o)[0]; o+=4; base=t&0xffff; f64=t&(1<<16)
    if base==0: return None,o
    if base==1: return bool(struct.unpack_from('<I',b,o)[0]),o+4
    if base==2:
        if f64: return struct.unpack_from('<q',b,o)[0],o+8
        return struct.unpack_from('<i',b,o)[0],o+4
    if base==3:
        if f64: return struct.unpack_from('<d',b,o)[0],o+8
        return struct.unpack_from('<f',b,o)[0],o+4
    if base in (4,21,22):
        if base==22: raise Exception('nodepath')
        L=struct.unpack_from('<I',b,o)[0]; o+=4; s=b[o:o+L].decode(); o+=L+((4-L%4)%4)
        return (('&' if base==21 else '')+repr_s(s)) if False else ('SN' if base==21 else 'S', s),o
    if base==20: return ('COLOR',struct.unpack_from('<4f',b,o)),o+16
    if base in (5,6): return ('V2',struct.unpack_from('<2f' if base==5 else '<2i',b,o)),o+8
    if base in (9,10): return ('V3',struct.unpack_from('<3f' if base==9 else '<3i',b,o)),o+12
    raise Exception('variant type %d at %d'%(base,o))
def lit(v):
    if isinstance(v,tuple):
        if v[0]=='S': return '"'+v[1].replace('\\','\\\\').replace('"','\\"').replace('\n','\\n').replace('\t','\\t')+'"'
        if v[0]=='SN': return '&"'+v[1]+'"'
        return '%s%r'%v
    if v is None: return 'null'
    if v is True: return 'true'
    if v is False: return 'false'
    if isinstance(v,float):
        r=repr(v); return r
    return str(v)
def decode(path):
    b=open(path,'rb').read(); o=8
    ni,nc,nl,nt=struct.unpack_from('<4I',b,o); o+=16
    ids=[]
    for i in range(ni):
        L=struct.unpack_from('<I',b,o)[0]; o+=4
        s=''.join(chr(struct.unpack_from('<I',bytes(x^0xb6 for x in b[o+4*k:o+4*k+4]))[0]) for k in range(L)); o+=4*L; ids.append(s)
    cs=[]
    for i in range(nc):
        v,o=rv(b,o); cs.append(v)
    lines={};cols={}
    for i in range(nl):
        a,c=struct.unpack_from('<2I',b,o); o+=8; lines[a]=c
    for i in range(nl):
        a,c=struct.unpack_from('<2I',b,o); o+=8; cols[a]=c
    toks=[]
    for i in range(nt):
        v,ln=struct.unpack_from('<2I',b,o); o+=8
        ty=v&0x7f; data=(v>>8) if v&0x80 else None
        toks.append((ty,data,ln))
    return ids,cs,lines,cols,toks,o,len(b)
def render(path):
    ids,cs,lines,cols,toks,o,n=decode(path)
    out={}; ind=0; cur=1
    for i,(ty,d,cur) in enumerate(toks):
        if i in cols: ind=cols[i]-1
        name=T[ty] if ty<len(T) else '?%d'%ty
        if name in('NEWLINE','EOF'): continue
        if name=='IDENTIFIER': s=ids[d]
        elif name=='ANNOTATION': s=ids[d]
        elif name=='LITERAL': s=lit(cs[d])
        else: s=name
        out.setdefault(cur,(ind,[]))[1].append((name,s))
    res=[]
    for ln in range(1,max(out)+1 if out else 1):
        if ln in out:
            ind,ts=out[ln]; line=''; prev=None
            for nm,s in ts:
                glue = s in (')',']',',','.',':',';') or (s in ('(','[') and prev in ('IDENTIFIER','LITERAL',')',']','preload','super','self','func','assert','await')) or (prev in ('(','[','.','$','ANNOTATION') ) or (nm=='IDENTIFIER' and prev=='ANNOTATION')
                if prev=='ANNOTATION': glue=False
                if s=='=' and prev==':':
                    line=line[:-1].rstrip()+' :='; prev='='; continue
                if s=='}' and prev=='{': line+='}'; prev='}'; continue
                if prev is not None and not glue: line+=' '
                if nm=='ANNOTATION': s='@'+s
                line+=s; prev=nm
            res.append('\t'*ind+line)
        else: res.append('')
    return '\n'.join(res), (o,n)
if __name__=='__main__':
    s,x=render(sys.argv[1]); print(s); print('#end',x,file=sys.stderr)
