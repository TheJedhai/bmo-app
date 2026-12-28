# Quadros dos bichos (v2): de lado para andar/cheirar/lamber, de frente parado.
# Fonte única: gera as tiras de conferência e o arquivo Dart com os quadros.
import json, sys
from PIL import Image, ImageDraw
PAL={'a':'#A3A1B5','A':'#6F6D84','B':'#26222F','w':'#FFF1D6','k':'#8F5A4B','t':'#F0B98D','x':'#14112F','p':'#FF8FB1','y':'#FFD25E','c':'#C9C2F2','m':'#5B50B8'}
FRONT={
 'Balder':['..aaaaa....', '.AaaaaaaA..', 'AAaaaaaaAA.', 'AAaxaaxaAA.', 'AAaaaaaaAA.', '.AaaxxaaA..', '..aaaaaa..a', '..aaaaaa.aa', '..aaaaaaaaa', '..aaaaaaaa.', '..aaaaaaaa.', '..ww.ww.ww.'],
 'Zuko':['..wwwww....', '.cwwwwwwc..', 'ccwwwkkwcc.', 'ccwxwkxwcc.', 'ccwwwkkwcc.', '.cwwxxwwc..', '..wwwwww..w', '..wwwwww.ww', '..wwwwwwwww', '..wwwwwwww.', '..wwwwwwww.', '..cc.cc.cc.'],
 'Bartolomeu':['B.....B....', 'BB...BB....', 'BBBBBBB....', 'ByBBByB....', 'BBBpBBB..B.', '.BBBBB....B', '.BBBBBB...B', '.BBBBBBB..B', '.BBBBBBBB.B', '.BBBBBBBBB.', '.BB.BB.BB..'],
 'Nyako':['k.....k....', 'kt...tk....', 'wtktktw....', 'wxwwwxw....', 'wwwpwww..w.', '.wwwww....w', '.wwwwww...w', '.wwwwwww..w', '.wwwwwwww.w', '.wwwwwwwww.', '.cc.cc.cc..'],
}
COR={
 'Balder':dict(C='a',E='A',X='x',N='x',P='w',F='A',G='w',K='a',Z='A',L='p',D='x'),
 'Zuko':dict(C='w',E='c',X='x',N='x',P='c',F='c',G='c',K='k',Z='k',L='p',D='x'),
 'Bartolomeu':dict(C='B',E='B',X='y',N='p',P='B',F='x',G='x',T='B',S='B',Z='x',L='p'),
 'Nyako':dict(C='w',E='t',X='x',N='p',P='c',F='c',G='c',T='t',S='k',Z='k',L='p'),
}
class G:
    def __init__(s,w,h): s.w,s.h=w,h; s.c=[['.']*w for _ in range(h)]
    def put(s,x,y,v):
        if 0<=x<s.w and 0<=y<s.h and v!='.': s.c[y][x]=v
    def clear(s,x,y):
        if 0<=x<s.w and 0<=y<s.h: s.c[y][x]='.'
    def stamp(s,rows,x,y):
        for j,r in enumerate(rows):
            for i,ch in enumerate(r): s.put(x+i,y+j,ch)
    def rows(s): return [''.join(r) for r in s.c]
def pintar(nome,rows): return [''.join(COR[nome].get(ch,ch) if ch!='.' else '.' for ch in r) for r in rows]

PERNA={'n':[0,0,0],'f':[0,1,1],'b':[0,-1,-1],'u':[0,1,None]}
def perna(g,x,y0,forma,cp,cpata):
    linhas=PERNA[forma]; ult=max(i for i,d in enumerate(linhas) if d is not None)
    for i,d in enumerate(linhas):
        if d is None: continue
        for k in range(2): g.put(x+d+k,y0+i,cpata if i==ult else cp)
# trote: par A = perto-trás + longe-frente; par B = longe-trás + perto-frente.
# (A, B, cabeça desce 1 no apoio)
TROTE=[('f','b',1),('n','u',0),('b','f',1),('u','n',0)]
PARADO=('n','n',0)

