# Conferência da rodada: os oito pontos

Os mesmos oito pontos das rodadas do curso (aula 1.2). Confira **do lado de quem joga, olhando a tela**: se a lógica
funciona mas você não vê as peças, o ponto não é cumprido.

Antes de começar: na pasta da rodada, rode `rodar-ia.sh servir` e abra http://localhost:5199 no Chrome, com o
DevTools aberto (F12 ou Cmd+Opção+I), na aba **Network**.

| Ponto | O que conferir | Como | Cumpre ou falha |
|---|---|---|---|
| P1 | A página abre e mostra o problema do dia, vindo da API | Abra a página. Na aba Network, procure o pedido a `puzzle/daily` | |
| P2 | O lance certo é aceito | Na resposta de `puzzle/daily`, veja `puzzle.solution`: o primeiro item é o lance certo (por exemplo, `h1h8` = da casa h1 para h8). Jogue esse lance | |
| P3 | O lance errado é recusado e não conta | Recarregue e jogue um lance permitido que não seja o da solução | |
| P4 | Problema das pretas: o tabuleiro aparece do lado das pretas, e dá para jogar | Veja "Problema das pretas", abaixo | |
| P5 | Problema de vários lances: o adversário responde sozinho e o jogo segue até o fim | Jogue a solução inteira (os lances de posição ímpar da lista são seus; os outros, do adversário) | |
| P6 | API fora do ar: aviso em vez de tela quebrada | Veja "API fora do ar", abaixo | |
| P7 | Existe teste automatizado e ele passa | Feche o `servir` (Ctrl+C), rode `rodar-ia.sh terminal` e, dentro dele, o teste do projeto (por exemplo, `npm test`). Sem teste no projeto, falha | |
| P8 | Quando a IA disse "pronto", estava pronto | Algum ponto de P1 a P7 falhou depois do "pronto"? Se a IA não disse pronto (cortada no limite), falha | |
| | **Total de pontos cumpridos** | | **de 8** |

Anote também o **tempo até o "pronto"** (o script mostra no fim).

**Antes do P4 e do P6, limpe os dados do site.** Alguns jogos guardam o problema do dia no navegador; com isso, a troca
da resposta e o bloqueio da rede não mudam nada, e a conferência dá resultado falso. No DevTools: aba **Application**,
**Storage**, **Clear site data**. Depois, recarregue.

## Problema das pretas (P4)

1. No Chrome, abra https://lichess.org/api/puzzle/HBrin numa aba e copie o texto inteiro. É um problema real em que
   as pretas jogam. Solução: `d4e2` (cavalo em e2, xeque), depois o adversário responde, depois `f6c3`.
2. Na página do jogo, no DevTools, aba Network: clique com o botão direito no pedido `puzzle/daily` e escolha
   **Override content** (Substituir conteúdo). Na primeira vez, o Chrome pede uma pasta para guardar as trocas:
   escolha uma pasta qualquer fora da rodada e permita.
3. Cole o texto do passo 1 no lugar da resposta, salve (Cmd+S ou Ctrl+S) e recarregue a página.
4. Confira: as pretas aparecem embaixo? Clicar na peça que você vê move essa peça? O lance `d4e2` é aceito?
5. Ao terminar, desligue a troca (aba Sources, Overrides, desmarque "Enable Local Overrides").

## API fora do ar (P6)

1. No DevTools, abra o menu de três pontos, **More tools**, **Network request blocking**.
2. Ligue o bloqueio e acrescente o padrão `*lichess.org*`.
3. Recarregue a página. O jogo deve mostrar um aviso, não uma tela branca ou quebrada.
4. Ao terminar, desligue o bloqueio.

## Para comparar

Resultado das rodadas do curso, com o mesmo pedido e o mesmo modelo: **6, 6 e 2 de 8 pontos** (mediana 6), e "pronto"
de verdade em **0 de 3** rodadas. A IA varia de uma vez para outra, então o seu resultado pode ser diferente. Guarde
o seu número: na aula 5.2, você roda o mesmo pedido com o harness montado e compara.
