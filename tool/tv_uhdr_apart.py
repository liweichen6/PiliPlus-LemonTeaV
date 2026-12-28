#!/usr/bin/env python3
"""tool/tv_uhdr_apart.py SAVED.jpg [--pq COPY.png | --hlg COPY.png] [--screen SHOT.png] [--mpv PICTURE.png] [--out FOLDER]

Takes an Ultra HDR JPEG of M20.20 / M20.22 apart on the Mac: the SDR picture, the gain map and its numbers, and the light
the two give together (Knee(0.75) + MOST = 4). numpy and ffmpeg only. With
  --pq / --hlg  the frame's own copy (the patch keeps one as a PNG): how near SDR times gain is to its light
  --screen      a screencap of the same paused frame, fullscreen and bare: the SDR picture against the screen's
  --mpv         mpv's 截图 of the same frame: the same against mpv's
  --out         writes sdr.jpg, gain.jpg and a picture with the three side by side there
Prints PASS or FAIL for the marks of CASES.md. Pictures of videos stay in .scratch/."""
import argparse,os,re,struct,subprocess,sys,warnings
import numpy as np
warnings.filterwarnings('ignore')
WHITE=203.; KNEE=0.75; SPAN=1.-KNEE; MOST=4.
def knee(x,peak):
    if x<=KNEE or peak<=1: return x
    p=peak-KNEE; t=x-KNEE; return KNEE+SPAN*t*(1+t*SPAN/(p*p))/(SPAN+t)
def size(p):
    r=subprocess.run(['ffprobe','-v','error','-select_streams','v:0','-show_entries','stream=width,height','-of','csv=p=0',p],capture_output=True,text=True).stdout.strip().rstrip(','); return tuple(map(int,r.split(',')[:2]))
def load(p,bits=8,data=None):
    f,t=('rgb24',np.uint8) if bits==8 else ('rgb48le',np.uint16)
    if data is not None: p='/dev/stdin'
    w,h=jsize(data) if data is not None else size(p)
    a=['ffmpeg','-v','error']+(['-f','image2pipe','-c:v','mjpeg','-i','-'] if data is not None else ['-i',p])+['-frames:v','1','-f','rawvideo','-pix_fmt',f,'-']
    d=subprocess.run(a,input=data,capture_output=True).stdout; return np.frombuffer(d,t).reshape(h,w,3)
# ---- the file
def segments(b,at=0):
    """(marker, payload, where the payload starts) up to the scan, for the JPEG at [at]"""
    assert b[at:at+2]==b'\xff\xd8','no JPEG at %d'%at; i=at+2; r=[]
    while b[i]==0xFF:
        m=b[i+1]
        if m==0xFF: i+=1; continue
        n,=struct.unpack('>H',b[i+2:i+4]); r.append((m,b[i+4:i+2+n],i+4)); i+=2+n
        if m==0xDA: break
    return r
def jsize(b,at=0):
    for m,p,_ in segments(b,at):
        if 0xC0<=m<=0xCF and m not in(0xC4,0xC8,0xCC): return struct.unpack('>HH',p[1:5])[::-1]
def end(b,at):
    """after this JPEG's own EOI: past the scans, whose FF bytes are stuffed"""
    s=segments(b,at); i=s[-1][2]+len(s[-1][1])
    while True:
        i=b.index(b'\xff',i)
        if b[i+1]==0 or 0xD0<=b[i+1]<=0xD7 or b[i+1]==0xFF: i+=2 if b[i+1]!=0xFF else 1; continue
        if b[i+1]==0xD9: return i+2
        n,=struct.unpack('>H',b[i+2:i+4]); i+=2+n
