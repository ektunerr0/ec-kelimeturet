"""300 bölümü üretir -> lib/levels.dart
Kullanım: python3 tools/bolum_uret.py words.txt tr_50k.txt tools/kara_liste.txt lib/levels.dart
words.txt: github.com/mertemin/turkish-word-list  ·  tr_50k.txt: github.com/hermitdave/FrequencyWords (2018/tr)
kara_liste.txt: oyunda hiç çıkmayacak kelimeler (argo, isim, çekimli fiil...)"""
import re,sys,random,json
from collections import Counter
A=re.compile('^[A-ZÇĞİÖŞÜ]+$')
up=lambda s:s.replace('i','İ').replace('ı','I').upper()
BAD=set(open(sys.argv[3],encoding='utf-8').read().split())
BADPRE=('SİK','OROSP','YARR','GÖT','AMCI','PEZEV','KAHP','İBNE','PİÇ','SÜRTÜ','KALTA','FAHİŞ','TAŞAK','SEKS','PORNO')
def bad(W): return W in BAD or W.startswith(BADPRE)
low=set();cap=set()
for l in open(sys.argv[1],encoding='utf-8'):
    w=l.strip()
    if ' ' in w or '-' in w or not w: continue
    (cap if w[0].isupper() else low).add(up(w))
wik={W for W in low if 3<=len(W)<=8 and A.match(W) and not bad(W)}
rank={}
for i,l in enumerate(open(sys.argv[2],encoding='utf-8')):
    W=up(l.split()[0])
    if W in wik and W not in rank: rank[W]=i
def common(N): return {w for w,r in rank.items() if r<N}
def fits(w,c):
    cw=Counter(w); return all(c[k]>=v for k,v in cw.items())
# bant: (ilk bölüm, son bölüm, harf, en az kelime, en çok kelime, sıklık sınırı)
BANDS=[(1,10,4,3,5,6000),(11,40,5,4,7,10000),(41,100,6,5,9,15000),(101,180,7,6,11,20000),(181,300,8,7,13,25000)]
rnd=random.Random(2026)
used=set();levels=[]
bywl={}
for w in wik: bywl.setdefault(len(w),[]).append(w)
for (a,b,n,mn,mx,N) in BANDS:
    com=common(N); com3=common(N)
    cands=[]
    for base in sorted([w for w in com if len(w)==n], key=lambda w:rank[w]):
        c=Counter(base)
        tg=[w for w in com3 if len(w)<=n and fits(w,c)]
        if len(tg)<mn: continue
        cands.append((base,tg,c))
    # harf kümesi aynı olanları tekrarlama
    seen=set();pool=[]
    for base,tg,c in cands:
        key=''.join(sorted(base))
        if key in seen or base in used: continue
        seen.add(key);pool.append((base,tg,c))
    need=b-a+1
    assert len(pool)>=need,(n,len(pool))
    pick=pool[:int(need*1.6)]; rnd.shuffle(pick); pick=pick[:need]
    # bant içinde kolaydan zora: kelime sayısı azdan çoğa
    pick.sort(key=lambda p:(len(p[1]),rank[p[0]]))
    for i,(base,tg,c) in enumerate(pick):
        used.add(base)
        tg=sorted(tg,key=lambda w:(-len(w),rank[w]))
        full=[w for w in tg if len(w)==n]
        rest=[w for w in tg if len(w)<n]
        k=min(mx,len(tg)); k=max(k,mn)
        chosen=full[:2]+rest[:max(0,k-len(full[:2]))]
        bonus=sorted(w for w in wik if len(w)<=n and fits(w,c) and w not in chosen)
        letters=list(base); rnd.shuffle(letters)
        if ''.join(letters)==base: letters.reverse()
        levels.append({'l':''.join(letters),'t':sorted(chosen,key=lambda w:(len(w),w)),'b':bonus})
assert len(levels)==300
out=['// tools/bolum_uret.py ile üretildi. Kaynak: Vikisözlük kelime listesi + OpenSubtitles sıklık listesi (CC BY-SA).',
     '// Her bölüm: harfler | bulunacak kelimeler | bonus kelimeler','const List<String> bolumVerisi = [']
for L in levels:
    out.append("  '"+L['l']+'|'+','.join(L['t'])+'|'+','.join(L['b'])+"',")
out.append('];\n')
open(sys.argv[4],'w',encoding='utf-8').write('\n'.join(out))

print('ok',Counter(len(L['l']) for L in levels))
