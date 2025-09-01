# evezalert/sd_volume_hook.py
# Runtime hook to scale sounddevice playback volume based on settings in config_store.
# Import this early in main.py to affect all sd.play() calls.

import sounddevice as sd
import numpy as np
import config_store as cfg

_orig_play = sd.play

def _get_volume():
    try:
        v = float(cfg.get("hostile_sound_volume", cfg.get("sound_volume", "0.8")))
    except Exception:
        v = 0.8
    if not (v == v):  # NaN check
        v = 0.8
    return max(0.0, min(1.0, v))

def play_scaled(data, samplerate, *args, **kwargs):
    vol = _get_volume()
    try:
        arr = np.asarray(data, dtype=np.float32)
        arr = np.clip(arr * vol, -1.0, 1.0)
    except Exception:
        arr = data
    return _orig_play(arr, samplerate, *args, **kwargs)

# Patch
sd.play = play_scaled
