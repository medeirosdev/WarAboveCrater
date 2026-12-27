# War Above Crater

Simulador de batalhas **voxel** feito em **Godot 4.8**, com **PvP em rede local**.

Antes de os exploradores descerem na cratera, a superfície congelada é disputada a ferro e magia. Cada comandante recebe um punhado de moedas, contrata o seu exército e o posiciona em segredo na sua metade do campo. Depois, as tropas se chocam, e cada golpe arranca blocos dos soldados até eles se **despedaçarem em voxels**. A qualquer momento você pode **assumir um soldado em primeira pessoa** e lutar no meio da batalha.

Mesmo universo e mesma tecnologia voxel de [Beneath the Crater](https://github.com/medeirosdev/BeneathTheCrater).

![Menu](capturas/menu.png)

## Destaques

- **Contrate com moedas:** 11 tropas, do Goblin Catador (◆ 6) ao Golem de Meteorito (◆ 130).
- **PvP local personalizado:** o anfitrião define quantas moedas cada comandante recebe (500, 1.000, 2.500, 5.000 ou qualquer valor).
- **Destruição voxel:** golpes abrem buracos nos corpos e soltam lascas. Ao morrer, a criatura se desmonta, explode, desmorona ou se desintegra em bloquinhos.
- **Primeira pessoa:** aperte **F** sobre um soldado seu e jogue com ele (WASD, mouse e clique). Cada jogador pode assumir o seu.
- **Simulação determinística:** só inteiros, gerador aleatório próprio e lockstep. A rede troca só os comandos, nunca a posição das tropas.
- **Batalha de verdade no menu:** o fundo do menu é uma luta IA contra IA, com câmera cinematográfica.

| Preparação | Batalha |
|---|---|
| ![Preparação](capturas/preparacao.png) | ![Batalha](capturas/batalha.png) |
| **Golpes e destruição** | **Resultado** |
| ![Batalha de perto](capturas/batalha_perto.png) | ![Resultado](capturas/resultado.png) |

## Como jogar

Precisa do **Godot 4.8** (a versão normal serve; o projeto não usa C#).

```bash
./jogar.sh          # Linux/macOS  (Windows: jogar.bat)
```

Na primeira vez, o script importa os recursos (`godot --headless --path . --import`). Para forçar a importação de novo, use `./jogar.sh --reimportar`.

### Batalha livre (sozinho)
No menu, abra **Batalha livre**, escolha as moedas de cada exército (ou ∞) e clique em **Montar exércitos**. Monte os dois lados (**Tab** troca de lado, **Espelhar exército** copia a sua tropa para o outro lado) e aperte **Lutar!**

### Batalha em rede (PvP local)
De 2 a 4 comandantes na mesma rede.

1. **Quem hospeda:** abra **Batalha em rede**, digite seu nome, escolha as **moedas de cada comandante** e clique em **Criar sala**. O painel mostra o seu IP.
2. **Quem entra:** abra **Batalha em rede**. A sala aparece sozinha em *Salas na rede local*; clique nela ou digite o IP e clique em **Entrar**.
3. O anfitrião pode trocar os times e mudar as moedas. Quando houver alguém em cada exército, ele clica em **Começar**.
4. Cada um contrata e posiciona as tropas **sem ver o adversário** (a metade dele fica coberta) e aperta **Pronto**.
5. Quando todos estão prontos, a batalha começa ao mesmo tempo em todas as máquinas.

Portas: **UDP 24690** (jogo) e **UDP 24691** (descoberta de salas). Se a sala não aparecer ou não conectar, libere essas portas no firewall.

**Testar na mesma máquina:** abra o jogo duas vezes (`./jogar.sh` em dois terminais). Crie a sala numa janela e, na outra, entre pelo IP `127.0.0.1`.

## Controles

### Preparação
| Ação | Comando |
|---|---|
| Contratar | clique esquerdo (arraste para usar como pincel) |
| Dispensar | botão direito (arraste para apagar) |
| Escolher tropa | cartas embaixo, ou 1-9, 0, - |
| Formação (1, 5, 10, 20) | G |
| Trocar de lado (batalha livre) | Tab |
| Pronto / Lutar | Espaço |
| Câmera | WASD, Q/E gira, roda aproxima, botão do meio gira |

### Batalha
| Ação | Comando |
|---|---|
| Assumir soldado em 1ª pessoa | F (o que está sob o cursor) |
| Seguir uma unidade | clique |
| Câmera | WASD, Q/E, roda, botão direito ou do meio gira |
| Velocidade (só na batalha livre) | - / + |
| Pausa (só na batalha livre) | P |
| Mostrar/esconder os anéis | H |
| Menu | Esc |

### Primeira pessoa
| Ação | Comando |
|---|---|
| Andar | WASD |
| Mirar | mouse |
| Atacar | clique esquerdo |
| Voltar para a câmera livre | F ou Esc |

Um soldado controlado por jogador causa **60% a mais de dano** e anda um pouco mais rápido.

## Tropas

| Tropa | ◆ | Vida | Dano | Estilo |
|---|---:|---:|---:|---|
| Goblin Catador | 6 | 55 | 9 | barato e rápido, vem em bando |
| Explorador | 12 | 110 | 15 | equilibrado |
| Cão-de-Geada | 16 | 75 | 12 | muito rápido, deixa lento |
| Vigia Congelado | 20 | 170 | 13 | lança longa, armadura alta |
| Carregador de Corrente | 25 | 160 | 24 | golpe em área |
| Aranha de Cristal | 30 | 150 | 17 | rápida e resistente |
| Goblin Xamã | 22 | 50 | 11 | orbes de longe (12 m) |
| Mago de Gelo | 38 | 65 | 18 | projéteis que deixam lento (15 m) |
| Acólito do Meteoro | 50 | 80 | 22 | meteoros que explodem em área |
| Golem de Gelo | 95 | 900 | 40 | gigante, esmaga e congela em área |
| Golem de Meteorito | 130 | 1100 | 55 | gigante, arremessa tropas |

Os números ficam em [`scripts/simulacao/tipos_unidade.gd`](scripts/simulacao/tipos_unidade.gd). O lobby recusa quem tiver dados de balanceamento diferentes dos do anfitrião, porque qualquer diferença dessincronizaria a partida.

## Como funciona

```
Menu ──► Sala (anfitrião define as moedas) ──► Preparação (contratar e posicionar)
                                                   │ exércitos validados pelo anfitrião
                                                   ▼
                     Resultado ◄── Batalha em lockstep (20 ticks/s)
```

- **[`BatalhaSim`](scripts/simulacao/batalha_sim.gd):** a simulação inteira em inteiros (mm, ângulos de 4096 passos, ticks). Cuida da IA, dos golpes, dos projéteis, do dano em área, do empurrão por massa, da separação por grade espacial e dos comandos de primeira pessoa.
- **[`Fixo`](scripts/nucleo/fixo.gd) e [`Prng`](scripts/nucleo/prng.gd):** seno, arco-tangente e raiz em inteiros, com tabelas geradas fora do Godot, e um xorshift32. O resultado é igual em qualquer CPU e sistema.
- **[`Lockstep`](scripts/rede/lockstep.gd):** o comando do jogador vale 3 ticks no futuro, e a simulação só avança quando chegam os comandos de todos. A cada 20 ticks, as máquinas comparam o hash do estado.
- **[`Rede`](scripts/rede/rede.gd):** ENet, lobby, descoberta por broadcast UDP e validação dos exércitos (custo e zona) pelo anfitrião.
- **[`VisualBatalha`](scripts/batalha/visual_batalha.gd):** só **lê** a simulação. Desenha os `RigVoxel`, os anéis de time, os buracos dos golpes, as lascas, os projéteis e as explosões.
- **Voxel:** [`VoxelBuilder`](scripts/voxel/voxel_builder.gd), [`RigVoxel`](scripts/voxel/rig_voxel.gd) e as criaturas vêm do Beneath the Crater. O terreno usa um mesher próprio com shader de pixel-art ([`terreno.gdshader`](assets/shaders/terreno.gdshader)).

## Testes

```bash
# Determinismo + desempenho da simulação (sem gráficos)
godot --headless --path . --script tools/teste_sim.gd -- --unidades=300

# Batalha livre automática (monta, luta, assume um soldado, salva capturas)
godot --path . res://scenes/batalha/batalha.tscn -- --auto=sandbox --captura=/tmp/sb.png

# PvP automático com duas instâncias na mesma máquina
godot --path . -- --pvp=host --auto=pvp --moedas=500 &
godot --path . -- --pvp=entrar --auto=pvp
# as duas imprimem RESULTADO_PVP com o mesmo tick e o mesmo hash
```

Medido numa RTX 3050 Laptop: a simulação leva cerca de 3 ms por tick com 300 unidades e cerca de 12 ms com 800. No teste PvP com duas instâncias, as duas terminaram no mesmo tick e com o mesmo hash, sem nenhuma dessincronia.

## Estrutura

| Pasta | Conteúdo |
|---|---|
| `scenes/menu/` | menu principal (batalha ao fundo, painéis de batalha livre, rede e opções) |
| `scenes/batalha/` | preparação, batalha, primeira pessoa e resultado |
| `scripts/simulacao/` | simulação determinística, tropas e regras de posicionamento |
| `scripts/rede/` | lobby LAN e lockstep |
| `scripts/batalha/` | cenário (terreno, pinheiros, ruínas, clima) e camada visual |
| `scripts/voxel/` | construtor voxel, rig animado e criaturas |
| `scripts/ui/` | estilo, painel de preparação, HUD e retratos das tropas |
| `assets/` | shaders, fontes e sons |
| `tools/` | testes e medições |

O planejamento completo está em [`PLANEJAMENTO.md`](PLANEJAMENTO.md).

## Créditos

- Modelos, animação e sons das criaturas: [Beneath the Crater](https://github.com/medeirosdev/BeneathTheCrater), do mesmo autor.
- Fontes: [EB Garamond](assets/fonts/LICENCA_EBGaramond.txt) e [Inter](assets/fonts/LICENCA_Inter.txt), ambas com licença SIL Open Font License.
