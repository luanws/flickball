# Flickball

Jogo de chute a gol: desvie dos obstáculos e acerte o gol para avançar de fase. É a versão em Godot do [football-game](https://github.com/luanws/football-game), feito originalmente em Unity.

## Como jogar

1. Pressione sobre a bola, puxe para o lado oposto ao do chute e solte. Quanto maior o puxão, mais forte o chute.
2. Com a bola em jogo, clique em qualquer lugar para desistir do chute. Isso custa uma tentativa.
3. Cada fase tem três tentativas. Serras, espetos e sair do campo também custam uma.

## Como rodar

Requer [Godot 4.8](https://godotengine.org/). Abra a pasta no editor e aperte F5, ou rode:

```shell
godot --path .
```

## Testes

Os testes abrem as cenas reais e jogam com eventos de mouse, sem alterar o progresso salvo:

```shell
godot --headless --path . --import
godot --headless --path . --fixed-fps 120 res://tests/run_tests.tscn
```

Para rodar só uma parte, passe trechos dos nomes no final, por exemplo `-- pause tnt`.

## Estrutura

- `scenes/levels`: as cinco fases. Em cada uma, `BallSpawn` marca onde a bola nasce.
- `scenes/objects`: bola, gol, caixa, TNT, serra, espetos e moedas, prontos para arrastar para uma fase.
- `scenes/ui`: menu, seleção de fases, loja e interface da fase.
- `scripts/autoload`: progresso salvo e áudio.

Uma unidade do projeto Unity equivale a 100 pixels.

## Créditos

Músicas "Cute" e "Ukulele" por [Bensound](https://www.bensound.com).
