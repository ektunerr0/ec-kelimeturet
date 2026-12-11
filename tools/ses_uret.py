"""Oyunun ses efektlerini üretir (assets/sounds/*.wav).
Dışarıdan ses dosyası gerekmez; hepsi burada sentezlenir.
Kullanım: python3 tools/ses_uret.py
"""
import math, os, random, struct, wave

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'sounds')


def note(f):
    return 440 * 2 ** ((f - 69) / 12)


def tone(freq, dur, vol=0.5, attack=0.004, decay=6.0, harm=(1, 0.35, 0.12), bend=0.0):
    n = int(SR * dur)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / SR
        f = freq * (1 + bend * t / dur)
        ph += 2 * math.pi * f / SR
        env = min(1, t / attack) * math.exp(-decay * t)
        s = sum(a * math.sin(ph * (k + 1)) for k, a in enumerate(harm))
        out.append(s * env * vol)
    return out


def mix(*parts):
    """parts: (offset_saniye, örnekler)"""
    n = max(int(o * SR) + len(p) for o, p in parts)
    buf = [0.0] * n
    for o, p in parts:
        st = int(o * SR)
        for i, v in enumerate(p):
            buf[st + i] += v
    return buf


def save(name, buf):
    peak = max(1e-9, max(abs(v) for v in buf))
    g = min(1.0, 0.85 / peak)
    fade = int(0.01 * SR)
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        frames = bytearray()
        for i, v in enumerate(buf):
            if i > len(buf) - fade:
                v *= (len(buf) - i) / fade
            frames += struct.pack('<h', int(max(-1, min(1, v * g)) * 32767))
        w.writeframes(bytes(frames))


os.makedirs(OUT, exist_ok=True)

# Harf seçme: her harfte bir üst nota (pentatonik), marimba gibi yumuşak.
scale = [72, 74, 76, 79, 81, 84, 86, 88]
for k, m in enumerate(scale, 1):
    save(f'harf_{k}', tone(note(m), 0.22, vol=0.45, decay=16, harm=(1, 0.25, 0.08)))

# Doğru kelime: yükselen üçlü çan.
save('dogru', mix(*[(i * 0.07, tone(note(m), 0.5, vol=0.4, decay=7)) for i, m in enumerate([76, 79, 84])]))

# Bonus kelime / çip: parlak iki nota.
save('bonus', mix((0, tone(note(83), 0.25, vol=0.35, decay=12, harm=(1, 0.5, 0.2))),
                  (0.07, tone(note(88), 0.4, vol=0.35, decay=9, harm=(1, 0.5, 0.2)))))

# Yanlış: yumuşak, alçak "tok" ses.
save('yanlis', mix((0, tone(196, 0.18, vol=0.5, decay=18, harm=(1, 0.6, 0.3), bend=-0.15)),
                   (0.09, tone(165, 0.22, vol=0.5, decay=16, harm=(1, 0.6, 0.3), bend=-0.15))))

# Bölüm sonu: kısa fanfar.
fan = [(0, 72), (0.1, 76), (0.2, 79), (0.32, 84)]
parts = [(o, tone(note(m), 0.9 if m == 84 else 0.4, vol=0.4, decay=4 if m == 84 else 8)) for o, m in fan]
parts.append((0.32, tone(note(88), 0.9, vol=0.2, decay=4)))
save('kazandin', mix(*parts))

# Buton: kısa yumuşak tık.
save('tik', tone(note(91), 0.05, vol=0.35, decay=60, harm=(1, 0.2)))

# Çip sayacı / para: metalik ping.
save('cip', tone(note(96), 0.18, vol=0.3, decay=20, harm=(1, 0.0, 0.4, 0.0, 0.2)))

# Çark tıkırtısı.
random.seed(1)
save('cark', [random.uniform(-1, 1) * math.exp(-i / 90) * 0.5 for i in range(int(0.03 * SR))])

# Karıştırma: kısa "fışş".
save('karistir', [random.uniform(-1, 1) * math.sin(math.pi * i / int(0.18 * SR)) * 0.25
                  for i in range(int(0.18 * SR))])
print('ok')
