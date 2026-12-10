"""Bonus kelime listesini temizler: Türkçe olmayan / uydurma kelimeleri atar.
Kullanım: python3 tools/bonus_temizle.py tr_full.txt tdk.txt lib/levels.dart
tr_full.txt: github.com/hermitdave/FrequencyWords (2018/tr/tr_full.txt)
tdk.txt:     github.com/CanNuhlar/Turkce-Kelime-Listesi (turkce_kelime_listesi.txt)
Kural: kelime TDK listesinde VE altyazılarda en az 1 kez geçiyorsa,
ya da altyazılarda 500+ kez geçiyorsa (BUNA, İKEN gibi çekimli yaygın sözcükler) kalır.
Bulunacak (hedef) kelimelere dokunmaz."""
import re,sys
up=lambda s:s.replace('i','İ').replace('ı','I').upper()
freq={}
for l in open(sys.argv[1],encoding='utf-8'):
    p=l.split()
    if len(p)==2: W=up(p[0]); freq[W]=freq.get(W,0)+int(p[1])
tdk={up(l.strip()) for l in open(sys.argv[2],encoding='utf-8') if ' ' not in l.strip()}
ok=lambda w:(w in tdk and freq.get(w,0)>=1) or freq.get(w,0)>=500
src=open(sys.argv[3],encoding='utf-8').read().split('\n');out=[];drop=0
for line in src:
    m=re.match(r"^  '(.*)',$",line)
    if not m: out.append(line); continue
    l,t,b=m.group(1).split('|')
    nb=[w for w in b.split(',') if w and ok(w)]; drop+=len([w for w in b.split(',') if w])-len(nb)
    out.append("  '"+l+'|'+t+'|'+','.join(nb)+"',")
open(sys.argv[3],'w',encoding='utf-8').write('\n'.join(out))
print('atilan bonus:',drop)