# ---------------- cachorro, 20x12, olhando para a direita ----------------
W_CAO=22
CAO_CABECA=[      # col 8..16, linhas 0..5
 '..CCCC...',
 '.CCKKKC..',
 'EECKXKCC.',
 'EECKKKCCN',
 'EECCCCCC.',
 '.ECCCCC..',
]
CAO_CABECA_FRENTE=[  # olhando para a gente (para virar e para ficar de pé parado)
 '..CCCCC..',
 '.ECCCCCE.',
 'EECCCKKEE',
 'EECXCKXEE',
 'EECCCKKEE',
 '.ECCDDCE.',
]
CAO_TRONCO=['...CCCCCCCCCCCCC', '..CCCCCCCCCCCCCC', '..CCCCCCCCCCCCCC']  # linhas 6..8
CAO_RABO=[[(2,4),(3,5)],[(1,4),(2,5)],[(3,4),(3,5)]]
CPE={'NH':3,'FH':6,'FF':10,'NF':13}
def cao_corpo(g,rabo,tronco_dy=0):
    for x,y in CAO_RABO[rabo]: g.put(x,y+tronco_dy,'C')
    g.stamp(CAO_TRONCO,0,6+tronco_dy)
def cao_pernas(g,A,B,lado,y0=9,cpe=CPE):
    if lado=='longe':
        perna(g,cpe['FH'],y0,B,'F','G'); perna(g,cpe['FF'],y0,A,'F','G')
    else:
        perna(g,cpe['NH'],y0,A,'C','P'); perna(g,cpe['NF'],y0,B,'C','P')
def cao(nome,passo=PARADO,rabo=0,cabeca='lado'):
    A,B,hd=passo; g=G(W_CAO,12)
    cao_pernas(g,A,B,'longe'); cao_corpo(g,rabo); cao_pernas(g,A,B,'perto')
    if cabeca=='lado': g.stamp(CAO_CABECA,8,hd)
    else: g.stamp(CAO_CABECA_FRENTE,8,0)
    return pintar(nome,g.rows())
# cheirar (refeito em 28/12): a cabeça é a mesma da pose de lado, inteira,
# só inclinada (as colunas da frente descem mais) e deslocada para baixo até o
# focinho chegar no chão. Ombros descem 1, patas da frente dobram de leve,
# quadril e rabo ficam no alto, rabo abanando.
W_CAO=22
def inclinar(cab,desce):
    # desce[c] = quantas linhas a coluna c da cabeça desce
    h=len(cab)+max(desce); w=len(cab[0])
    out=[['.']*w for _ in range(h)]
    for y,r in enumerate(cab):
        for x,ch in enumerate(r):
            if ch!='.': out[y+desce[x]][x]=ch
    # tapa buracos que a inclinação abre no meio da cabeça
    for x in range(w):
        col=[out[y][x] for y in range(h)]
        ys=[y for y in range(h) if col[y]!='.']
        if ys:
            for y in range(ys[0],ys[-1]+1):
                if out[y][x]=='.': out[y][x]='C'
    return [''.join(r) for r in out]
CAO_INCL_MEIO=inclinar(CAO_CABECA,[0,0,0,0,1,1,1,1,2])
# cabeça inteira virada uns 45° para baixo: mesma orelha, olho, mancha e
# focinho da pose de lado; a orelha cai, o nariz fica no canto de baixo.
CAO_INCL_CHAO=[
 '.CCCC...',
 'CCKKKC..',
 'ECKXKCC.',
 'EECKKKCC',
 'EECCCCCC',
 '.EECCCCC',
 '..ECCCCN',
]
def cao_cheira(nome,fase,rabo):
    g=G(W_CAO,12)
    pe=dict(CPE)
    # patas da frente dobradas de leve (joelho para trás), as de trás retas
    def pernas(lado):
        if lado=='longe':
            perna(g,pe['FH'],9,'n','F','G'); perna_dobrada(g,pe['FF'],'F','G')
        else:
            perna(g,pe['NH'],9,'n','C','P'); perna_dobrada(g,pe['NF'],'C','P')
    def perna_dobrada(g,x,cp,cpata):
        # pata da frente um pouco para trás, para o peso ir para a cabeça
        perna(g,x-1,9,'f',cp,cpata)
    pernas('longe')
    for x,y in CAO_RABO[rabo]: g.put(x,y,'C')
    if fase=='meio':
        # ombros 1 abaixo, cabeça a meio caminho
        g.stamp(['...CCCCCCC', '..CCCCCCCC', '..CCCCCCCC'],0,6)
        g.stamp(['CCCCCC']*3,10,7)
        g.stamp(CAO_INCL_MEIO,9,3)
    else:
        g.stamp(['...CCCCCCC', '..CCCCCCCC', '..CCCCCCCC'],0,6)
        g.stamp(['CCCCCC']*3,10,7)       # ombros descem 1
        g.stamp(['CCC.','CCCC','CCCC'],12,6)   # pescoço descendo
        g.stamp(CAO_INCL_CHAO,14,5)            # focinho na linha 11, o chão
        if fase=='chao1':   # nariz mexe: sobe 1 px e volta
            g.c[11][21]='C'; g.c[10][21]='N'
    pernas('perto')
    return pintar(nome,g.rows())

