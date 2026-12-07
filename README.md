# Jogo3D — Base de Action RPG Mobile (Godot 4.7.2.stable)

Base inicial enxuta de Action RPG 3D para mobile: campo de grama com trilhas de terra,
arqueiro jogável, javalis hostis com respawn, XP/Gold/nível e HUD com joystick virtual.

## Como testar
1. Abra a Godot **4.7.2.stable** → *Importar* → selecione o `project.godot` da raiz.
2. Aguarde a importação e pressione **F5** (a cena principal é `res://scenes/main.tscn`).

### Controles
| Ação | PC | Mobile |
|---|---|---|
| Mover | WASD / setas, ou arrastar o joystick com o mouse | Joystick virtual (canto inferior esquerdo) |
| Atacar | Espaço / J, clique no mundo, botão vermelho ou slot 1 da barra | Botão de ataque (segurar = ataque contínuo) |

O ataque mira automaticamente no monstro vivo mais próximo dentro do alcance (15 m);
sem alvo, a flecha sai na direção em que o arqueiro está virado.

## Estrutura
```
project.godot                     Configuração (renderer Mobile, paisagem, toque emulado pelo mouse)
scenes/main.tscn                  Cena principal: ambiente, sol, mapa, jogador, monstros, câmera, HUD
scenes/world/grass_field.tscn     Chão de grama, trilhas/clareiras de terra, cerca e paredes-limite
scenes/player/archer.tscn         Arqueiro (Visual/Model placeholder, Muzzle, AnimationPlayer, barra de vida)
scenes/monsters/wild_boar.tscn    Javali Selvagem (mesma organização visual)
scenes/projectiles/arrow.tscn     Flecha (Area3D)
scenes/ui/hud.tscn                HUD (status, minimapa, barra de habilidades, joystick, botão de ataque)
scripts/autoload/input_setup.gd   Registra as ações de teclado em tempo de execução
scripts/player/archer.gd          Movimento, ataque com cooldown, HP, XP, nível, Gold, morte/respawn
scripts/monsters/monster.gd       IA (vagar → detectar → perseguir → atacar → voltar), dano por contato, recompensa, respawn
scripts/projectiles/arrow.gd      Voo, dano e destruição da flecha
scripts/camera/camera_follow.gd   Câmera suave com foco limitado à área do mapa
scripts/world/field_decorator.gd  Grama (MultiMesh), flores, arbustos, pedras e árvores (com colisão)
scripts/ui/*.gd                   HUD, joystick, botão de ataque, barra de habilidades, retrato, minimapa, barra flutuante
scripts/fx/floating_text.gd       Números de dano / +XP / +Gold / LEVEL UP
```

## Trocar modelos e animações
- Arqueiro e javali: substitua os filhos de `Visual/Model` por um `.glb`/cena própria (frente = **+Z**).
- Animações: crie no `Visual/AnimationPlayer` as animações `idle`, `walk`, `attack`, `hurt`, `death`.
  Se existir `walk`, os scripts usam o AnimationPlayer no lugar do balanço procedural.
- Pastas `assets/models`, `assets/textures` e `assets/audio` estão reservadas para isso.

## Camadas de física
1 `world` · 2 `player` · 3 `monsters` · 4 `projectiles`

## Regras técnicas seguidas (Godot 4.7.2)
- Nenhum `class_name VirtualJoystick` (o joystick não tem `class_name`; é achado pelo grupo `move_joystick`).
- Nenhuma inferência `:=`; todas as variáveis têm tipo explícito.
- Nenhum `@tool`: a decoração do mapa é gerada só em tempo de execução, com semente fixa.
