"""
Klinik Artikülasyon Analiz Hattı (4 Katmanlı Pipeline)
1. Ses Ön İşleme & Segmentasyon (16 kHz mono, pre-emphasis, enerji tabanlı VAD)
2. Akustik & Fonetik Özellik Çıkarımı (MFCC, Spektral Centroid, Spektral Tilt, ZCR, VOT, F1/F2)
3. Fonetik Sınıflandırma & Karşılaştırma (Wav2Vec2-CTC GOP + Akustik Profil + MFCC-DTW Benzerlik)
4. Ölçüm Tabanlı Klinik Geri Bildirim & Katmanlı Metrik Üretimi
"""

import io
import os
import wave
from math import gcd
import numpy as np
from scipy.fftpack import dct
from scipy.signal import resample_poly, lfilter

TURKISH_CONSONANTS = [
    "p", "b", "t", "d", "k", "g", "f", "v", "s", "z",
    "ş", "j", "h", "ç", "c", "m", "n", "l", "r", "y",
]

# Artikülasyon sınıfları (Klinik fonetik profil)
BILABIAL_STOPS = {"p", "b"}
ALVEOLAR_STOPS = {"t", "d"}
VELAR_STOPS = {"k", "g"}
VOICELESS_FRICATIVES = {"s", "ş", "f", "h"}
VOICED_FRICATIVES = {"z", "j", "v"}
AFFRICATES = {"ç", "c"}
SONORANTS = {"m", "n", "l", "r", "y"}

_mfcc_cache = {}