def fechar_olhos(f,front,of,linha,cols):
    # olho fechado = a cor logo acima dele (assim a mancha do Zuko fica)
    o=list(f); r=list(o[linha])
    for c in cols: r[of+c]=front[linha-1][c]
    o[linha]=''.join(r); return o

def quadros_cao(nome):
    q={}
    OF=4
    f=[('.'*OF+r).ljust(W_CAO,'.') for r in FRONT[nome]]
    q['frente']=f
    q['frente_pisca']=fechar_olhos(f,FRONT[nome],OF,3,(3,6))
    q['frente_rabo']=[r if not 5<=i<=9 else (r[:OF+9]+FRONT[nome][i+1][9:]).ljust(W_CAO,'.') for i,r in enumerate(f)]
    q['virando']=cao(nome,cabeca='frente')
    q['pe']=cao(nome)
    q['pe_rabo']=cao(nome,rabo=1)
    for i,p in enumerate(TROTE): q[f'anda{i}']=cao(nome,p,rabo=(0,1,2,1)[i])
    q['cheira_meio']=cao_cheira(nome,'meio',0)
    q['cheira0']=cao_cheira(nome,'chao0',1)
    q['cheira1']=cao_cheira(nome,'chao1',2)
    return q

# ---------------- gato, 16x11 ----------------
W_GATO=16
GATO_CABECA=[     # 6 de largura
 'E..E..',
 'ETST..',
 'CSTSC.',
 'CCCXCC',
 'CCCCCN',
]
GATO_TRONCO=['C.CCCCCCCCCCCCC.', '.CCCCCCCCCCCCCC.', '..CCCCCCCCCCCC..']  # linhas 5..7
GPE={'NH':2,'FH':5,'FF':9,'NF':12}
def gato(nome,passo=PARADO,rabo=0):
    A,B,hd=passo; g=G(W_GATO,11)
    cao_pernas(g,A,B,'longe',y0=8,cpe=GPE)
    g.stamp(GATO_TRONCO,0,5)
    g.put(1,4,'C') if rabo==0 else g.put(0,4,'C')
    g.put(0,3,'C') if rabo==0 else g.put(1,3,'C')
    cao_pernas(g,A,B,'perto',y0=8,cpe=GPE)
    g.stamp(GATO_CABECA,10,hd)
    return pintar(nome,g.rows())
GATO_SENTADO=[    # col 0..; cabeça col 5..10
 '..............',
 '..............',
 '..............',
 '..............',
 '..............',
 '......CCCC....',
 '.....CCCCC....',
 '....CCCCCC....',
 'C..CCCCCCC....',
 'C.CCCCCCCC....',
 'CCCCCCCPPC....',
]
def gato_sentado(nome,olhos=True,pata=None,lingua=False,cdy=0,rabo=0):
    g=G(W_GATO,11)
    corpo=[list(r) for r in GATO_SENTADO]
    if rabo: corpo[8][0]='.'; corpo[9][0]='.'; corpo[9][1]='C'; corpo[8][1]='C'
    g.stamp([''.join(r) for r in corpo],0,0)
    cab=[list(r) for r in GATO_CABECA]
    if not olhos: cab[3][3]='Z'
    if pata=='lado':   # vira a cabeça para trás e lambe o flanco
        cab=[r[::-1] for r in cab]
        cab[4][0]='C'
        g.stamp([''.join(r) for r in cab],3,3+cdy)
        g.put(3,8+cdy,'L')
        return pintar(nome,g.rows())
    g.stamp([''.join(r) for r in cab],5,cdy)
    if pata:
        g.put(7,10,'C'); g.put(8,10,'C')  # uma pata sobe
    if pata=='meio':
        g.stamp(['CL','CC'],10,7)
    elif pata=='boca':   # pata na frente da boca, almofadinha virada para ela
        g.stamp(['LC','CC'],12,4); g.put(11,6,'C'); g.put(10,7,'C')
        if lingua: g.put(11,4+cdy,'L')
    return pintar(nome,g.rows())

