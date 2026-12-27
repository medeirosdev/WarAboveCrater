# War Above Crater: planejamento

> Simulador de batalhas em voxel feito em **Godot 4.8** (GDScript, Forward+).
> Nome: **War Above Crater** (par de *Beneath the Crater*).

Cada jogador monta o seu exército num campo de batalha, posiciona as tropas e aperta **Lutar**. O modo principal é **PvP em rede local (LAN)**: dois jogadores (depois até 4, 2v2), cada um do seu lado do campo. O sandbox solo usa o mesmo motor. Centenas (e depois milhares) de soldados voxel se chocam, e cada golpe arranca blocos e espalha lascas. Quem estiver de pé no fim ganha.

Cada comandante **contrata as tropas com moedas** e, durante a batalha, pode **assumir um soldado em primeira pessoa**. No PvP, o anfitrião define quantas moedas cada um recebe.

O jogo reaproveita a tecnologia e o universo de [BeneathTheCrater](https://github.com/medeirosdev/BeneathTheCrater): o `VoxelBuilder`, o `RigVoxel`, as criaturas e o visual de diorama.

---

## 1. Referências visuais

### Gênero (o que queremos de cada uma)

| Cores chapadas e leitura clara | Escala massiva | Formações e cavalaria |
|---|---|---|
| ![](referencias/genero/ref_low_poly_cores.png) | ![](referencias/genero/ref_escala_massiva.png) | ![](referencias/genero/ref_formacoes_cavalaria.png) |
| Dois times de cores fortes, com anel no chão sob cada unidade. Dá para entender a batalha numa olhada. | Milhares de soldados, chuva e um choque de linhas. A sensação de "mar de gente" é a meta da fase 3. | Blocos de infantaria e cavalaria, linha divisória no campo, controle de velocidade (1.0x). É a interface de preparação que queremos. |

Essas imagens servem só como referência de **gênero e sensação**. Personagens, arte, nomes e regras são nossos.

### BeneathTheCrater (estilo e personagens)

| Bestiário (criaturas articuladas) | Diorama (luz e materiais) |
|---|---|
| ![](referencias/beneath_the_crater/bestiario.png) | ![](referencias/beneath_the_crater/vitrine_geral.png) |
| **Explorador** | **Arsenal de itens** |
| ![](referencias/beneath_the_crater/explorador_frente.png) | ![](referencias/beneath_the_crater/arsenal.png) |
| **Clima: nevasca** | **Clima: chuva de brasas** |
| ![](referencias/beneath_the_crater/evento_nevasca.png) | ![](referencias/beneath_the_crater/evento_brasas.png) |

**Direção de arte:** voxel com AO por vértice, emissão forte (olhos, cristais, brasas) e um campo de batalha mais claro e aberto que a dungeon, mas com o mesmo céu frio da era glacial. Os anéis coloridos no chão (do bestiário) viram o marcador de time.

---

## 2. Premissa (ligada ao universo da Cratera)

Antes de os exploradores descerem, a superfície congelada é disputada. Os sobreviventes da cratera, as tribos goblin, os golens despertados pelo meteoro e os acólitos que adoram o impacto lutam por combustível, cristais e pela entrada dos selos.

O jogo **não precisa de história** para funcionar (é um sandbox), mas o universo dá facções com personalidade e reaproveita as criaturas prontas. Um modo campanha pode contar essa guerra mais tarde.

---

## 3. Pilares

1. **Escala:** começar com 200 unidades estáveis a 60 FPS e chegar a 2.000 ou mais.
2. **Voxel destrutível:** os golpes arrancam voxels das unidades (buracos no corpo e lascas voando), e as unidades se despedaçam em bloquinhos ao morrer, como no Beneath the Crater: desmontar, explodir, desmoronar ou desintegrar. Com muitas mortes juntas, cada uma solta menos blocos. Depois, o terreno também quebra.
3. **Sandbox primeiro:** colocar unidades, apertar Lutar e assistir. Campanha e desafios vêm depois.
4. **Leitura clara:** cor de time forte, anel no chão e silhuetas distintas por classe.
5. **Câmera de espectador:** livre, cinematográfica, seguir uma unidade, câmera lenta.
6. **Moedas:** todo exército é contratado com moedas. No PvP o valor é **personalizado**: o anfitrião escolhe antes de começar (500, 1.000, 2.500, 5.000 ou qualquer número). Na batalha livre pode ser ilimitado.
7. **Primeira pessoa:** cada jogador pode assumir um soldado do próprio exército (F) e lutar com WASD, mouse e clique. Esse soldado causa 60% a mais de dano. Os comandos dele passam pelo lockstep como qualquer outro.
8. **PvP LAN desde o dia 1:** toda a simulação é **determinística**, roda em passo fixo e só recebe *comandos*. A rede troca comandos, não posições. Nenhum sistema entra no jogo se quebrar o determinismo.

---

## 4. Loop de jogo

```
Escolher mapa ─► Montar exército A e B (pincel, formações, orçamento)
      ▲                         │
      │                         ▼
  Resultado ◄──── Batalha (simulação + câmera livre + câmera lenta)
 (estatísticas,
  replay)
```

### Modos
| Modo | Descrição | Fase |
|---|---|---|
| **Versus LAN (1v1)** | **Modo principal.** Mesmo orçamento, preparação simultânea com tempo limite, cada um vê só o seu lado (névoa sobre a metade do outro), revelação e batalha. | 1 |
| **Sandbox** | Sem limite. Coloca o que quiser de cada lado. Usa o mesmo motor (é uma "partida" local de 1 jogador). | 1 |
| **Versus LAN 2v2** | Quatro jogadores, dois por time, cada um com metade do orçamento do time. | 2 |
| **Batalha ao vivo** | Durante a batalha, cada jogador tem pontos de comando: dar ordens a grupos (avançar, segurar, recuar, focar alvo) e soltar reforços na sua borda. | 2 |
| **Desafio** | O inimigo vem pronto; você tem um orçamento de moedas para vencer. | 3 |
| **Campanha** | Sequência de desafios no mapa da superfície congelada, com a história. | 4 |
| **Comandante** | Você controla um herói em 3ª pessoa no meio da batalha (reaproveita o controle do Explorador). Em PvP, cada lado tem o seu herói. | 4 |

---

## 5. Unidades e facções

Cada unidade tem: vida, armadura, dano, alcance, velocidade, massa (empurrão), moral e custo. Os dados ficam em `Resource` (`.tres`) para balancear sem mexer no código.

### Facções iniciais

| Facção | Origem em BeneathTheCrater | Estilo de jogo |
|---|---|---|
| **Sobreviventes da Cratera** | Explorador, Mercador, armas do arsenal | Equilibrada: infantaria, arqueiros, escudos (broquel, redondo, pavês) |
| **Tribos Goblin** | Goblin Catador, Goblin Xamã | Muitos e baratos; xamãs curam e dão fúria |
| **Golens do Meteoro** | Golem de Meteorito, Golem de Gelo, Sentinela Selada | Poucos, lentos, enormes; empurram linhas inteiras |
| **Acólitos do Meteoro** | Acólito do Meteoro, Olho do Abismo, Eco Perdido | Magia em área, unidades frágeis e caras |
| **Bestas da Geada** | Cão-de-Geada, Aranha de Cristal, Rastejador de Gelo | Rápidas, flanqueiam, deixam o alvo lento |

### Classes genéricas (iguais para todas as facções, mudando o modelo)
- **Infantaria** (espada, machado, lança), **escudeiro** (parede de escudos), **arqueiro/besteiro**, **cavalaria** (montarias voxel novas), **mago/suporte**, **gigante** (golem, chefe), **cerco** (catapulta, aríete), na fase 3.

### Primeiro conjunto (MVP)
Só os **Sobreviventes** contra os **Goblins**: guerreiro, escudeiro, arqueiro e goblin catador. Isso basta para testar choque de linhas, alcance e moral.

---

## 6. Simulação de batalha

### IA de unidade (máquina de estados simples)
`Parado → Avançar → Engajar → Atacar → Recuar (moral baixa) → Morto`

- **Alvo:** o inimigo mais próximo, com pesos por classe (arqueiro prefere alvo parado, cavalaria procura flanco).
- **Movimento:** *flow field* por time em direção ao inimigo, com separação local (boids) para não se atravessarem. Nada de `NavigationAgent3D` por unidade, que não escala.
- **Combate:** golpe com tempo de preparo (do `RigVoxel.tempo_ate_impacto`), dano, empurrão por massa e quebra de postura.
- **Moral:** cai quando aliados morrem perto ou com flanco e sobe perto de heróis e estandartes. Abaixo de 20%, a unidade foge.
- **Projéteis:** flechas com balística simples e *friendly fire* opcional.

### Simulação separada da renderização
- A simulação roda em `_physics_process` sobre **arrays tipados** (`PackedVector3Array`, `PackedFloat32Array`), não sobre um nó por soldado.
- Uma **grade espacial (spatial hash)** responde "quem está perto de mim" em O(1).
- Passo fixo (**20 ticks/s**) e semente fixa: a mesma batalha com os mesmos comandos dá o mesmo resultado, bit a bit, em Windows e em Linux. É a base do PvP (seção 7) e do **replay**.
- **Matemática em ponto fixo:** posição, vida e dano são `int` (1 unidade = 1/1000 de metro). `float` do GDScript é `double` e pode divergir entre CPUs e sistemas em `sin`, `sqrt` e na ordem das operações. Raiz quadrada e trigonometria vêm de tabelas e funções inteiras próprias (`scripts/simulacao/fixo.gd`).
- **Aleatório próprio:** um PRNG próprio (xorshift ou PCG) com a seed da partida. Nada de `randf()`, `randi()` ou `RandomNumberGenerator` dentro da simulação.
- **Ordem estável:** as unidades são processadas sempre pela ordem do id. Nada de iterar `Dictionary` ou resultados de física dentro da simulação.
- **Física do Godot fica fora:** `PhysicsServer`, `RayCast3D` e `Area3D` não decidem nada na batalha. Colisão e alcance saem da grade espacial em inteiros.
- **A renderização só lê:** ela interpola entre os dois últimos ticks para ficar suave a 60+ FPS. Animação, lascas, partículas, câmera e sons são cosméticos e podem usar `float` e `randf()` à vontade, porque não voltam para a simulação.

---

## 7. Rede: PvP LAN com lockstep determinístico

### Por que lockstep
Mandar a posição de 2.000 unidades 20 vezes por segundo pesa demais. No **lockstep**, cada máquina roda a mesma simulação, e a rede só carrega **comandos dos jogadores** (poucos bytes por tick). É o modelo dos RTS clássicos.

### Fluxo da partida
```
Lobby (hospedar / entrar por IP, descoberta automática na LAN)
  └─► Escolha de mapa, facção e orçamento (o anfitrião define; todos confirmam)
       └─► Preparação simultânea (ex.: 90 s): cada um coloca tropas só na sua metade
            └─► Envio do exército (lista de unidades + posições em inteiros) e hash dele
                 └─► Revelação: todos recebem os exércitos e conferem o hash
                      └─► Batalha em lockstep (comandos ao vivo, se o modo tiver)
                           └─► Resultado + replay salvo (seed + exércitos + comandos)
```

### Detalhes
- **Transporte:** `ENetMultiplayerPeer` (UDP, porta configurável, padrão **24690**, diferente da 24680 do BTC) com canal confiável e ordenado para os comandos. Reaproveita a base de `scripts/rede/rede.gd`.
- **Descoberta na LAN:** broadcast UDP (`PacketPeerUDP`) anunciando as partidas abertas, para ninguém precisar digitar IP. Digitar o IP continua como alternativa.
- **Topologia:** anfitrião e clientes. O anfitrião é o relógio da partida e retransmite os comandos, mas **não tem autoridade sobre o estado**: todos simulam.
- **Atraso de entrada:** um comando dado no tick N é executado no tick N+3 (cerca de 150 ms a 20 ticks/s), tempo de sobra na LAN. Se faltarem os comandos de um tick, todos esperam ("aguardando jogador…").
- **Checagem de dessincronia:** a cada 20 ticks, cada máquina manda um **hash do estado** (posições, vida, PRNG). Se divergir, a partida pausa, salva um *dump* dos dois estados e mostra "dessincronia no tick N". Isso é a principal ferramenta de depuração.
- **Comandos** (structs pequenos, serializados com `var_to_bytes` ou manualmente):
  - preparação: `COLOCAR(tipo, x, z, formação)`, `REMOVER(id)`, `PRONTO`
  - batalha: `ORDEM(grupo, tipo, alvo_x, alvo_z)`, `REFORCO(tipo, borda)`, `RENDER`, `PAUSA_VOTO`
- **Velocidade da batalha:** em PvP fica em 1x (ou 2x só se todos votarem). A câmera lenta é **só visual** no replay.
- **Sem trapaça de visão:** na preparação, cada cliente só recebe o exército do outro depois que os dois confirmam (compromisso por hash e depois revelação).
- **Queda de conexão:** o jogador tem 30 s para voltar. Ao reconectar, ele recebe a seed e todos os comandos desde o tick 0 e re-simula em velocidade máxima até alcançar os outros.
- **Versão:** o lobby recusa clientes com outra versão do jogo ou dos dados de unidade (hash dos `.tres`), porque qualquer diferença de balanceamento causa dessincronia.

### Teste
- `--auto-pvp`: abre duas instâncias na mesma máquina (anfitrião e cliente), joga uma partida com bots e compara os hashes. Isso roda em toda mudança na simulação.
- Teste cruzado obrigatório antes de cada versão: **Windows contra Linux** na mesma partida.
- Um teste de unidade de determinismo: a mesma seed e os mesmos comandos rodados duas vezes têm que dar o mesmo hash no tick 2.000.

---

## 8. Desempenho: o desafio técnico principal

O `RigVoxel` atual cria um `Node3D` por parte do corpo. Isso funciona para 20 criaturas numa sala, não para 2.000 soldados. Plano por níveis de detalhe:

| Distância | Representação | Como |
|---|---|---|
| Perto (até 40 unidades) | `RigVoxel` completo, com lascas e morte em voxels | código atual |
| Médio | **MultiMesh por parte do corpo** (tronco, cabeça, braços, pernas) por tipo de unidade | transform de cada parte calculado na simulação |
| Longe | **MultiMesh de malha única** com animação no vertex shader (balanço, passo) | `INSTANCE_CUSTOM` guarda fase e estado |
| Muito longe | impostores/billboards | opcional |

Metas de FPS (máquina média, 1080p):
- Fase 1: **200** unidades a 60 FPS
- Fase 2: **1.000** a 60 FPS
- Fase 3: **3.000** a 30-60 FPS. Se o GDScript não der conta, a simulação vai para **GDExtension (C++)**, mantendo a mesma interface e a matemática em inteiros (C++ com inteiros continua determinístico). **Compute shader está descartado para a simulação**, porque GPUs diferentes dão resultados diferentes e isso quebraria o PvP. A GPU só anima e desenha.

Medir desde o primeiro dia: um cenário fixo de benchmark (`--bench=1000`) que imprime FPS médio e tempo de simulação. Em PvP, o tick tem que caber em **menos de 25 ms na máquina mais fraca da partida**, porque a mais lenta dita o ritmo de todas.

---

## 9. Mapas e terreno

- Terreno voxel em **chunks** (16×16×16), gerado por seed: planícies de neve, colinas, rio congelado, ruínas da cratera.
- Biomas reaproveitados: Anel da Escarcha, Floresta Pálida, Minas de Brasa, Jardim de Sal e Cristal.
- **Clima** do shader `clima_tela.gdshader`: nevasca (reduz alcance de visão e de flechas), chuva (deixa lento), brasas (dano em todos), névoa.
- Fase 3: **terreno destrutível** (catapultas abrem crateras, gelo fino quebra sob golens). O terreno que importa para a simulação (altura, se dá para passar) também fica em inteiros e entra no hash; os voxels que voam são só visuais.
- Mapas de PvP são **espelhados** (ou simétricos por rotação), para nenhum lado sair na frente.
- Altura importa: arqueiros no alto ganham alcance, e a carga morro abaixo dá mais dano.

---

## 10. Interface e controles

### Preparação
| Ação | Controle |
|---|---|
| Escolher unidade | barra inferior com os ícones (render voxel do modelo) |
| Colocar | clique (uma) / arrastar (pincel em formação retangular) |
| Apagar | botão direito |
| Trocar time | Tab |
| Formação | 1 linha, 2 bloco, 3 cunha, 4 círculo |
| Pronto / Lutar | Espaço (no PvP, marca "pronto"; a batalha começa quando todos estão prontos) |
| Orçamento | contador no topo; no PvP, também o tempo restante da preparação |

### Batalha
| Ação | Controle |
|---|---|
| Câmera livre | WASD + mouse, Q/E sobe/desce, roda = velocidade |
| Velocidade | 0.25x / 0.5x / 1x / 2x / 4x (como na referência) |
| Seguir unidade | clique numa unidade |
| Câmera cinematográfica | C (corta entre pontos de ação) |
| Pausar | P (no PvP, pede pausa: precisa do voto de todos) |
| Ordens (modo ao vivo) | selecionar um grupo com arrasto, depois clique direito = mover, Shift+clique = segurar posição, R = recuar |
| Chat rápido | Enter |

### HUD
Barra de forças (azul contra vermelho), contagem de vivos, tempo e, no fim, estatísticas: abates por classe, a unidade MVP e um gráfico de forças pelo tempo.

---

## 11. Arquitetura do projeto Godot

```
WarGame/
├── project.godot
├── PLANEJAMENTO.md
├── referencias/            # imagens de inspiração (.gdignore)
├── assets/
│   ├── shaders/            # copiados do BTC + unidade_multimesh.gdshader
│   └── audio/              # sons sintetizados (reaproveitar tools/gerar_sons.py)
├── scripts/
│   ├── voxel/              # VoxelBuilder, RigVoxel, criaturas (portados do BTC)
│   ├── unidades/           # TipoUnidade (Resource), dados/*.tres
│   ├── simulacao/          # Batalha, GradeEspacial, CampoFluxo, IA, Projeteis
│   │                       #   fixo.gd (ponto fixo), prng.gd, hash_estado.gd
│   ├── rede/               # Lobby, DescobertaLAN, Lockstep, Comandos, Replay
│   ├── render/             # RenderExercito (MultiMesh + LOD)
│   ├── terreno/            # chunks voxel, gerador por seed
│   ├── camera/             # câmera livre e cinematográfica
│   └── ui/                 # preparação, HUD, resultado
├── scenes/
│   ├── menu/
│   ├── batalha/
│   └── vitrine/            # vitrine de unidades (como o bestiário)
└── tools/                  # benchmark, capturas automáticas
```

### Reaproveitamento do BeneathTheCrater
| Do BTC | Uso no WarGame | Ajuste |
|---|---|---|
| `scripts/voxel/voxel_builder.gd` | modelos de todas as unidades | gerar também uma malha por parte para o MultiMesh |
| `scripts/voxel/rig_voxel.gd` | LOD perto, animações e mortes | separar o cálculo de pose para ele rodar sem nós |
| `criaturas.gd`, `criaturas_camadas.gd` | facções Goblin, Golem, Acólito, Bestas | pintar com cor de time (`definir_tinta`) |
| `modelos_itens.gd`, `golpes_armas.gd` | armas das unidades | — |
| `lascas.gd` | voxels arrancados nos golpes | pool de partículas compartilhado |
| `clima_tela.gdshader`, `agua.gdshader` | clima e rios | — |
| `scripts/rede/` | lobby e conexão do PvP LAN | trocar o modelo do BTC (o anfitrião manda o estado) por lockstep de comandos (seção 7) |
| `tools/gerar_sons.py` | sons de batalha | novos: choque de escudos, multidão, trombeta |

**Decisão a tomar:** copiar os scripts (os projetos evoluem separados) ou criar um addon compartilhado `addons/voxel_core/` usado pelos dois. A recomendação é **copiar agora** e extrair o addon quando a API estabilizar.

---

## 12. Roteiro

### Fase 0: fundação (1-2 semanas)
- [ ] Projeto Godot 4.8, estrutura de pastas, `jogar.sh` / `jogar.bat`
- [ ] Portar `VoxelBuilder` + `RigVoxel` + 4 modelos (explorador, goblin, escudeiro, arqueiro)
- [ ] Terreno plano com neve e câmera livre
- [ ] **Núcleo determinístico:** `fixo.gd`, `prng.gd`, laço de ticks fixos, `hash_estado.gd` e o teste "mesma seed, mesmo hash"
- [ ] **Esqueleto de rede:** lobby com hospedar/entrar, descoberta LAN e troca de comandos vazios em lockstep entre duas instâncias

### Fase 1: MVP jogável (2-3 semanas)
- [ ] Colocar unidades com o pincel, dois times com cor e anel
- [ ] Simulação: grade espacial, alvo mais próximo, andar, atacar, morrer
- [ ] Arqueiros com flechas
- [ ] Morte em voxels e lascas
- [ ] HUD de forças e tela de vitória
- [ ] **PvP 1v1 LAN:** preparação simultânea com orçamento e tempo, compromisso por hash, revelação, batalha em lockstep, checagem de dessincronia
- [ ] `--auto-pvp` e o primeiro teste Windows contra Linux
- [ ] Benchmark: **200 unidades a 60 FPS**, tick abaixo de 25 ms

### Fase 2: batalha de verdade (1 mês)
- [ ] Render por MultiMesh + LOD, meta de **1.000 unidades**
- [ ] Flow field, formações, moral e fuga
- [ ] Cavalaria (montaria voxel nova), escudeiros com parede de escudos
- [ ] 3 facções completas, modo Desafio com orçamento
- [ ] Velocidade da simulação, câmera lenta, seguir unidade
- [ ] Sons
- [ ] PvP: **2v2**, ordens ao vivo e reforços, reconexão por re-simulação, replay salvo

### Fase 3: escala e destruição (1-2 meses)
- [ ] Terreno em chunks gerado por seed, relevo e biomas
- [ ] Clima que afeta a batalha
- [ ] Cerco e terreno destrutível
- [ ] Simulação em GDExtension ou compute, meta de **3.000+ unidades**
- [ ] Visualizador de replays com câmera livre e câmera lenta

### Fase 4: conteúdo
- [ ] Campanha na superfície congelada
- [ ] Modo Comandante (herói em 3ª pessoa)
- [ ] Editor de unidades (montar um soldado voxel e salvar)
- [ ] Exportar para Windows e Linux

---

## 13. Riscos

| Risco | Mitigação |
|---|---|
| Dessincronia no PvP (o pior bug possível) | ponto fixo, PRNG próprio, ordem estável, hash a cada 20 ticks com *dump*, `--auto-pvp` em toda mudança e teste Windows contra Linux |
| Simulação pesada trava o PvP inteiro | orçamento de tick (abaixo de 25 ms), limite de unidades por partida definido pela máquina mais fraca no lobby |
| GDScript lento para milhares de unidades | arrays tipados desde o início, benchmark contínuo, caminho para GDExtension pronto |
| Rig por nós não escala | LOD com MultiMesh; o rig completo só perto da câmera |
| Lascas e mortes em massa derrubam o FPS | pool fixo de partículas, limite por frame, lascas só no LOD perto |
| Batalhas viram uma "bola" sem tática | flow field, formações, moral e alcance fazem as linhas se manterem |
| Escopo cresce demais | o MVP é só 2 facções e 4 unidades; o resto entra fase a fase |

---

## 14. Nomes possíveis

- **Frostline** / **Linha de Geada**
- **Crater Wars** / **Guerras da Cratera**
- **Voxel Legions**
- **Above the Crater** (par de *Beneath the Crater*)
- **Shatterfield**: o campo onde tudo se despedaça em voxels
- **Brick & Blood**

---

## 15. Estado atual (27/12/2026)

Já funciona:
- [x] Menu AAA com uma batalha IA contra IA ao fundo, câmera cinematográfica e painéis de batalha livre, rede e opções
- [x] 11 tropas contratáveis com moedas (cartas com retrato 3D, formações de 1/5/10/20, pincel)
- [x] PvP LAN: sala, descoberta automática, moedas definidas pelo anfitrião, troca de time, exército escondido até todos ficarem prontos, validação pelo anfitrião
- [x] Simulação determinística em inteiros + lockstep + hash de dessincronia (testado com duas instâncias: mesmo tick e mesmo hash)
- [x] Primeira pessoa para cada jogador
- [x] Destruição voxel: buracos, lascas, 4 tipos de morte, explosões e impactos em área
- [x] Terreno voxel com shader pixel-art, gelo, lama, capim, pinheiros, ruínas, meteoro, estandartes e neve
- [x] Resultado com estatísticas, destaque da batalha e revanche

Próximo:
- [ ] Pontos de comando e ordens ao vivo (avançar, segurar, recuar)
- [ ] Reconexão por re-simulação e salvar replays
- [ ] MultiMesh e LOD para passar de 1.000 unidades
- [ ] Cavalaria e cerco
- [ ] Sons próprios de batalha (multidão, trombeta, choque de escudos)

## 16. Próximos passos imediatos
1. ~~Escolher o nome~~: **War Above Crater**.
2. Decidir entre copiar os scripts voxel e fazer um addon compartilhado.
3. Criar o projeto Godot da Fase 0, começando pelo núcleo determinístico e pelo lockstep entre duas instâncias, antes de qualquer gráfico bonito.
4. Decidir o tamanho máximo de uma partida PvP (unidades por jogador) depois do primeiro benchmark.
