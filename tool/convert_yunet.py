"""Turns the YuNet face model into the plain numbers the app reads (assets/face/yunet.bin).

Model: https://github.com/opencv/opencv_zoo/tree/main/models/face_detection_yunet (MIT)
File:  face_detection_yunet_2023mar.onnx
SHA-256: 8f2383e4dd3cfbb4553ea8718107fc0423210dc964f9f4280604804ed2552fa4

Usage: python tool/convert_yunet.py face_detection_yunet_2023mar.onnx assets/face/yunet.bin
Needs only numpy. The face landmark layers are left out: the app does not use them.
"""
import hashlib
import struct
import sys
import numpy as np
def varint(b,i):
    r=s=0
    while True:
        c=b[i]; i+=1; r|=(c&127)<<s; s+=7
        if c<128: return r,i
def msg(b):
    i=0; o={}
    while i<len(b):
        k,i=varint(b,i); f,w=k>>3,k&7
        if w==0: v,i=varint(b,i)
        elif w==2: n,i=varint(b,i); v=b[i:i+n]; i+=n
        elif w==5: v=b[i:i+4]; i+=4
        elif w==1: v=b[i:i+8]; i+=8
        else: raise ValueError(w)
        o.setdefault(f,[]).append(v)
    return o
def ints(l):
    out=[]
    for v in l:
        if isinstance(v,int): out.append(v)
        else:
            i=0
            while i<len(v): x,i=varint(v,i); out.append(x)
    return [x-(1<<64) if x>>63 else x for x in out]
def tensor(b):
    m=msg(b); d=ints(m.get(1,[])); t=m[2][0]; n=m.get(8,[b''])[0].decode()
    ty={1:'<f4',7:'<i8',6:'<i4'}[t]
    a=np.frombuffer(m[9][0],ty) if 9 in m else (np.frombuffer(b''.join(m[4]),'<f4') if 4 in m else np.array(ints(m.get(7,m.get(5,[])))))
    return n,a.reshape(d)
def load(p):
    g=msg(msg(open(p,'rb').read())[7][0]); init=dict(tensor(t) for t in g.get(5,[])); nodes=[]
    for nb in g[1]:
        m=msg(nb); at={}
        for a in m.get(5,[]):
            q=msg(a); k=q[1][0].decode()
            at[k]=ints(q[8]) if 8 in q else q[3][0] if 3 in q else struct.unpack('<f',q[2][0])[0] if 2 in q else q[4][0].decode() if 4 in q else tensor(q[5][0])[1].tolist() if 5 in q else None
        nodes.append((m[4][0].decode(),[x.decode() for x in m.get(1,[])],[x.decode() for x in m[2]],at))
    return nodes,init,[msg(x)[1][0].decode() for x in g[11]],[msg(x)[1][0].decode() for x in g[12]]
SHA256 = '8f2383e4dd3cfbb4553ea8718107fc0423210dc964f9f4280604804ed2552fa4'
if __name__ == '__main__':
    raw = open(sys.argv[1], 'rb').read()
    if hashlib.sha256(raw).hexdigest() != SHA256:
        sys.exit('This is not the expected model file.')
    nodes, init, _, _ = load(sys.argv[1])
    out = [b'YNT1']
    count = 0
    for op, inputs, _, _ in nodes:
        if op != 'Conv' or 'multi_level_kps' in inputs[1]:
            continue
        for name in inputs[1:]:
            out.append(init[name].astype('<f4').tobytes())
            count += init[name].size
    open(sys.argv[2], 'wb').write(b''.join(out))
    print(count, 'numbers')
