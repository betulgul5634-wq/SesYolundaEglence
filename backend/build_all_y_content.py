import asyncio
import os
import sys
import wave
import edge_tts
import miniaudio
import numpy as np

sys.stdout.reconfigure(encoding='utf-8')

PURE_DIR = os.path.join(os.path.dirname(__file__), "pure_syllables")


async def synthesize_word(text, pitch="+6Hz", rate="-8%"):
    comm = edge_tts.Communicate(text, "tr-TR-EmelNeural", pitch=pitch, rate=rate)
    mp3_data = b""
    async for chunk in comm.stream():
        if chunk["type"] == "audio":
            mp3_data += chunk["data"]
    dec = miniaudio.decode(mp3_data)
    audio = np.frombuffer(dec.samples, dtype=np.int16)
    return audio, dec.sample_rate, dec.nchannels


def apply_fades_stereo(audio, nchannels, fade_in_frames=350, fade_out_frames=700, target_peak=22000):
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


def build_pure_y_glide(ya_audio, sr, nch):
    # Extract pure palatal [j] onset from 'ya' (205ms..250ms) - zero 'e' and zero 'i' vowel!
    start = int(sr * 0.205) * nch
    seg_len = int(sr * 0.045) * nch
    seg = ya_audio[start:start + seg_len].astype(np.float32)

    edge = int(sr * 0.010) * nch
    seg[:edge] *= np.repeat(np.linspace(0, 1, edge // nch), nch)
    seg[-edge:] *= np.repeat(np.linspace(1, 0, edge // nch), nch)

    overlap = int(sr * 0.010) * nch
    step = len(seg) - overlap
    repeats = 8
    out = np.zeros(step * repeats + overlap, dtype=np.float32)
    for i in range(repeats):
        s = i * step
        out[s:s + len(seg)] += seg

    return apply_fades_stereo(out, nch, fade_in_frames=350, fade_out_frames=700, target_peak=22000)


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


async def main():
    ya_audio, sr, nch = await synthesize_word("ya", pitch="+6Hz", rate="-10%")
    y_pure = build_pure_y_glide(ya_audio, sr, nch)
    save_wav("y.wav", y_pure, sr, nch)

    thresh = 300
    explain_text = (
        "1. Adım: Aynaya bak ve dudaklarını hafifçe gülümser gibi yana aç! "
        "2. Adım: Dilinin ortasını üst damağına doğru kaldır, ama tamamen kapatma! "
        "3. Adım: Kaydıraktan kayar gibi sesini yumuşakça akıt:"
    )
    part1, _, _ = await synthesize_word(explain_text, pitch="+6Hz", rate="-4%")
    nz = np.where(np.abs(part1) > thresh)[0]
    if len(nz) > 0:
        part1 = part1[:min(len(part1), nz[-1] + int(sr * 0.12) * nch)]

    gap = np.zeros(int(sr * 0.18) * nch, dtype=np.int16)
    combined_explain = np.concatenate([part1, gap, y_pure, gap, y_pure])
    explain_ms = save_wav("y_explain.wav", combined_explain, sr, nch)

    g1, _, _ = await synthesize_word("Hazır ol! İçinde", pitch="+6Hz", rate="-2%")
    g2, _, _ = await synthesize_word("sesi bulunan kelimeleri ye ve dev gibi büyü!", pitch="+6Hz", rate="-2%")
    nz1 = np.where(np.abs(g1) > thresh)[0]
    if len(nz1) > 0:
        g1 = g1[:min(len(g1), nz1[-1] + int(sr * 0.08) * nch)]
    nz2 = np.where(np.abs(g2) > thresh)[0]
    if len(nz2) > 0:
        g2 = g2[max(0, nz2[0] - int(sr * 0.05) * nch):]

    short_gap = np.zeros(int(sr * 0.06) * nch, dtype=np.int16)
    combined_game = np.concatenate([g1, short_gap, y_pure, short_gap, g2])
    save_wav("game_intro_y.wav", combined_game, sr, nch)
    print(f"DONE_Y_EXPLAIN_MS={explain_ms}")


if __name__ == "__main__":
    asyncio.run(main())
