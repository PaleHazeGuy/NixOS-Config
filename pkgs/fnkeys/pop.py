import math
import struct
import sys
import wave

rate = 44100
length = 0.11
frames = []
phase = 0.0

for i in range(int(rate * length)):
	t = i / rate
	freq = 320 + 520 * math.exp(-t * 70)
	phase += 2 * math.pi * freq / rate
	attack = min(1.0, t / 0.002)
	sample = 0.55 * attack * math.exp(-t * 38) * math.sin(phase)
	frames.append(struct.pack("<h", int(sample * 32767)))

with wave.open(sys.argv[1], "wb") as out:
	out.setnchannels(1)
	out.setsampwidth(2)
	out.setframerate(rate)
	out.writeframes(b"".join(frames))
