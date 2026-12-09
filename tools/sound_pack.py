# The sound pack (14.0, roadmap 39): original interface sounds, made here from sine waves and noise (nothing
# recorded or borrowed). One set per theme family: a click, a window opening, a window closing, and (14.0, bubble
# ideas 129 and 130) a soft low call for a yell or a boss's line in a chat bubble.
#   python3 tools/sound_pack.py      writes FantasyGlassUI/Media/sounds/<family>_<kind>.ogg (needs ffmpeg)
#   python3 tools/sound_pack.py party warn name   only the chat cues (14.0, bubble idea 28)
#   python3 tools/sound_pack.py chime   only the gem chimes for rare loot (14.0, Starcut idea 264); the others stay as they are
import os, subprocess, tempfile, wave
import numpy as np
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'FantasyGlassUI', 'Media', 'sounds')
RATE = 44100
rng = np.random.default_rng(14)

def t(sec): return np.arange(int(RATE * sec)) / RATE
def env(n, attack=0.004, decay=8.0):
    x = np.arange(n) / RATE
    a = np.clip(x / attack, 0, 1)
    return a * np.exp(-x * decay)
def tone(freq, sec, decay=8.0, partials=((1, 1.0),), attack=0.004):
    x = t(sec)
    s = sum(amp * np.sin(2 * np.pi * freq * k * x) for k, amp in partials)
    return s * env(len(x), attack, decay)
def noise(sec, cutoff, decay=30.0):
    n = rng.standard_normal(int(RATE * sec))
    f = np.fft.rfftfreq(len(n), 1 / RATE)
    spec = np.fft.rfft(n) * (1 / (1 + (f / cutoff) ** 4))
    return np.fft.irfft(spec, len(n)) * env(len(n), 0.001, decay)
def seq(*parts, gap=0.06):
    total = int(RATE * (gap * (len(parts) - 1))) + max(len(p) for p in parts)
    out = np.zeros(total)
    for i, p in enumerate(parts):
        at = int(RATE * gap * i)
        out[at:at + len(p)] += p
    return out

