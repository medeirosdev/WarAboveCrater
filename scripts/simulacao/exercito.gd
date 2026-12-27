class_name Exercito
extends RefCounted
## Regras de posicionamento: cada time contrata tropas e as coloca na sua
## metade do campo, longe do meio. Usado pela preparação (cliente) e pelo
## anfitrião (validação), em inteiros (mm).

const MARGEM := 1500
const X_MAX := BatalhaSim.META_X - MARGEM
const Z_MIN := BatalhaSim.ZONA_MEIO
const Z_MAX := BatalhaSim.META_Z - MARGEM


static func na_zona(time: int, x: int, z: int) -> bool:
	if absi(x) > X_MAX:
		return false
	var zz := -z if time == 0 else z
	return zz >= Z_MIN and zz <= Z_MAX


## Retângulo da zona do time em metros: Rect2(x, z, largura, profundidade).
static func zona_m(time: int) -> Rect2:
	var z0 := -Z_MAX if time == 0 else Z_MIN
	return Rect2(-X_MAX * 0.001, z0 * 0.001, X_MAX * 0.002, (Z_MAX - Z_MIN) * 0.001)


static func custo_total(lista: Array) -> int:
	var t := 0
	for e: Array in lista:
		t += TiposUnidade.custo(e[0])
	return t
