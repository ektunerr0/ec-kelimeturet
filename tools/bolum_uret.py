"""300 bölümü üretir -> lib/levels.dart
Kullanım: python3 tools/bolum_uret.py words.txt tr_50k.txt tools/kara_liste.txt lib/levels.dart
words.txt: github.com/mertemin/turkish-word-list  ·  tr_50k.txt: github.com/hermitdave/FrequencyWords (2018/tr)
kara_liste.txt: oyunda hiç çıkmayacak kelimeler (argo, isim, çekimli fiil...)
Günlük bulmacalar için 5. argüman: lib/daily_levels.dart (365 bulmaca, ana bölümlerle aynı kök yok)
Ardından: python3 tools/bonus_temizle.py tr_full.txt tdk.txt lib/levels.dart (ve daily_levels.dart)

Zorluk dalga gibi ilerler: 80. bölümden sonra her 10 bölümün 5.'si kolay bir
"nefes" bölümü, 10.'su daha çok kelimeli zor bölüm. Bir kelime en çok
TEKRAR_SINIRI bölümde hedef olarak sorulur (3 harfliler biraz daha serbest)."""
import re,sys,random
from collections import Counter
A=re.compile('^[A-ZÇĞİÖŞÜ]+$')
up=lambda s:s.replace('i','İ').replace('ı','I').upper()
BAD=set(open(sys.argv[3],encoding='utf-8').read().split())
BADPRE=('SİK','OROSP','YARR','GÖT','AMCI','PEZEV','KAHP','İBNE','PİÇ','SÜRTÜ','KALTA','FAHİŞ','TAŞAK','SEKS','PORNO')
def bad(W): return W in BAD or W.startswith(BADPRE)
low=set()
for l in open(sys.argv[1],encoding='utf-8'):
    w=l.strip()
    if ' ' in w or '-' in w or not w: continue
    if not w[0].isupper(): low.add(up(w))
wik={W for W in low if 3<=len(W)<=8 and A.match(W) and not bad(W)}
rank={}
for i,l in enumerate(open(sys.argv[2],encoding='utf-8')):
    W=up(l.split()[0])
    if W in wik and W not in rank: rank[W]=i
def fits(w,c):
    cw=Counter(w); return all(c[k]>=v for k,v in cw.items())

TEKRAR_SINIRI=3
# kısa kelimelerde daha yaygın olanları iste (NAN, MEN gibi tuhaflar çıkmasın)
SHORT={3:5000,4:10000}
def ok(w): return rank[w]<SHORT.get(len(w),10**9)
def cap(w): return TEKRAR_SINIRI+2 if len(w)==3 else TEKRAR_SINIRI

def plan(n):
    """Bölüm n için (harf sayısı, en az kelime, en çok kelime, sıklık sınırı, tür)."""
    p=n%10
    if n<=10:  return (4,3,4,5000,'')
    if n<=35:  return (5,4,6,9000,'')
    if n<=80:  return (6,5,8,13000,'')
    if n<=150:
        if p==5: return (6,5,6,12000,'nefes')
        if p==0: return (8,9,11,22000,'zor')
        return (7,6,9+(n-80)//35,18000,'')
    grow=(n-150)//50          # 151-200:0, 201-250:1, 251-300:2
    if p==5: return (6,5,7,14000,'nefes')
    if p==0: return (8,12,14+grow,30000,'zor')
    if p in (1,3,6,8): return (7,7,9+grow,22000,'')
    return (8,8,10+grow,26000,'')

rnd=random.Random(2027)
used_base=set();used_keys=set();tcount=Counter();levels=[]
common_cache={}
def common(N):
    if N not in common_cache: common_cache[N]={w for w,r in rank.items() if r<N}
    return common_cache[N]
pools={}
def pool(n,N):
    k=(n,N)
    if k not in pools:
        pools[k]=sorted([w for w in common(N) if len(w)==n],key=lambda w:rank[w])
    return pools[k]

def make(n,mn,mx,N,kind,counter):
    com=common(N)
    best=None
    # sıradaki en yaygın birkaç kök arasından rastgele dene
    order=[b for b in pool(n,N) if b not in used_base and ''.join(sorted(b)) not in used_keys]
    window=order[:40]; rnd.shuffle(window)
    for base in window+order[40:]:
        c=Counter(base)
        tg=[w for w in com if len(w)<=n and fits(w,c) and counter[w]<cap(w) and ok(w)]
        full=[w for w in tg if len(w)==n]
        if not full or len(tg)<mn: continue
        best=(base,c,tg,full); break
    assert best,(n,kind)
    base,c,tg,full=best
    used_base.add(base);used_keys.add(''.join(sorted(base)))
    # hedefler: az kullanılmış ve yaygın olanlar önce; en fazla 3 tane 3 harfli
    full=sorted(full,key=lambda w:(counter[w],rank[w]))[:1 if kind=='nefes' else 2]
    rest=sorted([w for w in tg if len(w)<n],key=lambda w:(counter[w],rank[w]))
    k=min(mx,len(full)+len(rest))
    chosen=list(full)
    three=0
    for w in rest:
        if len(chosen)>=k: break
        if len(w)==3:
            if three>=3: continue
            three+=1
        chosen.append(w)
    for w in rest:
        if w not in chosen and len(chosen)<mn: chosen.append(w)
    for w in chosen: counter[w]+=1
    bonus=sorted(w for w in wik if len(w)<=n and fits(w,c) and w not in chosen)
    letters=list(base); rnd.shuffle(letters)
    if ''.join(letters)==base: letters.reverse()
    return {'l':''.join(letters),'t':sorted(chosen,key=lambda w:(len(w),w)),'b':bonus}

for lv in range(1,301):
    levels.append(make(*plan(lv),tcount))

assert len(levels)==300
out=['// tools/bolum_uret.py ile üretildi. Kaynak: Vikisözlük kelime listesi + OpenSubtitles sıklık listesi (CC BY-SA).',
     '// Her bölüm: harfler | bulunacak kelimeler | bonus kelimeler','const List<String> bolumVerisi = [']
for L in levels:
    out.append("  '"+L['l']+'|'+','.join(L['t'])+'|'+','.join(L['b'])+"',")
out.append('];\n')
open(sys.argv[4],'w',encoding='utf-8').write('\n'.join(out))
if len(sys.argv)>5:
    dc=Counter();daily=[]
    for d in range(365):
        n=7 if d%4 else 8
        for N in (25000,35000,50000):
            try: daily.append(make(n,6,9,N,'',dc)); break
            except AssertionError: pass
        else: raise SystemExit('gunluk icin kok kalmadi: %d'%d)
    out=['// tools/bolum_uret.py ile üretildi: günlük bulmacalar (365).','// harfler | bulunacak kelimeler | bonus kelimeler','const List<String> gunlukVeri = [']
    for L in daily: out.append("  '"+L['l']+'|'+','.join(L['t'])+'|'+','.join(L['b'])+"',")
    out.append('];\n')
    open(sys.argv[5],'w',encoding='utf-8').write('\n'.join(out))
print('ok',Counter(len(L['l']) for L in levels),'farkli hedef',len(tcount),'en cok',tcount.most_common(5))
