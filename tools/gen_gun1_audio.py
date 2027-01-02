#!/usr/bin/env python3
"""Gun 1 ses kutuphanesi: tum sesler burada prosedurel uretilir.

Lisans: CC0 1.0 (kamu mali). Harici ses dosyasi kullanilmaz.
Cikti: assets/audio/gun1/*.wav (mono, 44100 Hz, 16-bit PCM).
"""
import math
import os
import random
import struct
import wave

RATE = 44100
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "audio", "gun1")
TWO_PI = 2.0 * math.pi


def buf(seconds):
    return [0.0] * int(RATE * seconds)


def add(samples, t, value):
    i = int(t * RATE)
    if 0 <= i < len(samples):
        samples[i] += value


def norm(samples, peak=0.85):
    m = max(1e-9, max(abs(s) for s in samples))
    return [s * (peak / m) for s in samples]


def write_wav(name, samples, peak=0.85):
    samples = norm(samples, peak)
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        frames = bytearray()
        for s in samples:
            v = int(max(-1.0, min(1.0, s)) * 32767)
            frames += struct.pack("<h", v)
        w.writeframes(bytes(frames))
    return path


def make_all():
    os.makedirs(OUT, exist_ok=True)
    rnd = random.Random(1071)

    # hint: iki yumusak tonlu kisa zil (60 sn ipucu)
    s = buf(1.15)
    for start, freq in ((0.0, 659.25), (0.42, 880.0)):
        for i in range(int(RATE * 0.65)):
            t = i / RATE
            env = min(1.0, t / 0.012) * math.exp(-t / 0.22)
            v = 0.6 * math.sin(TWO_PI * freq * t) + 0.18 * math.sin(TWO_PI * freq * 2 * t)
            add(s, start + t, env * v)
    write_wav("hint", s, 0.65)

    # knock_three: ust kat / kapi: uc vurus
    s = buf(1.7)
    for start in (0.05, 0.47, 0.89):
        lp = 0.0
        for i in range(int(RATE * 0.35)):
            t = i / RATE
            env = min(1.0, t / 0.004) * math.exp(-t / 0.055)
            lp += 0.15 * (rnd.uniform(-1, 1) - lp)
            v = 0.8 * math.sin(TWO_PI * (92 - 30 * t) * t) + 0.45 * lp
            add(s, start + t, env * v)
    write_wav("knock_three", s, 0.9)

    # drip: damlama
    s = buf(0.5)
    phase = 0.0
    for i in range(int(RATE * 0.45)):
        t = i / RATE
        f = 1500.0 * math.exp(-t * 7.0) + 550.0
        phase += TWO_PI * f / RATE
        env = min(1.0, t / 0.003) * math.exp(-t / 0.07)
        add(s, t, env * (0.8 * math.sin(phase) + 0.2 * math.sin(phase * 2.01)))
    write_wav("drip", s, 0.7)

    # page: sayfa hisirtisi
    s = buf(0.6)
    lp = 0.0
    for i in range(int(RATE * 0.55)):
        t = i / RATE
        env = math.sin(math.pi * min(1.0, t / 0.55)) ** 2
        burst = 0.55 + 0.45 * math.sin(TWO_PI * 13.0 * t + 0.7) ** 2
        lp += 0.45 * (rnd.uniform(-1, 1) - lp)
        add(s, t, env * burst * (rnd.uniform(-1, 1) * 0.35 + lp * 0.55))
    write_wav("page", s, 0.55)

    # footstep_snow: karda ayak sesi
    s = buf(0.34)
    lp = 0.0
    for i in range(int(RATE * 0.3)):
        t = i / RATE
        env = min(1.0, t / 0.006) * math.exp(-t / 0.075)
        lp += 0.28 * (rnd.uniform(-1, 1) - lp)
        crunch = (1.0 if rnd.random() > 0.72 else 0.25) * rnd.uniform(-1, 1)
        add(s, t, env * (lp * 1.1 + crunch * 0.35))
    write_wav("footstep_snow", s, 0.62)

    # engine_hum: dongu (3.0 sn) motor ugultusu
    s = buf(3.0)
    for i in range(len(s)):
        t = i / RATE
        mod = 1.0 + 0.07 * math.sin(TWO_PI * 2.0 * t)
        v = 0.34 * math.sin(TWO_PI * 60 * t) + 0.22 * math.sin(TWO_PI * 120 * t + 0.4)
        v += 0.11 * math.sin(TWO_PI * 180 * t + 1.1) + 0.07 * math.sin(TWO_PI * 30 * t)
        s[i] = v * mod
    write_wav("engine_hum", s, 0.72)

    # wiper: silecek supersonu + lastik sesi
    s = buf(0.62)
    lp = 0.0
    for i in range(int(RATE * 0.58)):
        t = i / RATE
        env = math.sin(math.pi * min(1.0, t / 0.58)) ** 2
        lp += 0.08 * (rnd.uniform(-1, 1) - lp)
        sweep = 0.25 * math.sin(TWO_PI * (70 + 35 * math.sin(math.pi * t / 0.58)) * t)
        add(s, t, env * (lp * 1.8 + sweep))
    write_wav("wiper", s, 0.5)

    # radio_static: dongu (2.0 sn) kisik radyo cizirtisi (tam periyodik)
    s = buf(2.0)
    freqs = [rnd.randrange(350, 2500) for _ in range(28)]
    phases = [rnd.uniform(0, TWO_PI) for _ in freqs]
    amps = [rnd.uniform(0.15, 0.55) / (1.0 + k * 0.04) for k in range(len(freqs))]
    for i in range(len(s)):
        t = i / RATE
        v = 0.0
        for k, f in enumerate(freqs):
            v += amps[k] * math.sin(TWO_PI * f * t + phases[k])
        v += 0.25 * math.sin(TWO_PI * 50 * t) + 0.1 * math.sin(TWO_PI * 400 * t + 0.5)
        s[i] = v
    write_wav("radio_static", s, 0.4)

    # van_door: kapi acilma (klik + kayma + tok)
    s = buf(0.85)
    for i in range(int(RATE * 0.06)):
        t = i / RATE
        add(s, t, math.exp(-t / 0.012) * rnd.uniform(-1, 1) * 0.7)
    lp = 0.0
    for i in range(int(RATE * 0.45)):
        t = i / RATE
        env = min(1.0, t / 0.04) * math.exp(-t / 0.22)
        lp += 0.12 * (rnd.uniform(-1, 1) - lp)
        add(s, 0.08 + t, env * lp * 1.7)
    for i in range(int(RATE * 0.25)):
        t = i / RATE
        add(s, 0.55 + t, math.exp(-t / 0.05) * 0.8 * math.sin(TWO_PI * (70 - 20 * t) * t))
    write_wav("van_door", s, 0.75)

    # school_bell: elektrikli okul zili
    s = buf(1.9)
    for k in range(18):
        start = 0.02 + k * 0.085
        f1, f2 = 880.0, 1320.0
        for i in range(int(RATE * 0.16)):
            t = i / RATE
            env = min(1.0, t / 0.002) * math.exp(-t / 0.035) * (1.0 - k / 24.0)
            v = 0.55 * math.sin(TWO_PI * f1 * t) + 0.35 * math.sin(TWO_PI * f2 * t)
            v += 0.2 * math.sin(TWO_PI * 2217.0 * t)
            add(s, start + t, env * v)
    write_wav("school_bell", s, 0.78)

    # lamp_buzz: dongu (1.0 sn) koridor lambasi viziltisi
    s = buf(1.0)
    for i in range(len(s)):
        t = i / RATE
        v = 0.3 * math.sin(TWO_PI * 100 * t) + 0.18 * math.sin(TWO_PI * 200 * t)
        v += 0.08 * math.sin(TWO_PI * 300 * t) + 0.05 * math.sin(TWO_PI * 50 * t)
        s[i] = v * (1.0 + 0.2 * math.sin(TWO_PI * 4 * t))
    write_wav("lamp_buzz", s, 0.28)

    # phone_buzz: telefon titresimi
    s = buf(0.55)
    for i in range(len(s)):
        t = i / RATE
        gate = 1.0 if (int(t * 22) % 2 == 0) else 0.15
        env = min(1.0, t / 0.01) * min(1.0, (0.55 - t) / 0.03)
        s[i] = env * gate * (0.55 * math.sin(TWO_PI * 170 * t) + 0.3 * math.sin(TWO_PI * 340 * t))
    write_wav("phone_buzz", s, 0.45)

    # door_creak: kapi gicirtisi
    s = buf(1.05)
    phase = 0.0
    lp = 0.0
    for i in range(int(RATE * 1.0)):
        t = i / RATE
        f = 170.0 + 140.0 * t + 18.0 * math.sin(TWO_PI * 6.0 * t)
        phase += TWO_PI * f / RATE
        lp += 0.2 * (rnd.uniform(-1, 1) - lp)
        env = min(1.0, t / 0.08) * min(1.0, (1.0 - t) / 0.16)
        s[i] = env * (0.55 * math.sin(phase) + 0.25 * math.sin(phase * 2.0) + 0.22 * lp)
    write_wav("door_creak", s, 0.55)

    # heartbeat: iki kalp atisi
    s = buf(0.9)
    for start, amp in ((0.02, 0.95), (0.30, 0.65)):
        for i in range(int(RATE * 0.25)):
            t = i / RATE
            env = min(1.0, t / 0.005) * math.exp(-t / 0.045)
            add(s, start + t, amp * env * (math.sin(TWO_PI * (58 - 14 * t) * t) + 0.35 * math.sin(TWO_PI * (116 - 28 * t) * t)))
    write_wav("heartbeat", s, 0.72)

    # clock_tick: saat tik sesi
    s = buf(0.12)
    for i in range(int(RATE * 0.08)):
        t = i / RATE
        env = math.exp(-t / 0.008)
        add(s, t, env * (0.5 * math.sin(TWO_PI * 1900 * t) + 0.4 * math.sin(TWO_PI * 520 * t) + 0.15 * rnd.uniform(-1, 1)))
    write_wav("clock_tick", s, 0.5)

    # cutlery: catal bicak sesleri (kesik kesik)
    s = buf(1.2)
    for k in range(12):
        start = 0.02 + rnd.random() * 0.85
        f = rnd.uniform(700.0, 2600.0)
        for i in range(int(RATE * 0.15)):
            t = i / RATE
            env = min(1.0, t / 0.001) * math.exp(-t / 0.022)
            add(s, start + t, env * (0.5 * math.sin(TWO_PI * f * t) + 0.2 * math.sin(TWO_PI * f * 2.4 * t)))
    write_wav("cutlery", s, 0.48)

    # jumpscare: en fazla 1 kez kullanilir (keskin, kisa)
    s = buf(0.85)
    lp = 0.0
    freqs = (173.0, 181.0, 367.0, 751.0, 1490.0)
    for i in range(int(RATE * 0.75)):
        t = i / RATE
        env = min(1.0, t / 0.002) * math.exp(-t / 0.16)
        noise = rnd.uniform(-1, 1)
        lp += 0.5 * (noise - lp)
        v = 0.55 * lp
        for k, f in enumerate(freqs):
            v += 0.28 / (1 + k * 0.35) * math.sin(TWO_PI * f * t + k * 0.3)
        add(s, t, env * v)
    write_wav("jumpscare", s, 0.95)

    # eski_surume: eski dosyalari da koru? hayir. Sadece listeyi yaz.
    names = sorted(f[:-4] for f in os.listdir(OUT) if f.endswith(".wav"))
    with open(os.path.join(OUT, "CREDITS.md"), "w", encoding="utf-8") as f:
        f.write("# Gun 1 sesleri\n\n")
        f.write("Tum sesler `tools/gen_gun1_audio.py` ile prosedurel uretildi.\n")
        f.write("Lisans: **CC0 1.0 Universal** (kamu mali). Atif gerekmez.\n\n")
        f.write("Dosyalar:\n\n")
        for n in names:
            f.write("- `%s.wav`\n" % n)
    print("WROTE", len(names), "sounds to", OUT)


if __name__ == "__main__":
    make_all()
