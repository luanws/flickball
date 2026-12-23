# Flickball

Jogo de chute a gol: desvie dos obstáculos e acerte o gol para avançar de fase. É a versão em Godot do [football-game](https://github.com/luanws/football-game), feito originalmente em Unity.

## Como jogar

1. Pressione sobre a bola, puxe para o lado oposto ao do chute e solte. Quanto maior o puxão, mais forte o chute.
2. Com a bola em jogo, clique em qualquer lugar para desistir do chute. Isso custa uma tentativa.
3. Cada fase tem três tentativas. Serras, espetos e sair do campo também custam uma.
4. São 100 fases, todas de uma tela só, com um cenário novo a cada cinco. Cada uma vale até três estrelas: fazer o gol, acertar na primeira tentativa e pegar todas as moedas da fase.
5. Moedas e estrelas dão dinheiro para comprar bolas na loja.

## Editor de fases

O botão "Editor de fases" do menu abre o editor. Escolha uma ferramenta no painel e clique na fase, ou arraste para pintar terreno. O cartão "Fase" define o nome, o cenário (entre 24), a largura e as tentativas. As fases ficam em `user://levels`, um JSON para cada uma. Elas não dão moedas nem estrelas.

| Ação | Atalho |
| --- | --- |
| Testar a fase | F5 (o botão de menu da pausa volta ao editor) |
| Salvar | Ctrl+S |
| Desfazer e refazer | Ctrl+Z e Ctrl+Y |
| Copiar, recortar e colar | Ctrl+C, Ctrl+X e Ctrl+V |
| Apagar o que está sob o mouse | Botão direito |
| Apagar a seleção | Delete |
| Mover a vista | Espaço ou botão do meio |
| Aproximar e afastar | Roda do mouse |

Cada ferramenta mostra a tecla dela ao passar o mouse. Serras e espetos selecionados mostram percurso, velocidade e direção.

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

## Exportação

Instale os templates de exportação do Godot 4.8 (menu Editor > Gerenciar templates de exportação) e rode:

```shell
godot --headless --path . --export-release Web build/web/index.html
godot --headless --path . --export-debug Android build/android/flickball.apk
```

O Android também precisa do JDK 17 ou mais novo e do Android SDK com `build-tools;36.1.0` e `platforms;android-36`, configurados nas preferências do editor. O APK de debug serve só para teste: para publicar em loja é preciso uma chave de assinatura própria.

A versão web precisa ser aberta por um servidor, por exemplo `python -m http.server -d build/web`.

## Estrutura

- `levels`: as 100 fases, um JSON para cada uma, no mesmo formato do editor.
- `scenes/levels`: a cena que monta qualquer fase a partir do JSON.
- `tests/solutions.json`: um chute vencedor de cada fase, usado nos testes. Quem mudar uma fase precisa atualizar o chute dela.
- `scenes/objects`: bola, gol, caixa, TNT, serra, espetos e moedas.
- `scenes/ui`: menu, seleção de fases, loja e interface da fase.
- `scenes/editor` e `scripts/editor`: editor de fases e a cena que joga as fases criadas nele.
- `scripts/autoload`: progresso salvo e áudio.

Uma unidade do projeto Unity equivale a 100 pixels.

## Créditos

Músicas "Cute" e "Ukulele" por [Bensound](https://www.bensound.com).

Parte das imagens, como os fundos das fases, foi gerada com o Codex.
