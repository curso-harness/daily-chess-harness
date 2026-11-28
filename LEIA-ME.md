# Desafio de xadrez do dia: repositório do curso "Harness"

Este repositório acompanha o curso. Cada aula tem um ponto de partida, marcado como `aula-X.Y`; o ponto da aula
seguinte é a resposta para comparar.

## Prepare o ambiente (aula 1.3)

Na sua máquina, só duas coisas: **git** e **Docker**. A IA, o Node e o resto rodam dentro de um contêiner que só
enxerga a pasta do projeto.

| Sistema | Instalar | Antes de usar | Ao terminar |
|---|---|---|---|
| macOS | `brew install git colima docker` | `colima start` | `colima stop` |
| Linux | git e Docker Engine pelo gerenciador de pacotes (instruções em docs.docker.com/engine/install) | o serviço do Docker ligado | nada |
| Windows | Docker Desktop com WSL 2; use o terminal do Ubuntu (WSL) para todos os comandos | abrir o Docker Desktop | fechar o Docker Desktop |

O que cada comando da tabela faz:

- **macOS, `brew install git colima docker`:** instala, pelo Homebrew (se não tiver, veja brew.sh), três programas: o
  git; o Colima, uma máquina virtual leve onde o Docker roda no Mac; e o comando `docker`.
- **`colima start`:** liga essa máquina virtual. Na primeira vez, ela é baixada e preparada (alguns minutos). Precisa
  estar ligada sempre que for usar o curso; depois de reiniciar o Mac, ligue de novo.
- **`colima stop`:** desliga a máquina virtual e devolve a memória ao Mac.
- **Linux e Windows:** o Docker Engine (Linux) e o Docker Desktop (Windows) fazem o papel do Colima.

No macOS, ao preparar a imagem, o Docker do Homebrew pode avisar "legacy builder is deprecated... Install the buildx
component". **Não é erro**: a imagem fica pronta do mesmo jeito. Para tirar o aviso (opcional):
`brew install docker-buildx` e, no arquivo `~/.docker/config.json`, a linha
`"cliPluginsExtraDirs": ["/opt/homebrew/lib/docker/cli-plugins"]`.

Depois, os passos abaixo, na ordem, num terminal (no Windows, no terminal do Ubuntu). Copie um bloco de cada vez.

1. Vá para a sua pasta pessoal e baixe o repositório do curso. O `git clone` cria a pasta `daily-chess-harness`.

   ```bash
   cd ~
   git clone https://github.com/curso-harness/daily-chess-harness.git
   cd daily-chess-harness
   ```

2. Vá para o ponto de partida desta aula. O git avisa "detached HEAD": é normal, quer dizer só que você está num
   marcador, e não numa branch.

   ```bash
   git checkout aula-1.3
   ```

3. Copie as ferramentas do curso para fora do repositório, numa pasta só delas, e deixe o script pronto para rodar
   (o `chmod +x` dá a permissão de execução).

   ```bash
   cp -R ferramentas ~/curso-harness-ferramentas
   chmod +x ~/curso-harness-ferramentas/rodar-ia.sh
   ```

4. Crie o atalho `rodar-ia.sh`, para chamar o script de qualquer pasta. A linha vai para o arquivo de configuração do
   seu terminal; no Linux e no WSL, troque `~/.zshrc` por `~/.bashrc`. O atalho só vale nos terminais abertos depois:
   abra um terminal novo.

   ```bash
   echo 'alias rodar-ia.sh="$HOME/curso-harness-ferramentas/rodar-ia.sh"' >> ~/.zshrc
   ```

5. Proteja o git do seu computador (o porquê está logo abaixo). Vale para todos os seus projetos, e não muda nada no
   uso normal do git.

   ```bash
   git config --global safe.bareRepository explicit
   ```

**Por que copiar as ferramentas para fora do repositório?** A IA vai trabalhar dentro do repositório e pode mudar
qualquer arquivo dele. Se o script que a vigia ficasse lá, ela poderia mudá-lo, e a mudança rodaria no seu computador
na vez seguinte. Por isso a cópia é feita agora, antes de a IA tocar no repositório, e o script se recusa a rodar se
estiver dentro da pasta em que a IA trabalha.

**E a linha do `git config`?** Ela faz o git do seu computador ignorar pastas que se parecem com um repositório "bare"
(sem a pasta `.git`), a não ser que você peça. Sem ela, um código deixado pela IA na pasta da rodada poderia virar um
repositório desses, e o git que o seu terminal roda sozinho leria a configuração escrita pela IA. Precisa do git 2.38
ou mais novo (`git --version`). Sem a linha, ou com um git mais antigo, o script não roda. No WSL, o Ubuntu 24.04 já
traz um git novo o bastante; o 22.04 traz o 2.34, e é preciso atualizar o git antes (pelo PPA `git-core`).

6. Teste, numa pasta vazia fora do repositório. O `mkdir -p` cria a pasta; o `rodar-ia.sh` sobe o contêiner, manda o
   pedido à IA e mostra a resposta.

   ```bash
   mkdir -p ~/curso-harness-teste && cd ~/curso-harness-teste
   rodar-ia.sh "Responda apenas: ok"
   ```

Na primeira vez, o script prepara a imagem: são cerca de 2,6 GB, porque ela traz um navegador para os testes de tela
(aula 4.2), e a preparação demora alguns minutos, conforme a sua internet. Se a IA responder "ok", o ambiente está
pronto.

## O modelo