GLASS = ((1, 1.0), (2.76, 0.35), (5.4, 0.12))           # a struck glass: bright, slightly inharmonic
BELL = ((1, 1.0), (2.0, 0.5), (3.01, 0.25), (4.2, 0.1))
SOUNDS = {
    'glass_click':  lambda: tone(2400, 0.12, 40, GLASS, 0.001),
    'glass_open':   lambda: seq(tone(1800, 0.35, 12, GLASS), tone(2700, 0.4, 10, GLASS), gap=0.07),
    'glass_close':  lambda: seq(tone(2700, 0.3, 14, GLASS), tone(1800, 0.35, 12, GLASS), gap=0.07),
    'fantasy_click': lambda: noise(0.09, 700, 45) * 0.8 + tone(210, 0.09, 40) * 0.6,
    'fantasy_open':  lambda: seq(noise(0.08, 600, 40) * 0.6 + tone(180, 0.08, 40) * 0.4, tone(440, 0.45, 7, BELL) * 0.5, tone(660, 0.5, 6, BELL) * 0.45, gap=0.08),
    'fantasy_close': lambda: seq(tone(660, 0.4, 8, BELL) * 0.45, tone(440, 0.45, 7, BELL) * 0.5, noise(0.08, 600, 40) * 0.6, gap=0.08),
    'celestial_click': lambda: tone(1320, 0.25, 14, BELL, 0.002) * (1 + 0.15 * np.sin(2 * np.pi * 7 * t(0.25))),
    'celestial_open':  lambda: seq(*(tone(f, 0.9, 4, BELL, 0.01) for f in (880, 1108.7, 1318.5)), gap=0.09),
    'celestial_close': lambda: seq(*(tone(f, 0.9, 4.5, BELL, 0.01) for f in (1318.5, 1108.7, 880)), gap=0.09),
    # a yell: soft and low, so it sits under the game (a glass struck low, a small war drum, a low bell with a fifth)
    'glass_yell':     lambda: seq(tone(660, 0.5, 7, GLASS, 0.004), tone(495, 0.6, 6, GLASS, 0.004) * 0.8, gap=0.09),
    'fantasy_yell':   lambda: seq(noise(0.3, 260, 22) * 0.7 + tone(92, 0.3, 14, attack=0.003), (noise(0.4, 220, 24) * 0.5 + tone(78, 0.4, 11, attack=0.003)) * 0.85, gap=0.14),
    'celestial_yell': lambda: tone(330, 1.1, 3.2, BELL, 0.02) + tone(495, 1.1, 3.6, BELL, 0.03) * 0.5,
    # (14.0, Starcut idea 264) rare loot: a gem's chime, rising, in each family's own voice
    'glass_chime':     lambda: seq(tone(2093, 0.6, 7, GLASS, 0.001), tone(2637, 0.6, 7, GLASS, 0.001), tone(3136, 0.8, 6, GLASS, 0.001), gap=0.08),
    'fantasy_chime':   lambda: seq(tone(587.3, 0.8, 5, BELL) * 0.6, tone(880, 0.9, 4.5, BELL) * 0.55, gap=0.11),
    'celestial_chime': lambda: seq(*(tone(f, 1.1, 3.5, BELL, 0.008) for f in (1318.5, 1760, 2217.5, 2637)), gap=0.07),
    # (14.0, bubble idea 28) chat cues, short and soft: a party line (one light note), a raid warning (two notes, a
    # little firmer, falling) and your name (two notes rising), in each family's own voice
    'glass_party':     lambda: tone(1760, 0.35, 11, GLASS, 0.002),
    'glass_warn':      lambda: seq(tone(1568, 0.3, 10, GLASS, 0.001), tone(1175, 0.4, 9, GLASS, 0.001), gap=0.1),
    'glass_name':      lambda: seq(tone(1319, 0.35, 10, GLASS, 0.001), tone(1976, 0.45, 9, GLASS, 0.001), gap=0.09),
    'fantasy_party':   lambda: tone(523.3, 0.5, 8, BELL) * 0.7,
    'fantasy_warn':    lambda: seq(noise(0.4, 500, 45) * 0.5 + tone(392, 0.4, 8, BELL) * 0.6, tone(293.7, 0.5, 7, BELL) * 0.6, gap=0.12),
    'fantasy_name':    lambda: seq(tone(440, 0.45, 7, BELL) * 0.6, tone(659.3, 0.55, 6, BELL) * 0.55, gap=0.1),
    'celestial_party': lambda: tone(1046.5, 0.8, 5, BELL, 0.008) * 0.8,
    'celestial_warn':  lambda: seq(tone(987.8, 0.7, 5, BELL, 0.006), tone(740, 0.9, 4.5, BELL, 0.006), gap=0.11),
    'celestial_name':  lambda: seq(*(tone(f, 0.8, 4.5, BELL, 0.008) for f in (880, 1108.7, 1318.5)), gap=0.06),
    # (15.0, idea 142) combat cues, one set for every family, each its own shape so they are told apart by ear:
    # low health (a slow low double beat), aggro (three notes rising fast) and a cast to interrupt (two short high ticks)
    #   python3 tools/sound_pack.py lowhealth aggro kick
    'cue_lowhealth': lambda: seq(tone(196, 0.32, 9, BELL, 0.003), tone(196, 0.32, 9, BELL, 0.003) * 0.8, tone(147, 0.5, 6, BELL, 0.003) * 0.7, gap=0.26),
    'cue_aggro':     lambda: seq(tone(880, 0.2, 16, GLASS, 0.001), tone(1175, 0.2, 16, GLASS, 0.001), tone(1568, 0.35, 10, GLASS, 0.001), gap=0.07),
    'cue_kick':      lambda: seq(tone(2637, 0.07, 45, attack=0.001) + noise(0.07, 4000, 90) * 0.3, tone(3136, 0.09, 40, attack=0.001) + noise(0.09, 4000, 90) * 0.3, gap=0.09),
}

def write(name, sig):
    sig = sig / (np.max(np.abs(sig)) + 1e-9) * 10 ** (-12 / 20)        # peak at -12 dB: quiet beside the game
    fade = min(len(sig), int(RATE * 0.01))
    sig[-fade:] *= np.linspace(1, 0, fade)
    pcm = (np.clip(sig, -1, 1) * 32767).astype('<i2')
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, name + '.wav')
        with wave.open(wav, 'wb') as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE); w.writeframes(pcm.tobytes())
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', wav, '-c:a', 'libvorbis', '-q:a', '4',
                        os.path.join(OUT, name + '.ogg')], check=True)

if __name__ == '__main__':
    import sys
    os.makedirs(OUT, exist_ok=True)
    only = sys.argv[1:]                                  # (14.0) python3 tools/sound_pack.py yell: only the kinds named
    for name, make in SOUNDS.items():
        if only and name.split('_')[1] not in only: continue
        write(name, make())
        print('wrote', name)
