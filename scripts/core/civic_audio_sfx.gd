class_name CivicAudioSfx
extends RefCounted
## Original finite procedural effects; no external recordings or musical cues.
const RATE := 22050

static func make_effect(kind: String) -> AudioStreamWAV:
    var duration: float = {"step": 0.13, "step_alt": 0.11, "interact": 0.085,
        "vehicle": 1.0, "mount": 0.18, "complete": 0.28}.get(kind, 0.1)
    var count := int(round(duration * RATE))
    var data := PackedByteArray()
    data.resize(count * 2)
    var seed := 173
    var low_noise := 0.0
    for i in range(count):
        var t := float(i) / RATE
        seed = (seed * 16807) % 2147483647
        var noise := float(seed) / 1073741823.5 - 1.0
        low_noise = lerpf(low_noise, noise, 0.17)
        var envelope := minf(t / 0.006, 1.0) * maxf(0.0, 1.0 - t / duration)
        var value := 0.0
        match kind:
            "step", "step_alt":
                var body := 100.0 if kind == "step" else 127.0
                value = (0.43 * low_noise + 0.25 * sin(TAU * body * t) * exp(-t * 29.0)) * envelope
            "interact":
                value = (0.35 * noise + 0.2 * sin(TAU * 430.0 * t)) * envelope * exp(-t * 24.0)
            "mount":
                value = (0.28 * low_noise + 0.18 * sin(TAU * 65.0 * t)) * envelope * exp(-t * 9.0)
            "complete":
                # Brief non-pitched mechanical confirmation / paper stamp.
                value = (0.4 * low_noise + 0.22 * noise) * envelope * exp(-t * 10.0)
                if t > 0.09:
                    value += 0.2 * noise * exp(-(t - 0.09) * 42.0) * envelope
            "vehicle":
                # Integer periods ensure seamless continuous motor texture.
                value = 0.32 * sin(TAU * 38.0 * t) + 0.14 * sin(TAU * 76.0 * t) + 0.08 * sin(TAU * 152.0 * t)
        data.encode_s16(i * 2, int(round(clampf(value, -1.0, 1.0) * 26000.0)))
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = RATE
    stream.stereo = false
    stream.data = data
    if kind == "vehicle":
        stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
        stream.loop_begin = 0
        stream.loop_end = count
    return stream
