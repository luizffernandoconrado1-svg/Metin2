# Jogo3D — Base de Action RPG Mobile (Godot 4.7.2.stable)

Base inicial enxuta de Action RPG 3D para mobile: campo de grama com trilhas de terra,
arqueiro jogável, javalis hostis com respawn, XP/Gold/nível e HUD com joystick virtual.

## Como testar
1. Abra a Godot **4.7.2.stable** → *Importar* → selecione o `project.godot` da raiz.
2. Aguarde a importação e pressione **F5** (a cena principal é `res://scenes/main.tscn`).

### Controles
| Ação | PC | Mobile |
|---|---|---|
| Correr | WASD / setas, ou arrastar o joystick até a borda | Joystick bem inclinado |
| Andar | Shift + WASD / setas, ou joystick pouco inclinado | Joystick pouco inclinado |
| Selecionar alvo | Clique no monstro (aparece um anel vermelho) | Toque no monstro |
| Limpar alvo | Clique no chão vazio | Toque no chão vazio |
| Atacar | Espaço / J, botão vermelho ou slot 1 da barra | Botão de ataque (segurar = ataque contínuo) |
| Conversar com NPC | Clique no NPC ou tecla E (perto dele) | Toque no NPC ou botão "Falar" |
| Inventário | Tecla I / B ou botão "Bolsa" | Botão "Bolsa" |
| Fechar janelas | Esc ou botão X | Botão X |

Regra do ataque: com um alvo selecionado, a flecha vai nele; sem seleção, vai no
monstro vivo mais próximo dentro do alcance (15 m); sem nenhum, sai para a frente.

## Estrutura
```
project.godot                     Configuração (renderer Mobile, paisagem, toque emulado pelo mouse)
scenes/main.tscn                  Cena principal: ambiente, sol, mapa, jogador, monstros, câmera, HUD
scenes/world/grass_field.tscn     Chão de grama, trilhas/clareiras de terra, cerca e paredes-limite
scenes/player/archer.tscn         Arqueiro (Visual/Model placeholder, Muzzle, AnimationPlayer, barra de vida)
scenes/monsters/wild_boar.tscn    Javali Selvagem (mesma organização visual)
scenes/projectiles/arrow.tscn     Flecha (Area3D)
scenes/ui/hud.tscn                HUD (status, minimapa, habilidades, joystick, ataque, bolsa, loja, inventário)
scenes/npcs/weapon_merchant.tscn  NPC vendedor de armas (barraca, loja, área de conversa)
data/items/enchanted_bow.tres     Arco Encantado: preço, ATK, Vel. Atk e modelo 3D
scripts/items/*.gd                Definição de item (.tres) e item comprado (atributos sorteados)
scripts/player/inventory.gd       Bolsa (20 espaços) + espaço de arma
scripts/autoload/input_setup.gd   Registra as ações de teclado em tempo de execução
scripts/player/archer.gd          Movimento, ataque com cooldown, HP, XP, nível, Gold, morte/respawn
scripts/monsters/monster.gd       IA (vagar → detectar → perseguir → atacar → voltar), dano por contato, recompensa, respawn
scripts/projectiles/arrow.gd      Voo, dano e destruição da flecha
scripts/camera/camera_follow.gd   Câmera suave com foco limitado à área do mapa
scripts/world/field_decorator.gd  Grama (MultiMesh), flores, arbustos, pedras e árvores (com colisão)
scripts/ui/*.gd                   HUD, joystick, botão de ataque, barra de habilidades, retrato, minimapa, barra flutuante
scripts/fx/floating_text.gd       Números de dano / +XP / +Gold / LEVEL UP
```

## Começo do jogo: comprar e equipar o arco
1. O arqueiro começa **sem arma** (50 Gold). Sem arco, o ataque não funciona.
2. Vá até o **Ferreiro Duran** (barraca vermelha "ARMAS", logo à esquerda de onde você nasce)
   e fale com ele. A loja vende o **Arco Encantado** por **10 Gold**.
3. Depois de comprar, a loja fecha e o inventário abre com o arco destacado.
4. **Arraste o arco até o espaço ARMA** (ou toque 2x nele). O arco aparece na mão do boneco.
   Para tirar, arraste de volta para a bolsa.

Atributos do Arco Encantado (`data/items/enchanted_bow.tres`):
- **ATK 5–10**: somado ao dano base do personagem; sorteado a cada flecha.
- **Vel. Atk +3% a +8%**: sorteado uma vez quando o arco é comprado (cada arco
  comprado sai com um valor). Diminui o tempo entre flechas.

Novos itens: duplique o `.tres`, mude os valores e adicione-o em **Stock** do NPC.

## Boneco do jogador e animações
- Modelo: `assets/characters/mannequin/Mannequin_F.glb`, instanciado em `Visual/Model` do `archer.tscn`.
- Animações: `assets/animations/UAL2_Standard.glb` (mesmo esqueleto). O nó
  `Visual/CharacterAnimator` copia as animações para o `Visual/AnimationPlayer` ao iniciar
  e escolhe uma para cada ação. A escolha aparece no console (`CharacterAnimator: idle=...`).

| Ação | Animação usada hoje (UAL2) | Observação |
|---|---|---|
| Parado | `Idle_FoldArms_Loop` | |
| Andar | `Walk_Carry_Loop` | o pacote UAL2 não tem caminhada simples |
| Correr | `Walk_Carry_Loop` acelerada | o pacote UAL2 não tem corrida |
| Atirar com arco | `OverhandThrow` | o pacote UAL2 não tem disparo de arco |
| Levar dano | começo de `Hit_Knockback` (0,28 s) | só o "tranco"; não cai mais (`Hurt Max Duration`) |
| Morrer | `LayToIdle` de trás para frente | o pacote UAL2 não tem morte |

Para usar animações melhores, coloque outro `.glb` com o mesmo esqueleto (ex.: *Universal
Animation Library* 1, que tem `Walk_Loop`, `Jog_Fwd_Loop`, `Death01`, `Hit_Chest`) em
`assets/animations/` e adicione o caminho em **Animation Sources** do `CharacterAnimator`.
Os nomes conhecidos são escolhidos sozinhos; para forçar outro, coloque o nome no topo da
lista do candidato correspondente no Inspector.

- Arma na mão: o nó `Visual/Model/WeaponHolder` é preso ao osso `hand_l` ao iniciar, e o
  modelo do arco equipado é colocado dentro dele. Se o arco ficar torto, ajuste
  **Bow Position / Bow Rotation Degrees** no `CharacterAnimator`, ou **Model Position /
  Rotation / Scale** no `enchanted_bow.tres`.
- Se o boneco aparecer de costas, gire o nó `Visual/Model/Mannequin_F` 180° em Y.
- `assets/source/` (.blend, .fbx, versão RM) tem `.gdignore`: a Godot não importa essa pasta.

## Camadas de física
1 `world` · 2 `player` · 3 `monsters` · 4 `projectiles`

## Regras técnicas seguidas (Godot 4.7.2)
- Nenhum `class_name VirtualJoystick` (o joystick não tem `class_name`; é achado pelo grupo `move_joystick`).
- Nenhuma inferência `:=`; todas as variáveis têm tipo explícito.
- Nenhum `@tool`: a decoração do mapa é gerada só em tempo de execução, com semente fixa.
