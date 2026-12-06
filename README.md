# Arena Neon

Jogo de tiro multiplayer para Roblox, escrito em Luau. O modo é todos contra todos: a rodada dura até **5 minutos** ou até alguém chegar a **20 eliminações**. No fim do tempo, vence quem tiver mais eliminações; se houver empate, não há vencedor. Após um intervalo de 12 segundos, o placar é zerado. Ao morrer, você retorna em 3 segundos com as duas armas recarregadas e 2 segundos de proteção.

## Como abrir no Roblox Studio

Instale o [Roblox Studio](https://create.roblox.com/) e o [Rojo 7](https://rojo.space/docs/v7/getting-started/installation/).

**Opção A — abrir o place gerado.** Na pasta do projeto, execute `rojo build -o shooter.rbxlx`. Abra `shooter.rbxlx` no Roblox Studio e inicie um teste. Não é necessário instalar o plugin Rojo para esta opção.

**Opção B — sincronizar enquanto edita.** Instale o plugin Rojo para Studio (ou execute `rojo plugin install`), abra um place novo e execute `rojo serve` na pasta do projeto. No Studio, abra o plugin Rojo e conecte a `localhost:34872`. O mapa é gerado quando o servidor roda; ele não aparece no modo de edição.

Use **Play** para conferir mapa, controles e HUD sozinho. Para jogar contra outro avatar no Studio, abra a aba **Test**, selecione **Servidor e clientes** com dois jogadores e inicie a sessão. O projeto não inclui bots.

## Controles (teclado e mouse)

| Entrada | Ação |
| --- | --- |
| WASD / Espaço | Andar / pular |
| 1 / 2 | Selecionar uma das armas no inventário |
| Clique esquerdo | Atirar (segure para disparo contínuo com o rifle) |
| R | Recarregar a arma equipada |
| V | Alternar entre primeira e terceira pessoa |
| Segurar botão direito e mover o mouse | Girar a câmera em terceira pessoa; a mira segue o cursor |
| Tab | Mostrar ou ocultar o placar padrão do Roblox |

O rifle e a pistola têm dano, alcance, dispersão, carregador e cadência diferentes. Acertos na cabeça causam mais dano. A munição não tem reserva limitada: recarregar sempre enche o carregador. Durante o intervalo, você pode se movimentar e recarregar, mas não atirar.

## Estrutura

- `src/shared/Weapons.luau`: definições das armas e ordem do inventário.
- `src/server/`: mapa, rodadas, respawn e combate. O servidor controla a munição e a cadência, verifica qual arma está equipada e refaz o raycast a partir da cabeça do personagem antes de aplicar dano.
- `src/client/Play.client.luau`: controles, raycast da câmera para a mira e efeitos dos tiros confirmados pelo servidor.
- `src/gui/Hud.luau`: cronômetro, vida, carregador, mira, hitmarker e feed de eliminações.

Para adicionar uma arma, copie a configuração de `Rifle` ou `Pistol` dentro de `Definitions`, dê um identificador único e inclua-o em `Loadout`. O servidor criará a `Tool` correspondente a cada respawn. `FireInterval` e `ReloadTime` são em segundos, `Range` em studs e `Spread` em graus. `Automatic` define se segurar o clique repete o disparo; `Color` e `Size` definem a aparência da arma.

## Verificação

Com Rojo, Selene e StyLua no PATH:

```sh
rojo build -o shooter.rbxlx
selene src
stylua --check src
```

No teste do Studio com dois clientes:

1. Confirme o intervalo inicial e a contagem regressiva. Equipe cada arma, alterne a câmera com **V** e recarregue com **R** após gastar munição.
2. Atire em um jogador atrás de uma cobertura: a parede deve deter o tiro. Em área aberta, o acerto deve tirar vida e mostrar o hitmarker no atirador; o acerto na cabeça deve causar mais dano que no corpo.
3. Elimine o outro jogador: confirme o feed, **Kills** e **Deaths**, respawn com o inventário completo e a proteção temporária do jogador que voltou.
4. Encerre uma rodada por tempo ou por 20 eliminações. Confira o resultado no HUD, o bloqueio de disparos no intervalo e o placar zerado no início da próxima rodada.
