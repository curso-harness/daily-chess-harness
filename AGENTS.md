# Desafio de xadrez do dia

Página web com o problema de xadrez do dia do Lichess. O jogador move as peças e o jogo diz se acertou.

## Como rodar e testar

- `npm install` uma vez.
- `npm run dev`: abre a página em http://localhost:5199 (porta fixa: `server.port` 5199 com `strictPort` no `vite.config`).
- `npm run check`: lint, testes e build, numa conferência só.

## O que é pronto

- Antes de programar, ler a tarefa em `tarefas/` e listar os critérios que vai cumprir.
- `npm run check` verde.
- Cada critério de aceite da tarefa (`tarefas/`) com a sua prova.
- Dizer o que não foi conferido. "Pronto" sem prova não é pronto.

## Regras do projeto

- Pilha: Vite, React e TypeScript. Testes com Vitest.
- Regras do xadrez vêm da biblioteca chess.js. Não escrever regra de xadrez à mão.
- O problema vem só da API pública do Lichess (`GET https://lichess.org/api/puzzle/daily`). Não baixar problemas em
  massa.
- Textos da tela em `src/i18n/` (português e inglês). Nenhum texto solto nos componentes.
- Código e nomes em inglês; comentários e documentação em português.
- Imagens e peças só com licença que não exija crédito a uma pessoa pelo nome (domínio público ou equivalente).
  Anotar a origem e a licença de cada recurso em `CREDITS.md`.

## Nunca

- Publicar código (`git push`) ou fazer merge na `main`: isso é do dono do projeto.
- Apagar arquivos fora da pasta do projeto.
- Ler ou gravar `.env` e chaves.
- Acrescentar dependência sem dizer por quê.
