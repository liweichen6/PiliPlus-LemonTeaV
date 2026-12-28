#!/usr/bin/env python3
"""One uinput keyboard kept open on the TV, fed from a file queue.
start: tool/tv_vk.py serve    (background; ends on 'quit')
send : tool/tv_vk.py KEY MS [KEY MS | wait MS]...   queued; prints when the last is due
Key codes are Linux's (Generic.kl maps them)."""
import sys, json, os, time, subprocess
R=os.environ['R']; Q=R+'/vk.queue'
K=dict(enter=28,select=353,up=103,down=108,left=105,right=106,back=158,playpause=164,next=163,prev=165,ff=208,rew=168,play=207,pause=201,menu=139,setup=141,config=171)
if sys.argv[1]=='serve':
    open(Q,'w').close()
    log=open(R+'/vk.log','a')
    p=subprocess.Popen(['adb','-s',os.environ['ANDROID_SERIAL'],'shell','uinput','-'],stdin=subprocess.PIPE,stdout=log,stderr=log,text=True)
    def w(o): p.stdin.write(json.dumps(o)+'\n'); p.stdin.flush()
    w(dict(id=1,command='register',name='m27 test keyboard',vid=0x18d1,pid=0x7a01,bus='bluetooth',configuration=[dict(type=100,data=[1]),dict(type=101,data=sorted(set(K.values())))]))
    f=open(Q)
    while p.poll() is None:
        l=f.readline()
        if not l: time.sleep(0.01); continue
        if l.strip()=='quit': break
        w(json.loads(l))
    p.stdin.close(); p.wait(timeout=10)
else:
    out=[]; total=0; a=sys.argv[1:]
    for k,ms in zip(a[::2],a[1::2]):
        ms=int(ms); total+=ms
        if k=='wait': out.append(dict(id=1,command='delay',duration=ms)); continue
        c=K[k]
        out+= [dict(id=1,command='inject',events=[1,c,1,0,0,0]),dict(id=1,command='delay',duration=ms),dict(id=1,command='inject',events=[1,c,0,0,0,0])]
    with open(Q,'a') as f: f.write(''.join(json.dumps(o)+'\n' for o in out))
    time.sleep(total/1000+0.15)
