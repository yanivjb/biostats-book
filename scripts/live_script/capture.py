# Runs each step in R and keeps what R prints and draws, in out/. Then run build.py.
import subprocess,threading,queue,json,os,sys,tempfile
os.chdir(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0,'.'); HERE=os.getcwd(); TMP=tempfile.mkdtemp()
from steps import STEPS
W,H=4.3,3.7
def cap(width,plots):
    p=subprocess.Popen(['R','--interactive','--no-readline','--no-save','--no-restore','--quiet'],stdin=-1,stdout=-1,stderr=-1,text=True,bufsize=1,cwd=TMP)
    qs=[queue.Queue(),queue.Queue()]
    for s,q in zip((p.stdout,p.stderr),qs):
        threading.Thread(target=lambda s=s,q=q:[q.put(l) for l in s]+[q.put(None)],daemon=True).start()
    def send(c):
        p.stdin.write(c.rstrip('\n')+'\ncat("@@","END\\n",sep="")\nmessage("@@","END")\n');p.stdin.flush()
        r=[]
        for q in qs:
            t=''
            while True:
                l=q.get(timeout=120)
                if l is None: raise SystemExit('R died: '+t)
                if '@@END' in l: t+=l.split('@@END')[0];break
                t+=l
            r.append(t)
        lines=r[0].split('\n'); code=c.rstrip('\n').split('\n')+['cat("@@","END\\n",sep="")']
        keep=[]
        for l in lines:
            if 'message("@@"' in l: continue
            if code and l[2:]==code[0] and l[:2] in('> ','+ '): code.pop(0);continue
            keep.append(l)
        o='\n'.join(keep)
        assert not code,(code,r[0])
        return o,r[1]
    send(f'options(width={width}, cli.width={width}, cli.num_colors=1L, cli.unicode=TRUE)')
    out=[];n=0
    for title,acts in STEPS:
        for k,c,_ in acts:
            if k not in('run','console'):continue
            send(f'while(dev.cur()>1) dev.off(); ragg::agg_png("{HERE}/out/p{n}.png", width={W}, height={H}, units="in", res=192)')
            o,e=send(c); send('invisible(dev.off())')
            out.append(dict(code=c,out=o,err=e)); n+=1
    print(send('cat(nrow(ril_data), ncol(ril_data)); print(table(ril_data$petal_color,useNA="a"))')[0])
    return out
r={'wide':cap(64,1),'narrow':cap(44,0)}
json.dump(r,open('out/cap.json','w'),indent=1)
for x in r['wide']+r['narrow'][2:5]: print('>>>',x['code'][:50]);print('OUT',x['out']);print('ERR',x['err'])