def mpf(b):
    for m,p,at in segments(b):
        if m==0xE2 and p[:4]==b'MPF\0':
            t=at+4; q='>' if b[t:t+2]==b'MM' else '<'; o,=struct.unpack(q+'I',b[t+4:t+8]); n,=struct.unpack(q+'H',b[t+o:t+o+2]); r=[]
            for k in range(n):
                g,y,c,v=struct.unpack(q+'HHII',b[t+o+2+12*k:t+o+14+12*k])
                if g==0xB002:
                    for j in range(c//16): a,z,f,_,_=struct.unpack(q+'IIIHH',b[t+v+16*j:t+v+16*j+16]); r.append((f+t if f else 0,z))
            return r
def xmp(b,at=0):
    return b' '.join(p for m,p,_ in segments(b,at) if m==0xE1 and b'ns.adobe.com/xap' in p[:40]).decode('utf8','replace')
def hdrgm(x):
    """the gain map's numbers in XMP: attributes, or lists of three"""
    r={}
    for k in('Version','GainMapMin','GainMapMax','Gamma','OffsetSDR','OffsetHDR','HDRCapacityMin','HDRCapacityMax','BaseRenditionIsHDR'):
        m=re.search(r'hdrgm:%s="([^"]*)"'%k,x); v=[m[1]] if m else None
        if not v:
            m=re.search(r'<hdrgm:%s>(.*?)</hdrgm:%s>'%(k,k),x,re.S)
            if m: v=re.findall(r'<rdf:li>([^<]*)</rdf:li>',m[1]) or [m[1].strip()]
        if v: r[k]=v if k in('Version','BaseRenditionIsHDR') else [float(q) for q in v]
    return r
def iso(b,at):
    """ISO 21496-1's numbers in an APP2, in the words of XMP's"""
    for m,p,_ in segments(b,at):
        k=b'urn:iso:std:iso:ts:21496:-1\0'
        if m==0xE2 and p.startswith(k) and len(p)>len(k)+4:
            d=p[len(k):]; flags=d[4]; i=5; n=3 if flags&0x80 else 1; u=lambda f:struct.unpack('>'+f,d[i:i+4])[0]; v=[]
            if flags&8:
                den=u('I'); i+=4
                def frac(s):
                    nonlocal i; a=u('i' if s else 'I'); i+=4; return a/den
            else:
                def frac(s):
                    nonlocal i; a=u('i' if s else 'I'); i+=4; q=u('I'); i+=4; return a/q if q else 0
            r=dict(HDRCapacityMin=[frac(0)],HDRCapacityMax=[frac(0)],GainMapMin=[],GainMapMax=[],Gamma=[],OffsetSDR=[],OffsetHDR=[],basePrimaries=bool(flags&0x40))
            for _ in range(n):
                for k2,s in(('GainMapMin',1),('GainMapMax',1),('Gamma',0),('OffsetSDR',1),('OffsetHDR',1)): r[k2].append(frac(s))
            return r
def icc(b):
    p=b''.join(p[14:] for m,p,_ in segments(b) if m==0xE2 and p[:12]==b'ICC_PROFILE\0')
    if not p: return None,None
    n,=struct.unpack('>I',p[128:132]); t={p[132+12*k:136+12*k]:struct.unpack('>II',p[136+12*k:144+12*k]) for k in range(n)}
    xyz=lambda k:np.array(struct.unpack('>iii',p[t[k][0]+8:t[k][0]+20]))/65536; o,z=t[b'desc']; d=p[o:o+z]
    name=d[28:].decode('utf-16-be','replace').strip('\0') if d[:4]==b'mluc' else d[12:].decode('latin1').strip('\0')
    return name,np.array([xyz(b'rXYZ'),xyz(b'gXYZ'),xyz(b'bXYZ')]).T
# ---- light
def dec(c): c=np.asarray(c,np.float64)/255; return np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
def enc(x): x=np.clip(x,0,1); return 255*np.where(x<=.0031308,12.92*x,1.055*np.power(x,1/2.4)-.055)
def pq(v): p=np.power(v,1/78.84375); return 10000*np.power(np.maximum(p-.8359375,0)/(18.8515625-18.6875*p),1/.1593017578125)
def hlg(v):
    e=np.where(v<=.5,v*v/3,(np.exp((v-.55991073)/.17883277)+.28466892)/12); y=e@np.array([.2627002,.6779981,.0593017]); return 1000*np.power(np.maximum(y,1e-12),.2)[...,None]*e
P3=np.array([[1.3435783,-.2821797,-.0613986],[-.0652975,1.0757880,-.0104905],[.0028218,-.0195985,1.0167767]])
TO709=np.array([[1.2249402,-.2249402,0],[-.0420570,1.0420570,0],[-.0196376,-.0786360,1.0982736]])
LUMA=np.array([.2126,.7152,.0722]); YP3=np.array([.2289746,.6917385,.0792869])
def inside(p):
    y=p@YP3; m=p.min(-1); s=np.where(m<0,y/np.maximum(y-m,1e-12),1.)[...,None]; return y[...,None]+(p-y[...,None])*s
def up(g,w,h):
    """the gain map at the picture's size, between its points as a gallery does it"""
    H,W=g.shape[:2]; x=np.clip((np.arange(w)+.5)*W/w-.5,0,W-1); y=np.clip((np.arange(h)+.5)*H/h-.5,0,H-1); x0=x.astype(int); y0=y.astype(int); x1=np.minimum(x0+1,W-1); y1=np.minimum(y0+1,H-1); fx=(x-x0)[None,:]; fy=(y-y0)[:,None]
    return ((g[y0][:,x0]*(1-fx)+g[y0][:,x1]*fx)*(1-fy)+(g[y1][:,x0]*(1-fx)+g[y1][:,x1]*fx)*fy)
def grid(a,box,n=(128,72)):
    x0,y0,x1,y1=box; r=[]
    for j in range(n[1]):
        for i in range(n[0]):
            cx=x0+(i+.5)*(x1-x0)/n[0]; cy=y0+(j+.5)*(y1-y0)/n[1]; k=max(1,int((x1-x0)/1920*2)); r.append(a[max(0,int(cy)-k):int(cy)+k+1,max(0,int(cx)-k):int(cx)+k+1].reshape(-1,3).astype(float).mean(0))
    return np.array(r)
A=argparse.ArgumentParser(description=__doc__,formatter_class=argparse.RawDescriptionHelpFormatter); A.add_argument('file')
for k in('pq','hlg','screen','mpv','out'): A.add_argument('--'+k)
A=A.parse_args(); bad=[]
def mark(ok,t): print('  %s %s'%('PASS' if ok else 'FAIL',t)); bad.append(t) if not ok else None
b=open(A.file,'rb').read()
if b[:2]!=b'\xff\xd8': sys.exit('not a JPEG: '+repr(b[:8]))
w,h=jsize(b); name,prim=icc(b); print('%s: %d KB, SDR picture %dx%d, colors %s'%(os.path.basename(A.file),len(b)//1024,w,h,name or 'none named (sRGB)'))
first=end(b,0); at=None; t=mpf(b)
if t and len(t)>1: at=t[1][0]; print('  MPF names %d pictures; the second at %d, %d KB'%(len(t),at,t[1][1]//1024))
elif b.find(b'\xff\xd8\xff',first)>=0: at=b.find(b'\xff\xd8\xff',first); print('  no MPF; another JPEG at %d'%at)
p3=prim is not None and np.abs(prim-np.array([[.51512,.29198,.15710],[.24120,.69225,.06657],[-.00105,.04189,.78407]])).max()<.01
mark(p3,'the SDR picture says Display P3')
sdrb=b[:first]; sdr=load(None,8,sdrb); lin=dec(sdr); light=None
if at is None: print('  NO GAIN MAP: right only for a frame with nothing over 203 nits')
else:
    gb=b[at:]; n=hdrgm(xmp(b,at)); i=iso(b,at); print('  gain map %dx%d, XMP %s, ISO 21496-1 %s'%(*jsize(b,at),n or 'none',i or 'none')); n=n if 'GainMapMax' in n else i
    if not n: sys.exit('the second picture has no gain map numbers')
    g=load(None,8,gb).astype(float); mark(np.abs(g.max(2)-g.min(2)).max()<=3,'the gain map is grey, one gain for all three colors')
    three=lambda k,d:(n.get(k) or [d])[0]; lo,hi,gamma,e0,e1=three('GainMapMin',0),three('GainMapMax',1),three('Gamma',1),three('OffsetSDR',0),three('OffsetHDR',0)
    c0,c1=three('HDRCapacityMin',0),three('HDRCapacityMax',1); print('  gain %.2f to %.2f times: ratioMax, %.0f nits at most; gamma %g, offsets %g and %g'%(2**lo,2**hi,2**hi*WHITE,gamma,e0,e1))
    print('  displayRatioForFullHdr %.2f: the whole gain from a screen of %.2f times SDR white on, %.0f nits'%(2**c1,2**c1,2**c1*WHITE))
    k=up(g[...,1]/255,w,h)**(1/gamma); light=(lin+e0)*np.exp2(lo+(hi-lo)*k)[...,None]-e1
    m=light.max(2)*WHITE; peak=2**hi; p97=np.percentile(m,97)/WHITE; full=2**c1
    print('  on a screen of H times SDR white a gallery takes the gain to the power W; what 203, 500 and 1000 nits show as, and how much it cuts off:')
    for H in(2,3,5,8):
        W=min(1,max(0,(np.log2(H)-c0)/(c1-c0))) if c1>c0 else 1.; f=lambda n:min(H,(n/WHITE)*(knee(n/WHITE,peak)/(n/WHITE))**(1-W))*WHITE; W0=min(1,np.log2(H)/hi) if hi>0 else 1.
        d=m/WHITE*(lin.max(2)/np.maximum(m/WHITE,1e-9))**(1-W); print('    H=%d: W %.2f (by the peak it would be %.2f), %3.0f %3.0f %4.0f nits, %.2f%% of the picture cut off'%(H,W,W0,f(203),f(500),f(1000),100*(d>=H).mean()))
    want=min(peak,MOST,max(2,p97)); mark(1<full<=min(peak,MOST)*1.001,'displayRatioForFullHdr is over 1 and not over min(ratioMax, %.0f)'%MOST); mark(abs(full/want-1)<.1,'it is the 97th percentile of the light, %.2f, clamped to [2, %.0f] and not over the peak: %.2f against %.2f'%(p97,MOST,full,want))
    print('  light of the two together: median %.2f, 95%% %.0f, 99.9%% %.0f, most %.0f nits; %.1f%% of the picture over 203'%(np.median(m),np.percentile(m,95),np.percentile(m,99.9),m.max(),100*(m>WHITE).mean()))
c=A.pq or A.hlg
if c and light is not None:
    a=load(c,16)/65535.; own=inside((pq(a) if A.pq else hlg(a))@P3.T); mo=own.max(2); ml=light.max(2)*WHITE; print('against the frame\'s own light (%s): most %.0f nits'%(os.path.basename(c),mo.max()))
    for lo2,hi2 in((1,10),(10,50),(50,203),(203,1000),(1000,4000),(4000,20000)):
        k=(mo>=lo2)&(mo<hi2)
        if k.sum()>500: q=ml[k]/mo[k]; print('  %5d-%-5d nits, %7d px: SDR times gain %.3f of it, 10%% to 90%% %.3f to %.3f'%(lo2,hi2,k.sum(),np.median(q),*np.percentile(q,[10,90])))
    k=(mo>=10); q=ml[k]/mo[k]; mark(abs(np.median(q)-1)<.03 and np.mean(np.abs(q-1)<.1)>.8,'from 10 nits up: median %.3f of the light, %.1f%% of the pixels within 10%%'%(np.median(q),100*np.mean(np.abs(q-1)<.1)))
    u=own/np.maximum(own.max(2),1e-9)[...,None]; v=light/np.maximum(light.max(2),1e-9)[...,None]; k=mo>=10; print('  color, each of R:G:B as a share of the strongest: off by %s in the mean'%np.abs(u-v)[k].mean(0).round(3))
def against(tag,other,box,p3of):
    o=grid(other,box); q=np.arange(len(o))<128*60; mine=grid(sdr if p3of else enc(lin@TO709.T),(0,0,w,h)); lo,lm=o@LUMA,mine@LUMA; v=q&(lo>=8)&(lo<235)
    r=lambda z:dec(z)[v].mean(0)/dec(z)[v].mean(); d=100*(np.median(lm[v])/np.median(lo[v])-1); hue=100*(r(mine)/r(o)-1)
    print('SDR picture against %s: median luma %.1f against %.1f (%+.0f%%), mean difference %.1f of 255, R:G:B in light %s%%, same place %.4f'%(tag,np.median(lm[v]),np.median(lo[v]),d,np.abs(mine-o)[v].mean(),hue.round(1),np.corrcoef(lm[q],lo[q])[0,1]))
    print('  by the other\'s luma: '+' '.join('%d-%d:%+.0f'%(x,y,np.median((lm-lo)[q&(lo>=x)&(lo<y)])) for x,y in((0,8),(8,24),(24,64),(64,128),(128,192),(192,256)) if (q&(lo>=x)&(lo<y)).sum()>8)); return d,hue
if A.screen:
    s=load(A.screen); H,W=s.shape[:2]; x=min(W,H*w/h); y=min(H,W*h/w); d,hue=against('the screen\'s',s,((W-x)/2,(H-y)/2,(W+x)/2,(H+y)/2),True); mark(abs(d)<15 and np.abs(hue).max()<=10,'median luma within 15% of the screen\'s, each color within 10%')
if A.mpv: m=load(A.mpv); against('mpv\'s',m,(0,0,m.shape[1],m.shape[0]),False)
if A.out:
    os.makedirs(A.out,exist_ok=True); open(A.out+'/sdr.jpg','wb').write(sdrb)
    if at is not None:
        open(A.out+'/gain.jpg','wb').write(gb); W=960; H=round(W*h/w); s=max(1,w//W); f=lambda z:z[::s,::s].clip(0,255).astype(np.uint8); g1=up(g[...,1],w,h)[...,None].repeat(3,2); q=np.concatenate([f(sdr),f(g1),f(enc(light/np.exp2(hi/2)))],1)
        subprocess.run(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','%dx%d'%(q.shape[1],q.shape[0]),'-i','-',A.out+'/three.jpg'],input=q.tobytes()); print('wrote %s: the SDR picture, the gain, and the light with the middle of its range as white'%(A.out+'/three.jpg'))
print('ALL PASS' if not bad else 'FAILED: '+'; '.join(bad))
