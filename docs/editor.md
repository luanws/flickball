# Editor de fases

[Voltar ao README](../README.md)

Abra pelo menu do jogo. Escolha uma ferramenta no painel e clique na fase, ou arraste para pintar terreno. No cartão "Fase" ficam o nome, o cenário, o piso, a largura e o número de tentativas. O piso acompanha o cenário, a menos que você escolha outro. Selecione um objeto para mudar as opções dele, como percurso, velocidade e direção.

O cartão "Mecânicas" mostra as do cenário da fase, e a lista ao lado do título troca de mundo. Qualquer mecânica funciona em qualquer cenário. Algumas opções merecem explicação:

- **Ângulo:** para onde a mecânica empurra ou arremessa. 0 é para a direita e 90 é para cima.
- **Percurso da mola:** é o trilho por onde o jogador pode arrastá-la antes do chute.
- **Percurso de outras mecânicas:** no balde, é o comprimento de areia. No tapete, é quanto ele voa. Na dinamite e no ímã, é até onde eles alcançam. Na tirolesa, é o comprimento do cabo.
- **Ligação:** o botão abre os portões e as pontes levadiças com o mesmo número. Lápides e buracos de minhoca com o mesmo número formam um par. Nos alvos, é a ordem em que a bola precisa passar por eles. Nas dinamites, é a ordem em que elas explodem.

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

Ao rodar o jogo pelo Godot, a pausa de cada fase tem um botão de lápis que a abre no editor. Nesse caso, salvar grava direto no arquivo da fase em `levels`. Confira depois o chute dela em `tests/solutions.json`.

As fases criadas ficam em `user://levels` e não dão moedas nem estrelas.
