import struct
def write(path,V,F):
    "V: lista de (pos3, normal3, rgb3 0-1); F: índices"
    with open(path,"wb") as f:
        f.write(b"version 2.00\n"); f.write(struct.pack("<HBBII",12,40,12,len(V),len(F)))
        for p,n,c in V: f.write(struct.pack("<8f4b4B",*p,*n,0,0,0,0,0,127,*[max(0,min(255,round(x*255))) for x in c],255))
        for t in F: f.write(struct.pack("<3I",*t))
