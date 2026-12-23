<p align="center">
  <img src="icon.png" alt="" width="128">
</p>

<h1 align="center">Flickball</h1>

Jogo de chute a gol em 2D: puxe a bola, mire, solte e desvie de serras, espetos e barris de TNT até a rede. Feito em Godot, para navegador e Android, a partir do [football-game](https://github.com/luanws/football-game), o original em Unity.

| | |
| --- | --- |
| ![Fase na praia](docs/images/beach.webp) | ![Fase entre cerejeiras](docs/images/blossom.webp) |
| ![Fase na caverna](docs/images/cave.webp) | ![Editor de fases](docs/images/editor.webp) |

- **100 fases** de uma tela só, com um cenário novo a cada cinco.
- **Três estrelas por fase:** fazer o gol, acertar na primeira tentativa e pegar todas as moedas.
- **Loja** com sete bolas novas, compradas com o que você ganha nas fases.
- **Editor de fases** com 24 cenários.

## Como jogar

1. Pressione sobre a bola, puxe para o lado oposto ao do chute e solte. Quanto maior o puxão, mais forte o chute.
2. Se o chute saiu errado, clique em qualquer lugar para desistir dele.
3. Você tem três tentativas por fase. Desistir, encostar em um obstáculo mortal ou sair do campo gasta uma.

## Como rodar

Com o [Godot 4.8](https://godotengine.org/) instalado, abra a pasta no editor e aperte F5, ou rode:

```shell
godot --path .
```

## Editor de fases

Abra pelo menu do jogo. Escolha uma ferramenta no painel e clique na fase, ou arraste para pintar terreno. No cartão "Fase" ficam o nome, o cenário, a largura e o número de tentativas. Selecione uma serra ou um espeto para mudar o percurso, a velocidade e a direção.

| Ação | Atalho |
| --- | --- |
| Testar a fase | F5 |
| Salvar | Ctrl+S |
| Desfazer / refazer | Ctrl+Z / Ctrl+Y |
| Copiar / recortar / colar | Ctrl+C / Ctrl+X / Ctrl+V |
| Apagar a seleção | Delete |
| Apagar o que está sob o mouse | Botão direito |
| Mover a vista | Espaço ou botão do meio |
| Aproximar / afastar | Roda do mouse |

Cada ferramenta também tem uma tecla, que aparece ao passar o mouse sobre ela. Para voltar do teste, pause e toque no botão de menu.

As fases criadas ficam em `user://levels` e não dão moedas nem estrelas.

## Desenvolvimento

### Estrutura

| Pasta | Conteúdo |
| --- | --- |
| `levels` | As 100 fases, um JSON para cada uma, no mesmo formato do editor |
| `scenes/levels` | A cena que monta qualquer fase a partir do JSON |
| `scenes/objects` | Bola, gol, moedas, obstáculos e efeitos |
| `scenes/ui` | Menu, seleção de fases, loja e interface da fase |
| `scenes/editor` | Editor e a cena que testa a fase aberta nele |
| `scripts` | Código, com a mesma divisão das cenas. Em `autoload` ficam o progresso salvo e o áudio |
| `tests` | Testes e um chute vencedor de cada fase |

### Testes

Os testes abrem as cenas reais e jogam com eventos de mouse, sem alterar o progresso salvo. Eles também vencem as 100 fases com os chutes de `tests/solutions.json` (ângulo em graus, força de 0 a 1 e segundos de espera). Quem mudar uma fase precisa conferir o chute dela.

```shell
godot --headless --path . --import
godot --headless --path . --fixed-fps 120 res://tests/run_tests.tscn
```

Para rodar só uma parte, passe trechos dos nomes no final, por exemplo `-- pause tnt`.

### Exportação

Instale antes os templates de exportação do Godot 4.8, em Editor > Gerenciar templates de exportação. Crie também as pastas `build/web` e `build/android`, que ficam fora do git.

**Web**

```shell
godot --headless --path . --export-release Web build/web/index.html
python -m http.server -d build/web
```

O jogo não abre direto do arquivo, por isso o servidor local.

**Android**

```shell
godot --headless --path . --export-debug Android build/android/flickball.apk
```

Exige o JDK 17 ou mais novo e o Android SDK com `build-tools;36.1.0` e `platforms;android-36`, configurados nas preferências do editor do Godot. Esse APK é só para teste. Para publicar em loja, é preciso uma chave de assinatura própria.

## Créditos

- Músicas "Cute" e "Ukulele", por [Bensound](https://www.bensound.com).
- Parte das imagens, como a maioria dos cenários, foi gerada com o Codex.
