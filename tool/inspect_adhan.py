"""Prints durations, silences and a speech-to-text transcript of each adhan file (CI only)."""
import subprocess, sys
import numpy as np
from faster_whisper import WhisperModel

model = WhisperModel("small", device="cpu", compute_type="int8")
for path in sys.argv[1:]:
    print("=====", path)
    subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", path])
    log = subprocess.run(["ffmpeg", "-i", path, "-af", "silencedetect=n=-32dB:d=1.2", "-f", "null", "-"], capture_output=True, text=True).stderr
    print("\n".join(l.split("] ")[-1] for l in log.splitlines() if "silence_" in l))
    pcm = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", path, "-f", "f32le", "-ac", "1", "-ar", "16000", "-"], capture_output=True, check=True).stdout
    for s in model.transcribe(np.frombuffer(pcm, np.float32).copy(), language="ar", beam_size=5, condition_on_previous_text=False)[0]:
        print(f"{s.start:7.1f} {s.end:7.1f} {s.text}")