def quadros_gato(nome):
    q={}
    f=[('.'*2+r).ljust(W_GATO,'.') for r in FRONT[nome]]
    C=COR[nome]['C']
    q['frente']=f
    q['frente_pisca']=fechar_olhos(f,FRONT[nome],2,3,(1,5))
    q['frente_rabo']=[r if i not in (4,5) else (r[:11]+'.'+r[12]+C+r[14:] if i==4 else r[:12]+'.'+C+r[14:]) for i,r in enumerate(f)]
    q['virando']=gato_sentado(nome)
    q['senta']=gato_sentado(nome)
    q['senta_rabo']=gato_sentado(nome,rabo=1)
    q['pe']=gato(nome)
    for i,p in enumerate(TROTE): q[f'anda{i}']=gato(nome,p,rabo=i%2)
    q['pata_sobe']=gato_sentado(nome,olhos=False,pata='meio')
    q['lambe0']=gato_sentado(nome,olhos=False,pata='boca',lingua=True,cdy=1)
    q['lambe1']=gato_sentado(nome,olhos=False,pata='boca',cdy=0)
    return q

def todos():
    out={}
    for n in FRONT:
        q=quadros_cao(n) if n in('Balder','Zuko') else quadros_gato(n)
        for k,v in q.items():
            assert len(set(map(len,v)))==1,(n,k,set(map(len,v)))
            assert all(ch=='.' or ch in PAL for r in v for ch in r),(n,k,v)
        assert len({len(v) for v in q.values()})==1 and len({len(v[0]) for v in q.values()})==1,(n)
        out[n]=q
    return out

def tira(q,seq,arq,cel=7,titulo=None):
    w=len(q[seq[0]][0]); h=len(q[seq[0]])
    img=Image.new('RGB',(len(seq)*(w+2)*cel+10,(h+3)*cel+ (14 if titulo else 0)),'#3F86D9'); d=ImageDraw.Draw(img)
    top=14 if titulo else 0
    if titulo: d.text((5,2),titulo,fill='#FFFFFF')
    for i,s in enumerate(seq):
        ox=5+i*(w+2)*cel
        d.rectangle([ox-cel,top+h*cel,ox+(w+1)*cel,top+h*cel+cel//2],fill='#7FBF6A')
        for y,r in enumerate(q[s]):
            for x,c in enumerate(r):
                if c!='.': d.rectangle([ox+x*cel,top+y*cel,ox+x*cel+cel-1,top+y*cel+cel-1],fill=PAL[c])
        d.text((ox,top+h*cel+cel),s,fill='#14112F')
    img.save(arq)
def juntar(arqs,saida):
    ims=[Image.open(a) for a in arqs]
    W=max(i.width for i in ims); H=sum(i.height for i in ims); o=Image.new('RGB',(W,H),'#3F86D9'); y=0
    for i in ims: o.paste(i,(0,y)); y+=i.height
    o.save(saida)

def dart(T,arq):
    L=['// Gerado por tools/bichos/quadros.py. Não edite à mão: mude o script e gere de novo.',
       '//',
       '// Quadros dos bichos do Jedhai, todos olhando para a direita (o jardim',
       '// espelha quando eles vão para a esquerda). Os de frente são os desenhos',
       '// de antes; os de lado servem para andar, cheirar e lamber.',
       '',
       'const Map<String, Map<String, List<String>>> kQuadrosBichos = {']
    for n,q in T.items():
        L.append(f"  '{n}': {{")
        for k,v in q.items():
            L.append(f"    '{k}': [")
            for r in v: L.append(f"      '{r}',")
            L.append('    ],')
        L.append('  },')
    L.append('};'); L.append('')
    open(arq,'w').write('\n'.join(L))

if __name__=='__main__':
    T=todos(); json.dump(T,open('quadros.json','w'))
    arqs=[]
    for n,q in T.items():
        a=f'tira_{n}.png'; tira(q,list(q),a,cel=int(sys.argv[1]) if len(sys.argv)>1 else 6); arqs.append(a)
    juntar(arqs,'tiras.png')
    if len(sys.argv)>2: dart(T,sys.argv[2])
    print('ok')
