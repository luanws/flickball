# Desenvolvimento

[Voltar ao README](../README.md)

## Estrutura

| Pasta | Conteúdo |
| --- | --- |
| `levels` | As 200 fases, um JSON para cada uma, no mesmo formato do editor |
| `scenes/levels` | A cena que monta qualquer fase a partir do JSON |
| `scenes/objects` | Bola, gol, moedas, obstáculos e efeitos |
| `scenes/ui` | Menu, seleção de fases, loja e interface da fase |
| `scenes/editor` | Editor e a cena que testa a fase aberta nele |
| `assets/audio/sceneries` | A música de cada cenário, com o mesmo nome do fundo em `assets/sprites/backgrounds` |
| `assets/sprites/backgrounds` | O fundo de cada cenário, em 3840x2160 para ficar nítido em monitores 4K. O jogo reduz a imagem nas telas menores, e `Backdrop` a ajusta à fase em qualquer proporção |
| `assets/sprites/crates` | O desenho da caixa em cada cenário, com o mesmo nome do fundo. Os cenários sem um usam a de madeira |
| `assets/tiles` | Uma imagem para cada piso, com todas as peças e rampas. Os nomes estão em `Terrain.GROUNDS` |
| `scripts` | Código, com a mesma divisão das cenas. Em `autoload` ficam o progresso salvo e o áudio |
| `scripts/mechanics` | As mecânicas dos mundos. A tabela de todas está em `mechanics.gd`, e cada script cuida de uma família parecida |
| `scripts/specials` | Os especiais vendidos na loja. A tabela está em `specials.gd`, e cada efeito estende `Special` |
| `web` | A página da versão web, com a tela de carregamento. As imagens e a fonte ficam embutidas no fim do arquivo |
| `tests` | Testes e um chute vencedor de cada fase |

## Criar uma mecânica

1. Acrescente a entrada em `Mechanics.ALL`, com nome, mundo, tamanho, script, `kind` e as opções que ela usa.
2. Trate o `kind` novo no script da família ou crie um que estenda `Mechanic`, com `_build` (desenhos e colisões) e `_step` (cada passo da física).
3. Ponha a imagem em `assets/sprites/mechanics`. Para animar, use uma tira de quatro quadros lado a lado e registre-a em `scripts/mechanics/mechanic_frames.gd`.

O editor, o formato das fases e os ícones usam a tabela, então não precisam de mudança. Para segurar, soltar ou transportar a bola, use `hold`, `release`, `stick` e `teleport` de `Ball`.

## Itens de cada mundo

As fases só usam as mecânicas do próprio mundo, e um teste confere isso. O TNT fica no cânion e os espetos no castelo. A serra só existe no editor. O perigo que faz ronda em cada mundo (`patrol.gd`) ocupa o lugar que era deles nos outros.

## Testes

Os testes abrem as cenas reais e jogam com eventos de mouse, sem alterar o progresso salvo. Eles também vencem as 200 fases com os chutes de `tests/solutions.json` (ângulo em graus, força de 0 a 1 e segundos de espera). Fases que pedem mais do que um chute têm um quarto item com as outras ações, na ordem: `[segundos, "tap"]` toca na tela, contando os segundos desde a ação anterior. Com `x, y` no fim, o toque é naquele ponto da fase. `[segundos, "hold", duração]` segura o dedo na tela, também com um ponto opcional. `[segundos, "kick", graus, força]` dá outro chute. `[null, "drag", "Spring", x, y]` arrasta uma mecânica até um ponto da fase antes do chute. `[null, "draw", x, y, x, y, ...]` desenha uma linha antes do chute. Quem mudar uma fase precisa conferir o chute dela.

```shell
godot --headless --path . --import
godot --headless --path . --fixed-fps 120 res://tests/run_tests.tscn
```

Para rodar só uma parte, passe trechos dos nomes no final, por exemplo `-- pause tnt`.

## Publicação

Cada push na `main` roda os testes, exporta a versão web e publica em https://luanws.github.io/flickball/ (`.github/workflows/pages.yml`). Se um teste falhar, a versão anterior continua no ar.

Cada tag enviada roda os testes, gera as versões de Windows, Android e Web e as anexa na release do GitHub com o nome da tag (`.github/workflows/release.yml`). A versão do APK vem da tag, sem o `v` inicial.

Após publicar a release do GitHub, o workflow envia o mesmo ZIP da versão Web ao itch.io pelo Butler. Em **Settings > Secrets and variables > Actions**, configure a variável `ITCH_WEB_TARGET` no formato `conta/jogo:html5` e o secret `BUTLER_API_KEY` com a chave da conta do itch.io. O Butler usa o nome da tag sem o `v` inicial como versão. Se `ITCH_WEB_TARGET` estiver vazia, o workflow publica apenas no GitHub.

```shell
git tag v1.0.1
git push origin v1.0.1
```

Sem uma chave própria, o APK é assinado com uma chave nova a cada release, e quem já tem o jogo precisa desinstalar para atualizar. Para usar uma chave fixa, crie no repositório os secrets `ANDROID_KEYSTORE_BASE64` (o arquivo da chave em base64), `ANDROID_KEYSTORE_USER` (o alias) e `ANDROID_KEYSTORE_PASSWORD`.

## Exportação

Instale antes os templates de exportação do Godot 4.8, em Editor > Gerenciar templates de exportação. No VS Code, `Ctrl+Shift+B` roda a task `Compilar: tudo (Windows, Android e Web)`, que gera as três versões em `build`. Há também uma task para cada plataforma. Elas usam o comando `godot` do PATH.

Para exportar pelo terminal, crie antes as pastas `build/windows`, `build/web` e `build/android`, que ficam fora do git.

**Windows**

```shell
godot --headless --path . --export-release Windows build/windows/flickball.exe
```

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