Padrão: **DeepSeek V4.1 Flash**, grátis no OpenCode (`opencode/deepseek-v4.1-flash-free`), sem chave. Não precisa
configurar nada: o script já usa esse modelo.

- O plano grátis tem limite, e ele varia: nas gravações do curso, num dia deu para duas rodadas; em outro, acabou no
  meio da primeira ("Free usage limit reached"). Comece as rodadas grandes com o dia livre, e, se acabar, continue no
  dia seguinte.
- No plano grátis, o que você envia pode ser usado para treinar o modelo. **Nunca use código de cliente, senha ou
  chave** com ele. O jogo do curso é público e não tem segredo.

### Trocar para o provedor pago (opcional)

O mesmo modelo, num provedor pago, não tem o limite do grátis. Nas rodadas do curso, uma rodada custou de US$ 0,07 a
US$ 0,38. Exemplo com a DeepInfra: crie uma conta e uma chave de API no site dela. Depois, **no mesmo terminal em que
vai rodar o curso**:

1. Guarde a chave numa variável, sem que ela apareça na tela nem fique no histórico do terminal. Depois de dar Enter,
   **o terminal parece travado: é ele esperando a chave.** Cole a chave e dê Enter de novo. Nada aparece, de
   propósito.

   ```bash
   read -rs DEEPINFRA_API_KEY
   ```

2. Entregue a chave aos programas que este terminal abrir (o script a passa só para a rodada da IA, e nunca para o
   `servir` nem para o `terminal`).

   ```bash
   export DEEPINFRA_API_KEY
   ```

3. Diga ao script para usar o modelo pago.

   ```bash
   export MODELO=deepinfra/deepseek-ai/DeepSeek-V4.1-Flash-1017
   ```

No provedor pago, a resposta pode demorar: se ele estiver cheio, aparece "Model busy, retry later", e o OpenCode tenta
de novo sozinho. Não interrompa; numa rodada curta do curso, o "ok" levou quase 3 minutos.

**Isso vale só para este terminal.** Num terminal novo, o script volta ao modelo grátis, sem avisar. Para saber qual
está valendo: `echo "$MODELO"` (vazio quer dizer o grátis). Para voltar ao grátis no mesmo terminal:
`unset MODELO DEEPINFRA_API_KEY`. Não grave a chave no `~/.zshrc` nem em arquivo do projeto: a IA lê a pasta do projeto,
e um arquivo de configuração guarda a chave em texto aberto.

**Durante a rodada, a IA vê a chave**, e pode gravá-la num arquivo e fazer commit. Por isso: crie uma chave só para o
curso; se o provedor permitir, ponha um limite de gasto nela; antes de publicar, procure a chave no histórico, no
terminal do contêiner (`git log --all -p | grep -c "o começo da sua chave"` tem que dar 0); e apague a chave no site do
provedor quando terminar o curso.

## Segurança

- Rode o script sempre de dentro da pasta do projeto: uma pasta vazia (rodada nova) ou a pasta de um projeto com git.
  Em outra pasta com arquivos, ele pergunta antes; e recusa qualquer pasta que contenha a sua pasta pessoal.
- A IA trabalha solta dentro do contêiner, mas o contêiner só vê a pasta atual e a internet. A sua pasta pessoal, as
  chaves SSH, os outros projetos e os programas que rodam no seu computador (bancos de dados, servidores) não existem
  para ela.

## O que roda no seu computador

A IA não enxerga o seu computador, mas escreve na pasta do projeto. Um script, um pacote do npm ou um hook do git que
ela deixe ali roda com as suas permissões **se você rodar no seu computador**. Por isso:

- **Na pasta do projeto, no seu computador, rode só o `rodar-ia.sh`.** Testes, npm e todo o git (branch, commit, diff,
  log): no terminal do contêiner, com `rodar-ia.sh terminal`.
- **Para publicar no GitHub, use `rodar-ia.sh publicar`**, por exemplo
  `rodar-ia.sh publicar https://github.com/SEU-USUARIO/daily-chess-harness.git meu-jogo`. É o único git que roda no seu
  computador: ele confere a pasta `.git` antes e publica sem rodar hook nenhum. As suas credenciais do GitHub ficam
  fora do contêiner.
- **Enquanto o script estiver rodando, não abra outro terminal nem o editor na pasta do projeto.** Alguns terminais e
  editores rodam o git sozinhos, só para mostrar a branch. Durante o uso, a IA pode mexer na pasta `.git`, e esse git
  automático rodaria o que ela deixou. Numa pasta sem git (rodada nova), o repositório que a IA criar fica só dentro do
  contêiner e some no fim.
- **Depois do uso, o script protege o que o git do seu computador leria sozinho.** Dentro do contêiner, a
  configuração do git e a pasta `.git/hooks` ficam só para leitura, e os hooks do projeto (`.githooks`, aula 3.3) ligam só lá dentro. No fim de cada uso, o script confere a pasta `.git`
  e avisa o que estiver fora do padrão; o que dá para pôr de lado, ele renomeia (sem apagar). Se aparecer o aviso,
  não rode git na pasta; numa pasta de rodada, o mais simples é apagá-la. Num projeto seu que já tenha hook próprio
  em `.git/hooks` ou configuração fora da lista do script, o aviso aparece em todo uso: use o curso num clone do
  repositório do curso, não num projeto seu.
- **No editor, abra o projeto em modo restrito.** No VS Code, responda que não confia na pasta: assim ele não roda
  tarefas nem extensões que venham dela.
- **Não ligue os hooks do projeto no seu computador** (`git config core.hooksPath` fora do contêiner): hook é
  programa, e a IA pode mudá-lo.
