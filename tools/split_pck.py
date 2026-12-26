#!/usr/bin/env python3
"""Cuts one Godot 4.5 pack (format 3) into several complete packs.
The game loads every part of an update as a pack of its own, so a plain cut through the bytes would not work.
   split_pck.py <in.pck> <out folder> <most bytes per part>      prints the files it made"""
import struct,sys,os
def read(f):
    d=open(f,'rb').read();h=struct.unpack_from('<4s5I',d,0)
    assert h[0]==b'GDPC' and h[1]==3,('not a format 3 pack',h[:2])
    base,at=struct.unpack_from('<QQ',d,24)
    assert h[5]&1==0,'encrypted'
    n,=struct.unpack_from('<I',d,at);p=at+4;L=[]
    for _ in range(n):
        k,=struct.unpack_from('<I',d,p);name=d[p+4:p+4+k];p+=4+k
        o,s=struct.unpack_from('<QQ',d,p);md5=d[p+16:p+32];fl,=struct.unpack_from('<I',d,p+32);p+=36
        L.append((name,d[base+o:base+o+s],md5,fl))
    return d[:24],h[5],L
def write(f,head,flags,L):
    pad=lambda b,a:b'\0'*(-len(b)%a)
    out=bytearray(head+b'\0'*(16+64));out+=pad(out,32);base=len(out);dr=bytearray(struct.pack('<I',len(L)))
    for name,data,md5,fl in L:
        dr+=struct.pack('<I',len(name))+name+struct.pack('<QQ',len(out)-base,len(data))+md5+struct.pack('<I',fl)
        out+=data;out+=pad(out,32)
    struct.pack_into('<I',out,20,flags|2);struct.pack_into('<QQ',out,24,base,len(out));open(f,'wb').write(out+dr)
if __name__=='__main__':
    src,out,most=sys.argv[1],sys.argv[2],int(sys.argv[3]);head,flags,L=read(src);parts=[];size=1e18
    for e in L:
        k=len(e[1])+len(e[0])+100
        if size+k>most: parts.append([]);size=200
        parts[-1].append(e);size+=k
    for i,p in enumerate(parts):
        f=os.path.join(out,f'patch{i}.pck');write(f,head,flags,p);print(f)
