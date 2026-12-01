import numpy as np, wave, subprocess, os
SR=44100
rng=np.random.default_rng(7)
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),"..","..","assets","audio")
os.makedirs(OUT,exist_ok=True)
def t(d): return np.arange(int(SR*d))/SR
def env(n,a=0.005,r=0.1,curve=3.0):
    x=np.ones(n); A=max(1,int(a*SR)); x[:A]=np.linspace(0,1,A)
    rel=np.linspace(0,1,n)**0; 
    decay=np.exp(-np.linspace(0,curve,n)); return x*decay
def lowpass(x,cut):
    a=np.exp(-2*np.pi*cut/SR); y=np.zeros_like(x); s=0.0
    for i,v in enumerate(x): s=(1-a)*v+a*s; y[i]=s
    return y
def highpass(x,cut): return x-lowpass(x,cut)
def save(name,x,loop=False):
    x=x/ (np.max(np.abs(x))+1e-9)*0.85
    p=f"/tmp/{name}.wav"
    with wave.open(p,"w") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x*32767).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg","-y","-loglevel","error","-i",p,"-c:a","libvorbis","-q:a","5",f"{OUT}/{name}.ogg"],check=True)

# 1) Krümel aufheben: kurzer, trockener Tick (3 Varianten)
for i,f in enumerate([2400,3000,3600]):
    n=int(SR*0.06); x=rng.normal(0,1,n); x=highpass(x,f)*np.exp(-np.linspace(0,9,n))
    x+=0.4*np.sin(2*np.pi*(f*0.5)*t(0.06))*np.exp(-np.linspace(0,14,n))
    save(f"pickup_{i+1}",x)
# 2) Fegen: Rauschen mit Hüllkurve (wischend)
n=int(SR*0.28); x=rng.normal(0,1,n); x=highpass(lowpass(x,5000),900)
e=np.sin(np.linspace(0,np.pi,n))**1.5; save("sweep",x*e)
# 3) Staubsauger-Loops (nahtlos: ganzzahlige Perioden, Rauschen periodisch gemacht)
def vac(name,base,whine,noise_cut,dur=2.0):
    tt=t(dur); n=len(tt)
    motor=sum((0.6/k)*np.sin(2*np.pi*base*k*tt) for k in range(1,6))
    w=0.25*np.sin(2*np.pi*whine*tt+0.3*np.sin(2*np.pi*3*tt))
    nz=lowpass(rng.normal(0,1,n),noise_cut)
    # Rauschen nahtlos: Crossfade Anfang/Ende
    fade=int(SR*0.2); r=np.linspace(0,1,fade); nz[:fade]=nz[:fade]*r+nz[-fade:]*(1-r); nz=nz
    x=0.5*motor+w+1.2*nz/np.std(nz)*0.35
    save(name,x)
vac("vacuum_small",base=150,whine=1800,noise_cut=3500)   # 2 s, 150 Hz*2 s = ganzzahlig
vac("vacuum_big",base=75,whine=900,noise_cut=1800)
# 4) Münzen: mehrere metallische Pings
n=int(SR*0.7); x=np.zeros(n)
for k,(start,f) in enumerate([(0,2637),(0.07,3136),(0.13,3520),(0.22,2960),(0.3,3951)]):
    s=int(start*SR); tt=t(0.5); m=len(tt)
    ping=(np.sin(2*np.pi*f*tt)+0.5*np.sin(2*np.pi*f*2.76*tt)+0.3*np.sin(2*np.pi*f*5.4*tt))*np.exp(-tt*9)
    x[s:s+m]+=ping[:n-s]*(0.9-0.1*k)
save("coins",x)
# 5) Kauf-Jingle: zwei aufsteigende Töne (Glocke)
def bell(f,d=0.45):
    tt=t(d); return (np.sin(2*np.pi*f*tt)+0.4*np.sin(2*np.pi*f*2*tt)+0.2*np.sin(2*np.pi*f*3*tt))*np.exp(-tt*6)
x=np.zeros(int(SR*0.7)); a=bell(784); b=bell(1175); x[:len(a)]+=a; s=int(0.12*SR); x[s:s+len(b)]+=b
save("buy",x)
# 6) Beutel voll: dumpfer Plopp
tt=t(0.25); f=180*np.exp(-tt*6)+60; x=np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-tt*14); save("bag_full",x)
# 7) Turbo: aufsteigendes Rauschen + Ton
tt=t(0.9); n=len(tt); f=200+1800*(tt/0.9)**2
x=0.6*np.sin(2*np.pi*np.cumsum(f)/SR)+0.5*highpass(rng.normal(0,1,n),1500)*(tt/0.9)
x*=np.minimum(1,(0.9-tt)*8); save("turbo",x)
# 8) Espresso: kurzes Blubbern
n=int(SR*0.6); x=np.zeros(n)
for k in range(9):
    s=int(rng.uniform(0,0.45)*SR); tt=t(0.08); f=rng.uniform(400,900)*(1+tt*6)
    x[s:s+len(tt)]+=np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-tt*40)
save("espresso",x)
# 9) Türklingel (Schwiegermutter): Ding-Dong
x=np.zeros(int(SR*1.4)); a=bell(659,0.8); b=bell(523,0.9)
x[:len(a)]+=a; s=int(0.45*SR); x[s:s+len(b)]+=b; save("doorbell",x)
# 10) UI-Klick
tt=t(0.04); x=np.sin(2*np.pi*1200*tt)*np.exp(-tt*120); save("ui_click",x)
print(sorted(os.listdir(OUT)))
