class_name Thunder
extends AudioStreamPlayer
## Trovão sintetizado (nosso, sem amostra gravada): ruído marrom com estalo inicial e
## ronco que vai sumindo, gerado uma vez com semente fixa. Toca com atraso depois do raio.

@export var duration_s: float = 2.6
@export var mix_rate: int = 22050
@export var rng_seed: int = 4242


func _ready() -> void:
	stream = _synth()


## Toca o trovão daqui a `delay_s` segundos (o som chega depois da luz).
func rumble_after(delay_s: float) -> void:
	get_tree().create_timer(delay_s).timeout.connect(play)


func _synth() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var n := int(duration_s * mix_rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	var brown := 0.0
	var slow := 0.0
	for i in n:
		var t := float(i) / mix_rate
		brown = clampf(brown + rng.randf_range(-1.0, 1.0) * 0.08, -1.0, 1.0)
		slow = lerpf(slow, brown, 0.02)
		var crack := rng.randf_range(-1.0, 1.0) * exp(-t * 18.0)
		var rumble := slow * 3.0 * exp(-t * 1.4) * (0.75 + 0.25 * sin(t * 7.0))
		var v := clampf((crack * 0.6 + rumble) * 0.8, -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.data = data
	return wav