def preprocess_wav_16k(wav_bytes: bytes) -> dict:
    """Katman 1: 16 kHz mono dönüşüm ve enerji tabanlı konuşma segmentasyonu."""
    if not wav_bytes or len(wav_bytes) < 44:
        return {"valid": False, "audio": np.zeros(0, dtype=np.float32), "sr": 16000, "duration_ms": 0}
    try:
        with wave.open(io.BytesIO(wav_bytes), "rb") as wf:
            sr_in = wf.getframerate()
            nch = wf.getnchannels()
            sw = wf.getsampwidth()
            raw = wf.readframes(wf.getnframes())
        if sw == 2:
            x = np.frombuffer(raw, dtype=np.int16).astype(np.float32) / 32768.0
        elif sw == 1:
            x = (np.frombuffer(raw, dtype=np.uint8).astype(np.float32) - 128.0) / 128.0
        else:
            return {"valid": False, "audio": np.zeros(0, dtype=np.float32), "sr": 16000, "duration_ms": 0}
        if nch > 1:
            x = x[::nch]
        if len(x) == 0:
            return {"valid": False, "audio": np.zeros(0, dtype=np.float32), "sr": 16000, "duration_ms": 0}
        if sr_in != 16000:
            g = gcd(sr_in, 16000)
            x = resample_poly(x, 16000 // g, sr_in // g).astype(np.float32)

        peak = float(np.max(np.abs(x)))
        if peak < 1e-4:
            return {"valid": False, "audio": x, "sr": 16000, "duration_ms": int(len(x) / 16.0)}

        # Enerji tabanlı VAD segmentasyonu (yumuşak ünsüz patlamalarını korumak için %5 eşik + 120ms pay)
        frame_len, hop = 320, 160  # 20ms, 10ms @ 16kHz
        n_frames = max(1, (len(x) - frame_len) // hop)
        peaks = np.array([float(np.max(np.abs(x[i * hop : i * hop + frame_len]))) for i in range(n_frames)])
        active = np.where(peaks > peak * 0.05)[0]
        if len(active) > 0:
            s_idx = max(0, int(active[0] * hop) - 1920)   # 120ms pre-roll
            e_idx = min(len(x), int(active[-1] * hop + frame_len) + 1920)
            seg = x[s_idx:e_idx]
        else:
            seg = x

        return {
            "valid": True,
            "audio": seg,
            "sr": 16000,
            "duration_ms": int(len(seg) / 16.0),
            "peak": peak,
            "rms": float(np.sqrt(np.mean(seg ** 2))),
        }
    except Exception as e:
        print(f"[Pipeline Preprocess Error] {e}", flush=True)
        return {"valid": False, "audio": np.zeros(0, dtype=np.float32), "sr": 16000, "duration_ms": 0}


def compute_mfcc_cmvn(x: np.ndarray, sr: int = 16000, n_mfcc: int = 13) -> np.ndarray:
    """13 MFCC + Delta (CMVN normalize: konuşmacı/mikrofon farkını azaltır)."""
    if len(x) < 400:
        return np.zeros((1, n_mfcc * 2), dtype=np.float32)
    x_pe = np.append(x[0], x[1:] - 0.97 * x[:-1])
    frame_len, hop = 400, 160
    n_frames = max(1, 1 + (len(x_pe) - frame_len) // hop)
    frames = np.zeros((n_frames, frame_len), dtype=np.float32)
    win = np.hamming(frame_len).astype(np.float32)
    for i in range(n_frames):
        seg = x_pe[i * hop : i * hop + frame_len]
        frames[i, : len(seg)] = seg
    frames *= win
    pow_spec = (np.abs(np.fft.rfft(frames, n=512)) ** 2) / 512.0

    n_filt = 26
    low_mel = 2595.0 * np.log10(1.0 + 80.0 / 700.0)
    high_mel = 2595.0 * np.log10(1.0 + (sr / 2.0) / 700.0)
    mel_pts = np.linspace(low_mel, high_mel, n_filt + 2)
    hz_pts = 700.0 * (10.0 ** (mel_pts / 2595.0) - 1.0)
    bins = np.floor(513 * hz_pts / sr).astype(int)
    fbank = np.zeros((n_filt, 257), dtype=np.float32)
    for m in range(1, n_filt + 1):
        l, c, r = bins[m - 1], bins[m], bins[m + 1]
        for k in range(l, c):
            if c > l:
                fbank[m - 1, k] = (k - l) / (c - l)
        for k in range(c, r):
            if r > c:
                fbank[m - 1, k] = (r - k) / (r - c)
    fb = np.maximum(np.dot(pow_spec, fbank.T), 1e-10)
    mfcc = dct(np.log(fb), type=2, axis=1, norm="ortho")[:, 1 : n_mfcc + 1]
    mfcc = (mfcc - np.mean(mfcc, axis=0, keepdims=True)) / (np.std(mfcc, axis=0, keepdims=True) + 1e-6)
    delta = np.gradient(mfcc, axis=0) if len(mfcc) > 1 else np.zeros_like(mfcc)
    return np.hstack([mfcc, delta]).astype(np.float32)


def _estimate_formants_f1_f2(vowel_seg: np.ndarray, sr: int = 16000) -> tuple[int, int]:
    """LPC (Levinson-Durbin / autocorrelation) ile ünlü çekirdeğinden F1 ve F2 tahmini."""
    if len(vowel_seg) < 256:
        return 0, 0
    try:
        x = lfilter([1.0, -0.97], [1.0], vowel_seg * np.hamming(len(vowel_seg)))
        order = 16
        r = np.correlate(x, x, mode="full")[len(x) - 1 : len(x) + order]
        if r[0] < 1e-10:
            return 0, 0
        # Levinson-Durbin
        a = np.zeros(order + 1, dtype=np.float64)
        a[0] = 1.0
        err = r[0]
        for i in range(1, order + 1):
            acc = r[i] + np.dot(a[1:i], r[i - 1 : 0 : -1])
            k = -acc / (err + 1e-12)
            a_new = a.copy()
            for j in range(1, i):
                a_new[j] = a[j] + k * a[i - j]
            a_new[i] = k
            a = a_new
            err *= 1.0 - k * k
        roots = np.roots(a)
        roots = roots[np.imag(roots) >= 0.01]
        angles = np.arctan2(np.imag(roots), np.real(roots))
        freqs = sorted([f for f in (angles * (sr / (2.0 * np.pi))) if 220 <= f <= 3500])
        f1 = int(freqs[0]) if len(freqs) >= 1 else 0
        f2 = int(freqs[1]) if len(freqs) >= 2 else 0
        return f1, f2
    except Exception:
        return 0, 0


def extract_acoustic_features(audio_16k: np.ndarray, sr: int = 16000) -> dict:
    """
    Katman 2: Akustik & Fonetik Özellik Çıkarımı
    - Spektral Centroid (Hz)
    - Spektral Tilt (dB: yüksek bant 2-6kHz / alçak bant 0.1-1kHz)
    - ZCR (Zero-Crossing Rate)
    - HF Enerji Oranı (>3200 Hz)
    - VOT (Voice Onset Time tahmini, ms)
    - Formantlar (F1, F2 Hz)
    - Hece Süresi (ms)
    """
    if len(audio_16k) < 320:
        return {
            "duration_ms": int(len(audio_16k) / 16.0),
            "spectral_centroid_hz": 0.0,
            "spectral_tilt_db": 0.0,
            "zcr": 0.0,
            "hf_ratio": 0.0,
            "vot_ms": 0.0,
            "f1_hz": 0,
            "f2_hz": 0,
        }

    # Onset/burst penceresi (ilk 120ms) + tam ses analizi
    onset_len = min(len(audio_16k), int(sr * 0.12))
    onset = audio_16k[:onset_len]
    onset_norm = onset / (np.max(np.abs(onset)) + 1e-9)

    zcr = float(np.mean(np.diff(onset_norm > 0) != 0))
    spec = np.abs(np.fft.rfft(onset_norm * np.hamming(len(onset_norm))))
    freqs = np.fft.rfftfreq(len(onset_norm), 1.0 / sr)
    total_e = float(np.sum(spec)) + 1e-9
    centroid = float(np.sum(freqs * spec) / total_e)
    hf_ratio = float(np.sum(spec[freqs > 3200]) / total_e)

    low_e = float(np.sum(spec[(freqs >= 100) & (freqs <= 1000)] ** 2)) + 1e-9
    high_e = float(np.sum(spec[(freqs >= 2000) & (freqs <= 6500)] ** 2)) + 1e-9
    spectral_tilt_db = float(10.0 * np.log10(high_e / low_e))

    # VOT (Voice Onset Time) tahmini: patlama başlangıcından periyodik sesli ünlü başlangıcına kadar geçen ms
    hop = 80  # 5ms
    win = 160  # 10ms
    n_f = max(1, (len(audio_16k) - win) // hop)
    peak_all = float(np.max(np.abs(audio_16k))) + 1e-9
    burst_idx = -1
    voicing_idx = -1
    for i in range(n_f):
        seg = audio_16k[i * hop : i * hop + win]
        seg_rms = float(np.sqrt(np.mean(seg ** 2)))
        seg_zcr = float(np.mean(np.diff(seg > 0) != 0))
        if burst_idx == -1 and seg_rms > peak_all * 0.04:
            burst_idx = i
        if burst_idx != -1 and voicing_idx == -1 and seg_rms > peak_all * 0.18 and seg_zcr < 0.14:
            voicing_idx = i
            break
    vot_ms = float(max(0, (voicing_idx - burst_idx) * 5)) if (burst_idx != -1 and voicing_idx != -1) else 0.0

    # Ünlü çekirdeği (en yüksek enerjili 40ms pencere) üzerinden F1/F2 tahmini
    v_win = min(len(audio_16k), 640)
    best_pos = 0
    best_e = -1.0
    for pos in range(0, max(1, len(audio_16k) - v_win), 160):
        e = float(np.sum(audio_16k[pos : pos + v_win] ** 2))
        if e > best_e:
            best_e = e
            best_pos = pos
    f1_hz, f2_hz = _estimate_formants_f1_f2(audio_16k[best_pos : best_pos + v_win], sr)

    return {
        "duration_ms": int(len(audio_16k) / 16.0),
        "spectral_centroid_hz": round(centroid, 1),
        "spectral_tilt_db": round(spectral_tilt_db, 2),
        "zcr": round(zcr, 4),
        "hf_ratio": round(hf_ratio, 3),
        "vot_ms": round(vot_ms, 1),
        "f1_hz": f1_hz,
        "f2_hz": f2_hz,
    }


def compute_dtw_similarity(audio_16k: np.ndarray, ref_wav_path: str) -> float:
    """Referans akustik şablon (pure_syllables) ile CMVN-MFCC DTW benzerlik skoru (0-100)."""
    if not os.path.exists(ref_wav_path) or len(audio_16k) < 400:
        return 0.0
    try:
        if ref_wav_path not in _mfcc_cache:
            with open(ref_wav_path, "rb") as f:
                ref_prep = preprocess_wav_16k(f.read())
            _mfcc_cache[ref_wav_path] = compute_mfcc_cmvn(ref_prep["audio"]) if ref_prep["valid"] else None
        ref_mfcc = _mfcc_cache[ref_wav_path]
        if ref_mfcc is None or len(ref_mfcc) == 0:
            return 0.0
        usr_mfcc = compute_mfcc_cmvn(audio_16k)
        n, m = len(usr_mfcc), len(ref_mfcc)
        # Hızlı DTW (O(n*m), n,m ~ 25-60 çerçeve -> <2ms)
        cost = np.linalg.norm(usr_mfcc[:, None, :] - ref_mfcc[None, :, :], axis=2)
        dp = np.full((n + 1, m + 1), np.inf, dtype=np.float32)
        dp[0, 0] = 0.0
        for i in range(1, n + 1):
            for j in range(1, m + 1):
                dp[i, j] = cost[i - 1, j - 1] + min(dp[i - 1, j], dp[i, j - 1], dp[i - 1, j - 1])
        avg_dist = float(dp[n, m] / (n + m))
        # Mesafe 1.5 -> ~100%, 4.5 -> ~0%
        sim = max(0.0, min(100.0, (4.5 - avg_dist) / 3.0 * 100.0))
        return round(sim, 1)
    except Exception:
        return 0.0


def build_clinical_acoustic_summary(
    target_text: str,
    p_clean: str,
    features: dict,
    ctc_result: dict | None,
    dtw_sim: float,
    is_correct: bool,
    detected_text: str,
) -> dict:
    """
    Katman 4: Ölçüme dayalı katmanlı metrikler ve klinisyen/kullanıcı özeti.
    - Hedef Fonem Olasılığı (GOP %)
    - Akustik Benzerlik & Sapma Skoru (%)
    - Yer Değiştirme (Substitution) Tespiti
    - Sayısal ölçümlere dayanan anlaşılır klinik açıklama
    """
    gop_prob = float((ctc_result or {}).get("target_prob", 0.0))
    top_cons = (ctc_result or {}).get("top_consonant", "")
    top_prob = float((ctc_result or {}).get("top_prob", 0.0))

    # Akustik Benzerlik Skoru: GOP (%65) + DTW (%35) (veya GOP yoksa DTW + doğruluk tabanı)
    if ctc_result and (gop_prob > 0 or top_prob > 0):
        acoustic_sim = round(min(100.0, (gop_prob * 100.0) * 0.65 + dtw_sim * 0.35), 1)
    elif dtw_sim > 0:
        acoustic_sim = round(dtw_sim, 1)
    else:
        acoustic_sim = 92.0 if is_correct else 35.0

    acoustic_dev = round(max(0.0, 100.0 - acoustic_sim), 1)

    # Yer değiştirme (substitution) tespiti: hedef yanlış ve başka bir ünsüz baskınsa
    is_substitution = False
    detected_ph = p_clean if is_correct else ""
    if not is_correct:
        if top_cons and top_cons != p_clean and top_prob >= 0.35:
            is_substitution = True
            detected_ph = top_cons
        elif detected_text:
            for c in TURKISH_CONSONANTS:
                if c in detected_text.lower() and c != p_clean:
                    is_substitution = True
                    detected_ph = c
                    break

    centroid = features.get("spectral_centroid_hz", 0.0)
    tilt = features.get("spectral_tilt_db", 0.0)
    vot = features.get("vot_ms", 0.0)
    f1 = features.get("f1_hz", 0)
    f2 = features.get("f2_hz", 0)

    if is_correct:
        summary = (
            f"Hedef /{p_clean}/ ('{target_text}') akustik profili uyumlu "
            f"(Benzerlik: %{int(round(acoustic_sim))}, Centroid: {int(round(centroid))} Hz, VOT: {int(round(vot))} ms)."
        )
    elif is_substitution and detected_ph:
        summary = (
            f"Hedef: /{p_clean}/ ('{target_text}') ➔ Yer değiştirme saptandı: /{detected_ph}/ örüntüsü baskın "
            f"(Centroid: {int(round(centroid))} Hz, Tilt: {tilt:+.1f} dB, VOT: {int(round(vot))} ms, Sapma: %{int(round(acoustic_dev))})."
        )
    else:
        summary = (
            f"Hedef: /{p_clean}/ ('{target_text}') akustik sapma yüksek (Sapma: %{int(round(acoustic_dev))}, "
            f"Centroid: {int(round(centroid))} Hz, F1/F2: {f1}/{f2} Hz). Dudak/dil yerleşimi pekiştirilmeli."
        )

    return {
        "acoustic_similarity_score": int(round(acoustic_sim)),
        "acoustic_deviation_score": int(round(acoustic_dev)),
        "target_phoneme_prob": int(round(gop_prob * 100.0)),
        "detected_phoneme": detected_ph or top_cons or p_clean,
        "is_substitution": is_substitution,
        "acoustic_metrics": {
            **features,
            "dtw_similarity": dtw_sim,
            "gop_target_prob": round(gop_prob, 3),
            "gop_top_consonant": top_cons,
            "gop_top_prob": round(top_prob, 3),
        },
        "clinical_summary": summary,
    }
