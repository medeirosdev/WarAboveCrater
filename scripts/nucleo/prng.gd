class_name Prng
extends RefCounted
## Gerador aleatório determinístico (xorshift32) para a simulação.
## Só usa deslocamentos e XOR em 32 bits: igual em qualquer máquina.
## Nunca use randi()/randf() dentro da simulação; use isto.

const MASCARA := 0xFFFFFFFF

var estado: int


func _init(semente: int = 1) -> void:
	estado = semente & MASCARA
	if estado == 0:
		estado = 0x9E3779B9


func proximo() -> int:
	var x := estado
	x ^= (x << 13) & MASCARA
	x ^= x >> 17
	x ^= (x << 5) & MASCARA
	estado = x & MASCARA
	return estado


## Inteiro em [0, n).
func ate(n: int) -> int:
	if n <= 0:
		return 0
	return proximo() % n


## Inteiro em [a, b].
func entre(a: int, b: int) -> int:
	return a + ate(b - a + 1)
