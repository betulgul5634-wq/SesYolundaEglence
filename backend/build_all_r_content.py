import asyncio
import os
import sys
import wave
import edge_tts
import miniaudio
import numpy as np

sys.stdout.reconfigure(encoding='utf-8')

PURE_DIR = os.path.join(os.path.dirname(__file__), "pure_syllables")
os.makedirs(PURE_DIR, exist_ok=True)


async def synthesize_word(text, pitch="+6Hz", rate="-8%"):
    comm = edge_tts.Communicate(text, "tr-TR-EmelNeural", pitch=pitch, rate=rate)
    mp3_data = b""
    async for chunk in comm.stream():
        if chunk["type"] == "audio":
            mp3_data += chunk["data"]
    dec = miniaudio.decode(mp3_data)
    audio = np.frombuffer(dec.samples, dtype=np.int16)
    return audio, dec.sample_rate, dec.nchannels


def apply_fades_stereo(audio, nchannels, fade_in_frames=220, fade_out_frames=440, target_peak=26000):
    audio = audio.astype(np.float32)
    fade_in_samples = min(fade_in_frames * nchannels, len(audio))
    fade_out_samples = min(fade_out_frames * nchannels, len(audio))

    if fade_in_samples > 0:
        n_in = fade_in_samples // nchannels
        curve = np.repeat(np.linspace(0, 1, n_in), nchannels)
        audio[:len(curve)] *= curve
    if fade_out_samples > 0:
        n_out = fade_out_samples // nchannels
        curve = np.repeat(np.linspace(1, 0, n_out), nchannels)
        audio[-len(curve):] *= curve

    peak = np.max(np.abs(audio))
    if peak > 0:
        audio = audio / peak * target_peak

    tail_samples = int(0.10 * 44100) * nchannels
    tail = np.zeros(tail_samples, dtype=np.float32)
    audio = np.concatenate([audio, tail])
    return audio.astype(np.int16)


def save_wav(filename, audio, sr, nch):
    path = os.path.join(PURE_DIR, filename)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(nch)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(audio.tobytes())
    dur_ms = int(len(audio) / nch / sr * 1000)
    print(f"Saved {filename}: {dur_ms}ms", flush=True)
    return dur_ms


def build_pure_r_trill(ara_audio, sr, nch):
    # In 'ara' at rate=-10%, the alveolar tap dip is around 690ms..745ms (20ms chunk ~34..37).
    # Find the exact local RMS minimum between 550ms and 850ms to center the tap cleanly.
    win = int(sr * 0.015) * nch
    start_search = int(sr * 0.55) * nch
    end_search = min(int(sr * 0.85) * nch, len(ara_audio) - win)

    min_rms = float("inf")
    min_pos = int(sr * 0.70) * nch
    for pos in range(start_search, end_search, int(sr * 0.005) * nch):
        seg = ara_audio[pos:pos + win].astype(np.float32)
        rms = float(np.sqrt(np.mean(seg ** 2)))
        if rms < min_rms and rms > 200:
            min_rms = rms
            min_pos = pos

    # Take a 52ms tap window centered slightly after the dip (capture release burst without vowel tail)
    tap_start = max(0, min_pos - int(sr * 0.022) * nch)
    tap_len = int(sr * 0.052) * nch
    tap = ara_audio[tap_start:tap_start + tap_len].astype(np.float32)

    # Smooth edges of single tap
    edge = int(sr * 0.008) * nch
    tap[:edge] *= np.repeat(np.linspace(0, 1, edge // nch), nch)
    tap[-edge:] *= np.repeat(np.linspace(1, 0, edge // nch), nch)

    # Repeat 6 taps with 6ms overlap to create a 270ms sustained 22Hz trilled 'rrrrrr'
    overlap = int(sr * 0.006) * nch
    step = len(tap) - overlap
    total_len = step * 6 + overlap
    trill = np.zeros(total_len, dtype=np.float32)
    for i in range(6):
        # Slight natural energy contour across the trill
        gain = 0.85 + 0.15 * np.sin(np.pi * i / 5.0)
        s = i * step
        trill[s:s + len(tap)] += tap * gain

    return apply_fades_stereo(trill, nch, fade_in_frames=300, fade_out_frames=600, target_peak=22000)


async def main():
    ara_audio, sr, nch = await synthesize_word("ara", pitch="+6Hz", rate="-10%")
    r_trill = build_pure_r_trill(ara_audio, sr, nch)
    save_wav("r.wav", r_trill, sr, nch)

    # Build r_explain.wav without 'R! R!' (which Edge-TTS reads as 'Re! Re!')
    explain_text = (
        "1. Adım: Ağzını hafifçe arala! Dilinin ucunu üst ön dişlerinin arkasındaki damağa yaklaştır. "
        "Dil ucun serbest kalsın! 2. Adım: Derin bir nefes al ve havayı dilinin ucuna doğru kuvvetlice üfle! "
        "3. Adım: Yarış arabasının motoru gibi dil ucunu neşeyle titret:"
    )
    part1, _, _ = await synthesize_word(explain_text, pitch="+6Hz", rate="-4%")
    # Trim trailing silence from part1
    thresh = 300
    nz = np.where(np.abs(part1) > thresh)[0]
    if len(nz) > 0:
        part1 = part1[:min(len(part1), nz[-1] + int(sr * 0.12) * nch)]

    gap = np.zeros(int(sr * 0.18) * nch, dtype=np.int16)
    combined_explain = np.concatenate([part1, gap, r_trill, gap, r_trill])
    explain_ms = save_wav("r_explain.wav", combined_explain, sr, nch)

    # Build game_intro_r.wav with pure 'rrrr' trill
    g1, _, _ = await synthesize_word("Hazır ol! İçinde", pitch="+6Hz", rate="-2%")
    g2, _, _ = await synthesize_word("sesi bulunan kelimeleri ye ve dev gibi büyü!", pitch="+6Hz", rate="-2%")
    nz1 = np.where(np.abs(g1) > thresh)[0]
    if len(nz1) > 0:
        g1 = g1[:min(len(g1), nz1[-1] + int(sr * 0.08) * nch)]
    nz2 = np.where(np.abs(g2) > thresh)[0]
    if len(nz2) > 0:
        g2 = g2[max(0, nz2[0] - int(sr * 0.05) * nch):]

    short_gap = np.zeros(int(sr * 0.06) * nch, dtype=np.int16)
    combined_game = np.concatenate([g1, short_gap, r_trill, short_gap, g2])
    save_wav("game_intro_r.wav", combined_game, sr, nch)
    print(f"DONE_R_EXPLAIN_MS={explain_ms}")


if __name__ == "__main__":
    asyncio.run(main())
