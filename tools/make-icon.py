"""Draws graphics/quick-settings.png: three bars on a 16x16 grid, with mipmaps of 64, 32, 16 and 8 pixels.

Usage: python tools/make-icon.py graphics/quick-settings.png
"""
import sys,zlib,struct
bars=[(1.5,9,4.5,14.5),(6.5,5.5,9.5,14.5),(11.5,1.5,14.5,14.5)]
def level(n):
    k=16/n; q=8; img=[]
    for y in range(n):
        row=[]
        for x in range(n):
            c=sum(any(a<=(x+(i+.5)/q)*k<c2 and b<=(y+(j+.5)/q)*k<d for a,b,c2,d in bars) for i in range(q) for j in range(q))
            row.append(round(255*c/q/q))
        img.append(row)
    return img
def png(path,w,h,get):
    raw=b''.join(b'\0'+b''.join(bytes(get(x,y)) for x in range(w)) for y in range(h))
    ch=lambda t,d:struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d))
    open(path,'wb').write(b'\x89PNG\r\n\x1a\n'+ch(b'IHDR',struct.pack('>IIBBBBB',w,h,8,6,0,0,0))+ch(b'IDAT',zlib.compress(raw,9))+ch(b'IEND',b''))
L=[];x0=0
for n in(64,32,16,8): L.append((x0,n,level(n))); x0+=n
def g(x,y):
    for o,n,im in L:
        if o<=x<o+n and y<n: return (0,0,0,im[y][x-o])
    return (0,0,0,0)
png(sys.argv[1],x0,64,g)
