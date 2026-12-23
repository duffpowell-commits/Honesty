import struct,sys,hashlib
def parse(p):
    d=open(p,'rb').read()
    assert d[:4]==b'GDPC',d[:4]
    fmt,ma,mi,pa,flags=struct.unpack_from('<5I',d,4)
    base=struct.unpack_from('<Q',d,24)[0]
    off=32
    diro=None
    if fmt>=3:
        diro=struct.unpack_from('<Q',d,32)[0]; off=40
    off+=16*4
    if diro: off=diro
    n=struct.unpack_from('<I',d,off)[0]; off+=4
    ents=[]
    for i in range(n):
        L=struct.unpack_from('<I',d,off)[0]; off+=4
        path=d[off:off+L].rstrip(b'\0').decode(); off+=L
        o,s=struct.unpack_from('<QQ',d,off); off+=16
        md5=d[off:off+16].hex(); off+=16
        fl=struct.unpack_from('<I',d,off)[0]; off+=4
        data=d[base+o:base+o+s] if fmt>=2 else d[o:o+s]
        ents.append((path,s,md5,fl,data))
    return (fmt,ma,mi,pa,flags),ents
if __name__=='__main__':
    h,e=parse(sys.argv[1]); print(h,len(e))
    for p,s,m,f,_ in e: print(s,m,f,p)
