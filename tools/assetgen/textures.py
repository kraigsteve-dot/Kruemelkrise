import numpy as np
from PIL import Image
import os
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),"..","..","assets","textures"); os.makedirs(OUT,exist_ok=True)
rng=np.random.default_rng(11)
N=512
def pnoise(scale, n=N):
    """Periodische (kachelbare) Rauschtextur über FFT-Filter. scale = grobe Strukturgröße in px."""
    w=rng.normal(0,1,(n,n)); F=np.fft.fft2(w)
    fx=np.fft.fftfreq(n)[:,None]; fy=np.fft.fftfreq(n)[None,:]
    r=np.sqrt(fx**2+fy**2); filt=np.exp(-(r*scale)**2)
    x=np.real(np.fft.ifft2(F*filt)); x=(x-x.mean())/x.std(); return x
def save(name,arr):
    Image.fromarray(np.clip(arr*255,0,255).astype(np.uint8)).save(f"{OUT}/{name}.png",optimize=True)
def normal_from_height(h,strength=2.0):
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))*strength; dy=(np.roll(h,-1,0)-np.roll(h,1,0))*strength
    nz=np.ones_like(h); n=np.stack([-dx,-dy,nz],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True)
    return n*0.5+0.5

# --- Teppich: dichter Flor, leichte Wolken, warmes Rot ---
fiber=pnoise(1.2); clump=pnoise(6); cloud=pnoise(60)
h=0.55*fiber+0.35*clump+0.2*cloud; h=(h-h.min())/(h.max()-h.min())
base=np.array([0.62,0.20,0.18]); light=np.array([0.80,0.34,0.28]); dark=np.array([0.38,0.10,0.10])
t=h[...,None]; col=dark*(1-t)+light*t
col=col*0.7+base*0.3
save("carpet_albedo",col); save("carpet_normal",normal_from_height(h,3.0))

# --- Holzboden: Dielen mit Maserung und Fugen ---
planks=4; pw=N//planks
y,x=np.mgrid[0:N,0:N].astype(float)
col=np.zeros((N,N,3)); h=np.zeros((N,N))
warp=pnoise(60)*6
grain_noise=pnoise(2)
pnoise_cache=np.clip(pnoise(1.0)*0.4+np.repeat(pnoise(3)[:, :1],N,1)*0+pnoise(8)*0.6,-3,3)
for p in range(planks):
    x0=p*pw; tone=rng.uniform(0.85,1.15); offset=rng.uniform(0,N)
    cut=int(rng.uniform(0,N))                      # Stoßfuge der Diele
    sl=slice(x0,x0+pw)
    xx=x[:,sl]-x0; yy=(y[:,sl]+offset)%N
    grain=0.5+0.5*np.sin((xx*0.22+warp[:,sl]*0.25+np.sin(yy/N*2*np.pi*2+p)*1.2)*2.2)
    grain=grain**1.8
    g=0.35*grain+0.65*(pnoise_cache[:,sl]*0.18+0.55)
    c0=np.array([0.42,0.28,0.17])*tone; c1=np.array([0.62,0.44,0.28])*tone
    col[:,sl]=c0*(1-g[...,None])+c1*g[...,None]
    h[:,sl]=g*0.3+0.7
    col[:,x0:x0+2]*=0.35; h[:,x0:x0+2]=0.0          # Längsfuge
    col[cut:cut+2,sl]*=0.35; h[cut:cut+2,sl]=0.0     # Querfuge
save("wood_albedo",col); save("wood_normal",normal_from_height(h,2.0))

# --- Tapete: Creme mit feinen Streifen und leichtem Muster ---
stripes=0.5+0.5*np.cos(x/N*2*np.pi*16)
paper=pnoise(1.5)*0.5+pnoise(30)*0.5
base=np.array([0.91,0.88,0.80])
col=base*(1-0.04*stripes[...,None])*(1+0.025*paper[...,None])
save("wallpaper_albedo",col)

# --- Sofastoff: Leinwandbindung in Blau ---
weave=(np.sin(x/N*2*np.pi*128)*np.sin(y/N*2*np.pi*128))
weave=0.5+0.5*np.sign(weave)*np.abs(weave)**0.5
var=pnoise(20)*0.5+0.5
base=np.array([0.22,0.32,0.52])
col=base*(0.82+0.25*weave[...,None])*(0.93+0.1*var[...,None])
save("fabric_albedo",col); save("fabric_normal",normal_from_height(weave,1.5))
print(sorted(os.listdir(OUT)))
