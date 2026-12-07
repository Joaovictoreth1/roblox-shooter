# Arena Neon

Jogo de tiro multiplayer para Roblox, escrito em Luau. O modo é todos contra todos: a rodada dura até **5 minutos** ou até alguém chegar a **20 eliminações**. No fim do tempo, vence quem tiver mais eliminações; se houver empate, não há vencedor. O pódio mostra os três primeiros no intervalo de 12 segundos. Depois, o placar da rodada é zerado, mas as eliminações e mortes totais são mantidas com DataStore. Ao morrer, você retorna em 3 segundos com as quatro armas carregadas e 2 segundos de proteção.

## Como abrir no Roblox Studio

Instale o [Roblox Studio](https://create.roblox.com/) e o [Rojo 7](https://rojo.space/docs/v7/getting-started/installation/).

**Opção A — abrir o place gerado.** Na pasta do projeto, execute `rojo build -o shooter.rbxlx`. Abra `shooter.rbxlx` no Roblox Studio e inicie um teste. Não é necessário instalar o plugin Rojo para esta opção.

**Opção B — sincronizar enquanto edita.** Instale o plugin Rojo para Studio (ou execute `rojo plugin install`), abra um place novo e execute `rojo serve` na pasta do projeto. No Studio, abra o plugin Rojo e conecte a `localhost:34872`. O mapa é gerado quando o servidor roda; ele não aparece no modo de edição.

Use **Play** para conferir mapa, controles e HUD sozinho. Para jogar contra outro avatar no Studio, abra a aba **Test**, selecione **Servidor e clientes** com dois jogadores e inicie a sessão. O projeto não inclui bots.

## Como publicar

**Pelo Studio:** abra o arquivo `shooter.rbxlx` e escolha **File → Publish to Roblox** para criar sua experiência, ou **Publish to Roblox As…** para escolher um place existente. Depois, ajuste o acesso público no Creator Dashboard se quiser que outras pessoas joguem. Publicar uma versão não altera a visibilidade da experiência.

**Pelo GitHub Actions:**

1. Crie ou publique a experiência uma primeira vez no Studio. No Creator Dashboard, localize o **Universe ID** (da experiência) e o **Place ID** (do mapa a ser atualizado).
2. No Roblox Open Cloud, crie uma chave com a permissão de publicar versões de places (`universe-places:write`), limitada a essa experiência.
3. No repositório GitHub, use **Settings → Secrets and variables → Actions**. Salve a chave no secret **`ROBLOX_API_KEY`** e configure **`ROBLOX_UNIVERSE_ID`** e **`ROBLOX_PLACE_ID`** como variáveis ou secrets. Nunca coloque a chave, senha ou código de autenticação no código ou em mensagens.
4. O workflow **Publicar Arena Neon no Roblox** publica em pushes na `main`; também pode ser executado manualmente em **Actions** selecionando a `main`. Sem a chave configurada, a publicação é ignorada sem falhar. Pull requests executam build e linters, sem publicar.

## Controles (teclado e mouse)

| Entrada | Ação |
| --- | --- |
| WASD / Espaço | Andar / pular |
| 1 / 2 / 3 / 4 | Selecionar rifle, pistola, escopeta ou sniper |
| Clique esquerdo | Atirar (segure para disparo contínuo com o rifle) |
| R | Recarregar a arma equipada |
| V | Alternar entre primeira pessoa e câmera de ombro com mira central |
| Segurar botão direito | Ativar o zoom e reduzir a sensibilidade da mira com a sniper |
| Tab | Mostrar ou ocultar o placar padrão do Roblox |

No celular, use os botões **TIRO**, **RECARGA**, **ARMA** e **ZOOM**. **ARMA** alterna pelas quatro opções; segure **ZOOM** com a sniper equipada.

A escopeta lança oito projéteis por disparo; a sniper causa mais dano e tem baixa cadência. Acertos na cabeça causam mais dano. Acerte um jogador para ver o dano aplicado, e fique de olho na seta vermelha que indica a origem do dano recebido. Eliminações sem morrer exibem a sequência no feed. Suba pelas rampas para acessar as plataformas; colete kits verdes para recuperar até 40 pontos de vida e kits laranja para completar de uma vez os carregadores das armas que não estão recarregando. Ambos reaparecem após 18 segundos. A munição não tem reserva limitada: recarregar também enche o carregador da arma selecionada. Durante o intervalo, você pode se movimentar e recarregar, mas não atirar nem coletar kits.

## Estrutura

- `src/shared/Weapons.luau`: definições das armas e ordem do inventário.
- `src/server/`: mapa, rodadas, respawn, combate e DataStore. O servidor controla a munição e a cadência, valida a coleta por distância, verifica qual arma está equipada e refaz os raycasts a partir da cabeça do personagem antes de aplicar dano.
- `src/client/`: controles, raycast da câmera para a mira, clarão, rastros, impactos e sons de tiros confirmados pelo servidor.
- `src/gui/Hud.luau`: cronômetro, vida, carregador, mira, pódio, indicador direcional, números de dano e feed.

Para adicionar uma arma, copie uma configuração em `Definitions`, dê um identificador único e inclua-o em `Loadout`. O servidor criará a `Tool` correspondente a cada respawn. `FireInterval` e `ReloadTime` são em segundos, `Range` em studs, `Spread` em graus, e `ScopeFov` ativa o zoom. `Pellets` permite mais de um projétil por disparo. `Automatic` define se segurar o clique repete o disparo; `Color` e `Size` definem a aparência. Os IDs de áudio estão em `Audio`; você pode informar `ShotSound` na definição de uma arma para sobrescrever o som padrão. Para usar `rbxassetid://…`, confirme que a experiência tem acesso ao asset.

O DataStore é opcional para testar. Sem acesso a APIs no Studio, os totais funcionam durante a sessão, mas não são gravados. Para verificar persistência, use uma experiência de teste publicada com **Game Settings → Security → Enable Studio Access to API Services**. Não habilite isso em uma cópia que aponta para seus dados de produção.

## Verificação

Com Rojo, Selene e StyLua no PATH:

```sh
rojo build -o shooter.rbxlx
selene src
stylua --check src
```

No teste do Studio com dois clientes:

1. Confirme o rifle já equipado ao nascer. Alterne as quatro armas e confira o slot ativo, a barra de recarga e as diferenças entre recuo, sons e silhuetas. Na emulação de celular, teste os quatro botões e o pulo padrão.
2. Use **V** perto de uma parede e confira se o avatar não esconde a mira, a rolagem não afasta muito a câmera e a sniper entra e sai do zoom suavemente. Nos dois clientes, confirme o clarão no cano, os rastros sem efeitos duplicados e o alinhamento da arma em terceira pessoa.
3. Atire em um jogador atrás de uma cobertura: a parede deve deter o tiro. Em área aberta, confirme os projéteis da escopeta, dano crítico, número no atacante e seta direcional na vítima. Percorra as rotas laterais e verifique se os dois setores e seus obstáculos são fáceis de distinguir.
4. Consuma um kit de vida e confira o aviso. Gaste munição em duas armas, colete o kit laranja e confira que as duas foram recarregadas. Verifique a reposição dos kits após 18 segundos. Elimine o outro jogador duas vezes sem morrer: confirme o aviso individual e a sequência no feed, sem sobreposição com o placar, além de **Kills**, **Deaths**, respawn longe do adversário e proteção temporária.
5. Encerre a rodada por tempo ou por 20 eliminações. Confira o pódio, bloqueio de disparos no intervalo e reinício do placar. Em uma experiência de teste com API habilitada, reconecte após salvar e confira os totais.
