extends RefCounted
class_name RigorProceduralAudio

## Original deterministic sound design generated at runtime.
## These are authored game cues, not field recordings or sample placeholders.

const SAMPLE_RATE := 22050
static var _cache: Dictionary = {}

static func create_stream(key: String) -> AudioStreamWAV:
    if _cache.has(key):
        return _cache[key] as AudioStreamWAV
    var looping := key in ["music_dark_lab", "music_power_restored", "room_hum", "ventilation"]
    var duration := 10.0 if key.begins_with("music_") else (6.0 if looping else 1.15)
    var frame_count := int(SAMPLE_RATE * duration)
    var pcm := PackedByteArray()
    pcm.resize(frame_count * 2)
    for index in range(frame_count):
        var time := float(index) / float(SAMPLE_RATE)
        var value := 0.0
        if key.begins_with("music_"):
            value = _music_sample(key, time)
        elif looping:
            value = _ambience_sample(key, time, index)
        else:
            value = _effect_sample(key, time, index, duration)
        pcm.encode_s16(index * 2, int(round(clampf(value, -0.92, 0.92) * 32767.0)))
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = SAMPLE_RATE
    stream.stereo = false
    stream.data = pcm
    stream.loop_mode = AudioStreamWAV.LOOP_FORWARD if looping else AudioStreamWAV.LOOP_DISABLED
    stream.loop_begin = 0
    stream.loop_end = frame_count
    _cache[key] = stream
    return stream

static func _effect_sample(key: String, time: float, index: int, duration: float) -> float:
    var remaining := clampf(1.0 - time / duration, 0.0, 1.0)
    var noise := sin(float(index) * 12.9898 + 78.233) * sin(float(index) * 0.067)
    var envelope := pow(remaining, 2.0)
    match key:
        "buttons":
            return envelope * (sin(TAU * 1120.0 * time) * 0.30 + noise * 0.11)
        "glass_pickup":
            return envelope * (sin(TAU * 690.0 * time) * 0.22 + sin(TAU * 1025.0 * time) * 0.12 + noise * 0.035)
        "clink":
            return envelope * (sin(TAU * 1480.0 * time) * 0.24 + sin(TAU * 2210.0 * time) * 0.12)
        "setdown":
            return envelope * (sin(TAU * 115.0 * time) * 0.28 + sin(TAU * 420.0 * time) * 0.08 + noise * 0.07)
        "break":
            return envelope * (noise * 0.36 + sin(TAU * (820.0 + 210.0 * remaining) * time) * 0.09)
        "footsteps_tile":
            return envelope * (sin(TAU * 74.0 * time) * 0.22 + noise * 0.15)
        "pouring":
            var flow := 0.56 + 0.44 * sin(TAU * 3.1 * time)
            return (noise * 0.12 + sin(TAU * (178.0 + 54.0 * flow) * time) * 0.075) * (0.65 + 0.35 * remaining)
        "bubbling":
            var bubbles := pow(maxf(0.0, sin(TAU * 3.8 * time)), 3.0)
            return bubbles * (sin(TAU * (180.0 + 270.0 * remaining) * time) * 0.22 + noise * 0.035)
        "stirrer_motor":
            return (sin(TAU * 92.0 * time) * 0.18 + sin(TAU * 184.0 * time) * 0.055 + noise * 0.015) * (0.7 + 0.3 * remaining)
        "hotplate":
            return sin(TAU * 60.0 * time) * 0.17 + sin(TAU * 120.0 * time) * 0.055 + noise * 0.018
        "success":
            var note := 440.0 if time < 0.18 else (554.37 if time < 0.38 else 659.25)
            return envelope * (sin(TAU * note * time) * 0.17 + sin(TAU * note * 2.0 * time) * 0.035)
        "error":
            var pitch := lerpf(490.0, 315.0, clampf(time / duration, 0.0, 1.0))
            return envelope * (sin(TAU * pitch * time) * 0.19 + sin(TAU * (pitch * 1.19) * time) * 0.07)
        "power_restore":
            var pitch := lerpf(330.0, 784.0, clampf(time / duration, 0.0, 1.0))
            return envelope * (sin(TAU * pitch * time) * 0.16 + sin(TAU * pitch * 1.25 * time) * 0.08 + sin(TAU * pitch * 1.5 * time) * 0.06)
        _:
            return 0.0

static func _ambience_sample(key: String, time: float, index: int) -> float:
    var noise := sin(float(index) * 12.9898 + 14.21) * sin(float(index) * 0.041)
    match key:
        "room_hum":
            return sin(TAU * 58.0 * time) * 0.035 + sin(TAU * 116.0 * time) * 0.014 + noise * 0.004
        "ventilation":
            var breath := 0.65 + 0.35 * sin(TAU * 0.12 * time)
            return (noise * 0.024 + sin(TAU * 72.0 * time) * 0.018) * breath
        _:
            return 0.0

static func _music_sample(key: String, time: float) -> float:
    var breath := 0.72 + 0.28 * sin(TAU * 0.085 * time)
    var attack := clampf(time / 2.0, 0.0, 1.0)
    if key == "music_dark_lab":
        var drone := sin(TAU * 55.0 * time) * 0.42 + sin(TAU * 82.41 * time) * 0.27 + sin(TAU * 110.0 * time) * 0.16
        var upper := sin(TAU * 164.81 * time + 0.3 * sin(TAU * 0.07 * time)) * 0.08
        return (drone + upper) * breath * attack * 0.075
    if key == "music_power_restored":
        var chord := sin(TAU * 110.0 * time) * 0.28 + sin(TAU * 138.59 * time) * 0.25 + sin(TAU * 164.81 * time) * 0.22 + sin(TAU * 220.0 * time) * 0.13
        var shimmer := sin(TAU * 329.63 * time + 0.15 * sin(TAU * 0.09 * time)) * 0.06
        return (chord + shimmer) * breath * attack * 0.065
    return 0.0
