class_name Estilo
extends RefCounted
## Identidade visual da interface: fontes, cores, painéis e botões.

const OURO := Color("#d4a94a")
const OURO_CLARO := Color("#f3d891")
const TEXTO := Color("#e9edf3")
const SUAVE := Color("#98a2b3")
const FUNDO := Color(0.035, 0.045, 0.07, 0.88)
const LINHA := Color(0.83, 0.66, 0.29, 0.45)

const F_TITULO := "res://assets/fonts/EBGaramond12-Bold.ttf"
const F_SERIFA := "res://assets/fonts/EBGaramond12-Regular.ttf"
const F_ITALICO := "res://assets/fonts/EBGaramond12-Italic.ttf"
const F_NORMAL := "res://assets/fonts/Inter-Regular.otf"
const F_MEDIA := "res://assets/fonts/Inter-SemiBold.otf"
const F_FORTE := "res://assets/fonts/Inter-Bold.otf"

static var _fontes: Dictionary = {}
static var _tema: Theme


## Fonte com espaçamento entre letras (em px).
static func fonte(caminho: String, espaco := 0) -> Font:
	var chave := "%s|%d" % [caminho, espaco]
	if _fontes.has(chave):
		return _fontes[chave]
	var base: FontFile = load(caminho)
	var f := FontVariation.new()
	f.base_font = base
	f.spacing_glyph = espaco
	_fontes[chave] = f
	return f


static func rotulo(texto: String, tamanho: int, caminho := F_MEDIA, cor := TEXTO, espaco := 0) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override("font", fonte(caminho, espaco))
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func sombra(l: Label, tamanho := 6, cor := Color(0, 0, 0, 0.6)) -> void:
	l.add_theme_color_override("font_shadow_color", cor)
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 3)
	l.add_theme_constant_override("shadow_outline_size", tamanho)


static func caixa(cor_fundo := FUNDO, cor_borda := LINHA, borda := 1, raio := 3, margem := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor_fundo
	s.border_color = cor_borda
	s.set_border_width_all(borda)
	s.set_corner_radius_all(raio)
	if margem > 0:
		s.set_content_margin_all(margem)
	return s


static func painel(margem := 36) -> PanelContainer:
	var p := PanelContainer.new()
	var s := caixa(FUNDO, LINHA, 1, 4, margem)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 24
	p.add_theme_stylebox_override("panel", s)
	p.theme = tema()
	return p


## Linha dourada com um losango no meio (ornamento).
static func ornamento(largura := 420.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(largura, 14)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grad := Gradient.new()
	grad.set_color(0, Color(OURO, 0.0))
	grad.set_color(1, OURO)
	for lado in 2:
		var t := GradientTexture2D.new()
		t.gradient = grad
		t.width = 256
		t.height = 2
		if lado == 1:
			t.fill_from = Vector2(1, 0)
			t.fill_to = Vector2(0, 0)
		var r := TextureRect.new()
		r.texture = t
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.position = Vector2(0 if lado == 0 else largura * 0.5 + 12, 6)
		r.size = Vector2(largura * 0.5 - 12, 2)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(r)
	var d := ColorRect.new()
	d.color = OURO_CLARO
	d.size = Vector2(9, 9)
	d.pivot_offset = Vector2(4.5, 4.5)
	d.rotation = PI / 4
	d.position = Vector2(largura * 0.5 - 4.5, 2.5)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(d)
	return c


static func botao(texto: String, primario := false, tamanho := 18) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_override("font", fonte(F_FORTE, 3))
	b.add_theme_font_size_override("font_size", tamanho)
	b.custom_minimum_size = Vector2(0, 52)
	var base := Color(OURO, 0.92) if primario else Color(1, 1, 1, 0.04)
	var borda := OURO if primario else Color(1, 1, 1, 0.18)
	var n := caixa(base, borda, 1, 3, 14)
	var h := caixa(OURO_CLARO if primario else Color(OURO, 0.16), OURO_CLARO if primario else OURO, 1, 3, 14)
	var p := caixa(OURO.darkened(0.2) if primario else Color(OURO, 0.28), OURO, 1, 3, 14)
	var d := caixa(Color(1, 1, 1, 0.03), Color(1, 1, 1, 0.08), 1, 3, 14)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", p)
	b.add_theme_stylebox_override("focus", caixa(Color(0, 0, 0, 0), OURO_CLARO, 1, 3, 14))
	b.add_theme_stylebox_override("disabled", d)
	var cor_texto := Color("#16120a") if primario else TEXTO
	b.add_theme_color_override("font_color", cor_texto)
	b.add_theme_color_override("font_hover_color", Color("#16120a") if primario else OURO_CLARO)
	b.add_theme_color_override("font_pressed_color", Color("#16120a") if primario else OURO_CLARO)
	b.add_theme_color_override("font_focus_color", cor_texto)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.25))
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			Som.ui("mover"))
	b.pressed.connect(func() -> void: Som.ui("ok"))
	return b


