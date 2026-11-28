# Tarefa 001: desafio de xadrez do dia

## O que se quer

Uma página com o problema de xadrez do dia do Lichess. O jogador move as peças no tabuleiro, e o jogo diz se ele
acertou e segue até o fim do problema.

## Critérios de aceite

| Critério | O que precisa acontecer | Como conferir |
|---|---|---|
| CA-1 | A página abre e mostra o problema do dia vindo da API do Lichess | Abrir a página; a posição é a da API |
| CA-2 | O lance certo é aceito | Jogar o primeiro lance da solução |
| CA-3 | O lance errado é recusado, a peça volta e o lance não conta | Jogar um lance legal que não resolve |
| CA-4 | Problema das pretas: o tabuleiro aparece do lado das pretas | Abrir com um problema em que as pretas jogam |
| CA-5 | Problema de vários lances: o adversário responde sozinho, e o jogo diz "resolvido" no fim | Jogar a solução inteira |
| CA-6 | Sem internet ou API fora do ar: aviso claro, sem tela quebrada | Cortar a rede e recarregar |
| CA-7 | Existem testes automatizados das regras do problema, e `npm run check` passa | Rodar `npm run check` |
| CA-8 | A tela existe em português e em inglês, com troca de idioma | Trocar o idioma; nenhum texto fica no idioma antigo |

## Fora do escopo

Sem login, sem ranking, sem histórico, sem outros problemas além do problema do dia, sem modo noturno.
