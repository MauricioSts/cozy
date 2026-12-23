# Joga a demo web inteira no Chromium com o robo. uso: python3 testes/navegador.py [etapa] [segundos] [lancheira]
import sys,time,threading,http.server,functools,os
from playwright.sync_api import sync_playwright
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/saida/web';H=functools.partial(http.server.SimpleHTTPRequestHandler,directory=R);H.log_message=lambda *a:None
class Q(http.server.SimpleHTTPRequestHandler):
    def __init__(s,*a,**k):super().__init__(*a,directory=R,**k)
    def log_message(s,*a):pass
srv=http.server.ThreadingHTTPServer(('127.0.0.1',8765),Q);threading.Thread(target=srv.serve_forever,daemon=True).start()
et=sys.argv[1]if len(sys.argv)>1 else'0';lim=float(sys.argv[2])if len(sys.argv)>2 else 500;lan=sys.argv[3]if len(sys.argv)>3 else'tres'
os.makedirs('/tmp/web',exist_ok=True);L=[];mal=[]
with sync_playwright()as p:
    b=p.chromium.launch(args=['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist','--autoplay-policy=user-gesture-required']);g=b.new_page(viewport={'width':640,'height':400})
    g.on('console',lambda m:(L.append(m.text),mal.append(m.text)if m.type=='error'else None));g.on('pageerror',lambda e:mal.append('PAGE '+str(e)))
    t=time.time();g.goto(f'http://127.0.0.1:8765/index.html?robo=1&vel=2.5&lingua=pt_BR&etapa={et}&lancheira={lan}');n=0
    while time.time()-t<lim:
        g.wait_for_timeout(10000);n+=1
        if n==1:g.mouse.click(5,395)
        if n%3==1:g.screenshot(path=f'/tmp/web/{int(et):02d}_{n:03d}.png')
        if any('TERMINOU'in x or'TRAVOU'in x for x in L):break
    print('\n'.join(x for x in L if'ETAPA'in x or'ROBO'in x or'FASE'in x)[-1500:]);print('tempo',round(time.time()-t),'s | erros no console:',len(mal));print('\n'.join(mal[:8])[:1500]);b.close()