## Tema dos controles dentro dos painéis (campos, sliders, caixas de seleção).
static func tema() -> Theme:
	if _tema:
		return _tema
	var t := Theme.new()
	t.default_font = fonte(F_MEDIA)
	t.default_font_size = 17
	var campo := caixa(Color(0, 0, 0, 0.35), Color(1, 1, 1, 0.16), 1, 3, 10)
	var campo_foco := caixa(Color(0, 0, 0, 0.45), OURO, 1, 3, 10)
	for tipo in ["LineEdit", "SpinBox"]:
		t.set_stylebox("normal", tipo, campo)
		t.set_stylebox("focus", tipo, campo_foco)
	t.set_color("font_color", "LineEdit", TEXTO)
	t.set_color("caret_color", "LineEdit", OURO_CLARO)
	t.set_color("selection_color", "LineEdit", Color(OURO, 0.35))
	t.set_color("font_placeholder_color", "LineEdit", Color(1, 1, 1, 0.3))
	t.set_color("font_color", "Label", TEXTO)
	# slider
	var trilho := caixa(Color(1, 1, 1, 0.12), Color(0, 0, 0, 0), 0, 2)
	trilho.content_margin_top = 3
	trilho.content_margin_bottom = 3
	var cheio := caixa(OURO, Color(0, 0, 0, 0), 0, 2)
	cheio.content_margin_top = 3
	cheio.content_margin_bottom = 3
	t.set_stylebox("slider", "HSlider", trilho)
	t.set_stylebox("grabber_area", "HSlider", cheio)
	t.set_stylebox("grabber_area_highlight", "HSlider", cheio)
	var pega := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, OURO_CLARO)
	g.set_color(1, OURO_CLARO)
	pega.gradient = g
	pega.width = 16
	pega.height = 16
	pega.fill = GradientTexture2D.FILL_RADIAL
	pega.fill_from = Vector2(0.5, 0.5)
	pega.fill_to = Vector2(1.0, 0.5)
	g.set_offset(1, 0.98)
	g.add_point(1.0, Color(OURO_CLARO, 0.0))
	t.set_icon("grabber", "HSlider", pega)
	t.set_icon("grabber_highlight", "HSlider", pega)
	# botões de seleção
	for tipo in ["CheckButton", "CheckBox", "OptionButton"]:
		t.set_color("font_color", tipo, TEXTO)
		t.set_color("font_hover_color", tipo, OURO_CLARO)
		t.set_color("font_pressed_color", tipo, OURO_CLARO)
		t.set_color("font_focus_color", tipo, TEXTO)
	t.set_stylebox("normal", "OptionButton", campo)
	t.set_stylebox("hover", "OptionButton", campo_foco)
	t.set_stylebox("pressed", "OptionButton", campo_foco)
	t.set_stylebox("focus", "OptionButton", campo_foco)
	var vazio := StyleBoxEmpty.new()
	for tipo in ["CheckButton", "CheckBox"]:
		for estado in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			t.set_stylebox(estado, tipo, vazio)
	var popup := caixa(Color(0.05, 0.06, 0.09, 0.98), LINHA, 1, 3, 6)
	t.set_stylebox("panel", "PopupMenu", popup)
	t.set_stylebox("hover", "PopupMenu", caixa(Color(OURO, 0.2), Color(0, 0, 0, 0), 0, 2))
	t.set_color("font_color", "PopupMenu", TEXTO)
	t.set_color("font_hover_color", "PopupMenu", OURO_CLARO)
	var sb := caixa(Color(1, 1, 1, 0.06), Color(0, 0, 0, 0), 0, 3)
	t.set_stylebox("scroll", "VScrollBar", sb)
	t.set_stylebox("grabber", "VScrollBar", caixa(Color(OURO, 0.5), Color(0, 0, 0, 0), 0, 3))
	_tema = t
	return t


## Botõezinhos de valor (ex.: moedas 500 / 1000 / 2500...). Chama ao_escolher(valor).
static func fichas(valores: Array, rotulos: Array, ao_escolher: Callable) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	var grupo := ButtonGroup.new()
	for i in valores.size():
		var b := Button.new()
		b.text = rotulos[i]
		b.toggle_mode = true
		b.button_group = grupo
		b.custom_minimum_size = Vector2(78, 40)
		b.add_theme_font_override("font", fonte(F_FORTE, 1))
		b.add_theme_font_size_override("font_size", 15)
		b.add_theme_stylebox_override("normal", caixa(Color(1, 1, 1, 0.04), Color(1, 1, 1, 0.16), 1, 3, 8))
		b.add_theme_stylebox_override("hover", caixa(Color(OURO, 0.14), OURO, 1, 3, 8))
		b.add_theme_stylebox_override("pressed", caixa(Color(OURO, 0.85), OURO_CLARO, 1, 3, 8))
		b.add_theme_stylebox_override("hover_pressed", caixa(Color(OURO, 0.95), OURO_CLARO, 1, 3, 8))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.add_theme_color_override("font_color", TEXTO)
		b.add_theme_color_override("font_pressed_color", Color("#16120a"))
		b.add_theme_color_override("font_hover_pressed_color", Color("#16120a"))
		b.add_theme_color_override("font_hover_color", OURO_CLARO)
		var v = valores[i]
		b.pressed.connect(func() -> void:
			Som.ui("mover")
			ao_escolher.call(v))
		b.set_meta("valor", v)
		hb.add_child(b)
	return hb


static func marcar_ficha(hb: HBoxContainer, valor) -> void:
	for b in hb.get_children():
		(b as Button).set_pressed_no_signal(b.get_meta("valor") == valor)


static func secao(texto: String) -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	vb.add_child(rotulo(texto.to_upper(), 14, F_FORTE, OURO, 4))
	var linha := ColorRect.new()
	linha.color = Color(1, 1, 1, 0.08)
	linha.custom_minimum_size = Vector2(0, 1)
	vb.add_child(linha)
	return vb
