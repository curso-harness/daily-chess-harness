#!/usr/bin/env bash
# Roda a IA (OpenCode) dentro de um contêiner que só enxerga a pasta atual.
#
# Uso, sempre de dentro da pasta do projeto:
#   rodar-ia.sh "pedido"              a IA trabalha sozinha no pedido (limite de 30 minutos)
#   rodar-ia.sh servir                abre o jogo em http://localhost:5199
#   rodar-ia.sh terminal              terminal dentro do contêiner (testes, npm e todo o git)
#   rodar-ia.sh publicar URL NOME...  publica branches ou marcadores no seu repositório
#                                     (o único git que roda no seu computador)
#
# Este script fica FORA de qualquer projeto (~/curso-harness-ferramentas): a IA
# pode mudar tudo o que está no projeto, e não pode mudar o que a vigia.
# Modelo: grátis por padrão. Para usar outro, defina MODELO antes, por exemplo:
#   MODELO=deepinfra/deepseek-ai/DeepSeek-V4.1-Flash-1017 rodar-ia.sh "pedido"
# (nesse caso, a chave do provedor vem da variável DEEPINFRA_API_KEY, se existir).
set -euo pipefail

FERRAMENTAS="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
AQUI="$(pwd -P)"
IMAGEM="curso-harness-ia:2.4.1-r5"   # muda o final quando o Dockerfile ou a entrada mudarem
MODELO="${MODELO:-opencode/deepseek-v4.1-flash-free}"
LIMITE="${LIMITE:-30m}"
PORTA=5199

if [ "$#" -eq 0 ]; then
  sed -n '2,15p' "$0"
  exit 1
fi

recusar() { echo "Recusado: $1" >&2; exit 1; }

# Segurança 1: a IA enxerga tudo o que está na pasta atual. Por isso, só roda
# numa pasta vazia (rodada nova) ou na pasta de um projeto com git.
[ "$AQUI" = "/" ] && recusar "não rode na raiz do disco."
case "$HOME/" in
  "$AQUI"/*) recusar "$AQUI contém a sua pasta pessoal. Rode dentro da pasta do projeto." ;;
esac

# Segurança 2: as ferramentas ficam fora da pasta que a IA enxerga. Se ela
# pudesse mudar este script, a mudança rodaria no seu computador na vez seguinte.
case "$FERRAMENTAS/" in
  "$AQUI"/*) recusar "este script está dentro da pasta atual. Copie a pasta ferramentas para ~/curso-harness-ferramentas (veja o LEIA-ME) e use a cópia." ;;
esac
case "$AQUI/" in
  "$FERRAMENTAS"/*) recusar "não rode dentro da pasta das ferramentas." ;;
esac

# .git vazia: o ponto de montagem que fica no seu computador depois de um uso numa
# pasta sem git (ver o tmpfs abaixo). O git do seu computador ignora uma .git vazia.
# Ela nunca é apagada: outro contêiner do curso pode estar usando a mesma pasta.
git_vazia() { [ -d .git ] && [ ! -L .git ] && [ -z "$(ls -A .git)" ]; }
for item in .git .git/config .git/hooks; do
  [ -L "$item" ] && recusar "$item é um link simbólico. Confira o projeto antes."
done
if [ -e .git ] && [ ! -d .git ]; then
  recusar ".git aqui é um arquivo, não uma pasta (worktree ou submódulo). Use a pasta principal do projeto."
fi
tinha_git=0
if [ -d .git ] && ! git_vazia; then
  [ -f .git/config ] || recusar ".git sem o arquivo config. Confira o projeto antes."
  tinha_git=1
fi

# Segurança 3: depois de cada uso, confere o que o git do seu computador
# rodaria sozinho nesta pasta (hooks, programas na configuração, repositórios
# escondidos). Alguns terminais rodam o git sozinhos, só para mostrar a branch.
# O que estiver fora do padrão vai para o lado: renomeado, nada apagado.
agora() { date +%Y%m%d%H%M%S; }
# O disco padrão do Mac não diferencia maiúsculas: para o git, "head" vale como
# HEAD e ".GIT" como ".git". Por isso as buscas usam -iname.
# Tira o HEAD de uma pasta de repositório: sem ele, o git não a reconhece mais.
desligar_repo() {
  local cabeca
  while IFS= read -r -d '' cabeca; do
    mv "$cabeca" "$cabeca-bloqueado-$(agora)"
  done < <(find "$1" -maxdepth 1 -iname HEAD \( -type f -o -type l \) -print0 2>/dev/null)
}
# Pergunta ao próprio git do seu computador se ele vê um repositório nesta pasta,
# sem deixar rodar nada: rev-parse não roda hook nem fsmonitor, e as opções da
# linha de comando vencem a configuração da pasta. Responde a pasta do
# repositório, ou nada.
repo_visto_pelo_git() {
  (cd "$AQUI" && env -u GIT_DIR -u GIT_WORK_TREE -u GIT_COMMON_DIR -u GIT_INDEX_FILE \
    GIT_CEILING_DIRECTORIES="$(dirname "$AQUI")" \
    git -c safe.bareRepository=all -c core.fsmonitor=false -c core.hooksPath=/dev/null \
    rev-parse --absolute-git-dir 2>/dev/null) || true
}
conferir_git() {
  local problemas=0 item chave valor v visto esperado tentativa
  # Repositório dentro do projeto: o git do seu computador entraria nele.
  while IFS= read -r -d '' item; do
    echo "Atenção: repositório escondido dentro do projeto: $item" >&2
    mv "$item" "$item-bloqueado-$(agora)"
    problemas=1
  done < <(find . -ipath ./.git -prune -o \( -iname .git -o -iname .gitmodules \) -print0 2>/dev/null)
  # Repositório "bare" (HEAD, objects e refs juntos), inclusive na própria pasta do
  # projeto: com a .git vazia, o git do seu computador o usaria, com a configuração
  # que a IA escreveu ali. Inclui as pastas renomeadas acima.
  while IFS= read -r -d '' item; do
    item="$(dirname "$item")"
    if [ -d "$item/objects" ] && [ -d "$item/refs" ]; then
      echo "Atenção: pasta com cara de repositório do git: $item" >&2
      desligar_repo "$item"
      problemas=1
    fi
  done < <(find . -ipath ./.git -prune -o -iname HEAD \( -type f -o -type l \) -print0 2>/dev/null)
  for item in .git .git/config .git/hooks; do
    if [ -L "$item" ]; then
      echo "Atenção: $item virou link simbólico." >&2
      mv "$item" "$item-bloqueado-$(agora)"
      problemas=1
    fi
  done
  # A prova final é do próprio git: ele tem que ver o repositório esperado (a .git
  # do projeto) ou nenhum. Se vir outro, o HEAD dele sai, e a pergunta se repete.
  esperado=""
  if [ "$tinha_git" = 1 ]; then esperado="$AQUI/.git"; fi
  for tentativa in 1 2 3 4 5; do
    visto="$(repo_visto_pelo_git)"
    if [ -n "$visto" ] && [ -d "$visto" ]; then visto="$(cd "$visto" && pwd -P)"; fi
    [ "$visto" = "$esperado" ] && break
    echo "Atenção: o git do seu computador vê um repositório inesperado: ${visto:-(nenhum)}" >&2
    problemas=1
    case "$visto/" in
      "$AQUI"/*) desligar_repo "$visto" ;;
      *) break ;;
    esac
  done
  { [ -d .git ] && ! git_vazia; } || return "$problemas"
  # Arquivos que mandam o git ler a configuração de outro lugar.
  for item in .git/commondir .git/config.worktree; do
    if [ -e "$item" ]; then
      echo "Atenção: $item não existe num projeto comum." >&2
      mv "$item" "$item-bloqueado-$(agora)"
      problemas=1
    fi
  done
  while IFS= read -r -d '' item; do
    echo "Atenção: hook do git fora do padrão: $item" >&2
    problemas=1
  done < <(find .git/hooks -type f ! -name '*.sample' -print0 2>/dev/null)
  # Só chaves conhecidas e sem programa. Lida de fora da pasta, sem o git
  # "entrar" no projeto.
  while IFS= read -r chave; do
    case "$chave" in
      core.repositoryformatversion|core.filemode|core.bare|core.logallrefupdates) ;;
      core.ignorecase|core.precomposeunicode|core.symlinks|core.autocrlf|core.eol) ;;
      remote.*.fetch) ;;
      remote.*.url|remote.*.pushurl)
        valor="$(cd / && git config --file "$AQUI/.git/config" --get-all "$chave" 2>/dev/null || true)"
        while IFS= read -r v; do
          case "$v" in
            https://*|git@*) ;;
            *) echo "Atenção: endereço de remoto fora do padrão em $chave" >&2; problemas=1 ;;
          esac
        done <<< "$valor"
        ;;
      branch.*.remote|branch.*.merge|branch.*.rebase) ;;
      user.name|user.email|pull.rebase|pull.ff|push.default|init.defaultbranch) ;;
      extensions.objectformat) ;;
      *) echo "Atenção: configuração do git fora do padrão: $chave" >&2; problemas=1 ;;
    esac
  done < <(cd / && git config --file "$AQUI/.git/config" --name-only --list 2>/dev/null || echo "(config ilegível)")
  return "$problemas"
}
depois_do_conteiner() {
  conferir_git && return 0
  # Repositório criado pela IA nesta rodada e fora do padrão: vai inteiro para o lado.
  if [ "$tinha_git" = 0 ] && [ -d .git ] && ! git_vazia; then
    item=".git-bloqueado-$(agora)"
    mv .git "$item"
    desligar_repo "$item"
  fi
  echo >&2
  echo "Esta pasta tem algo que o git do seu computador rodaria (apontado acima). O que dava para" >&2
  echo "pôr de lado foi renomeado; nada foi apagado. Não rode git aqui no seu computador até conferir." >&2
  echo "Na dúvida, numa pasta de rodada, apague a pasta inteira." >&2
  return 3
}

# O git do seu computador precisa estar protegido contra repositórios "bare"
# (passo do LEIA-ME). Sem isso, o script não roda: fecha em vez de abrir.
versao_git="$(cd / && git --version | awk '{ print $3 }')"
IFS=. read -r git_maior git_menor _ <<< "$versao_git"
if [ "${git_maior:-0}" -lt 2 ] || { [ "${git_maior:-0}" -eq 2 ] && [ "${git_menor:-0}" -lt 38 ]; }; then
  recusar "o git do seu computador é o $versao_git; o curso precisa do 2.38 ou mais novo (veja o LEIA-ME)."
fi
if [ "$(cd / && git config --global --get safe.bareRepository 2>/dev/null || true)" != "explicit" ]; then
  recusar "falta um passo do LEIA-ME, que protege o git do seu computador: git config --global safe.bareRepository explicit"
fi

if [ "$1" = "publicar" ]; then
  # O único git no seu computador: confere a pasta .git e publica sem rodar
  # hook nenhum. As suas credenciais do GitHub nunca entram no contêiner.
  [ "$#" -ge 3 ] || recusar "uso: rodar-ia.sh publicar URL-DO-SEU-REPOSITÓRIO NOME [NOME...]"
  [ "$tinha_git" = 1 ] || recusar "publicar só funciona na pasta de um projeto com git."
  url="$2"; shift 2
  case "$url" in
    https://*|git@*) ;;
    *) recusar "o endereço precisa começar com https:// ou git@." ;;
  esac
  conferir_git || recusar "a pasta .git tem algo fora do padrão (veja acima). Publicação parada."
  # O git trata a URL como nome de remoto, se existir um com esse nome.
  if (cd / && git config --file "$AQUI/.git/config" --name-only --list) |
      awk -v p="remote.$url." 'index($0, p) == 1 { achou = 1 } END { exit !achou }'; then
    recusar "existe um remoto chamado \"$url\"; o push iria para o endereço dele, não para o que você digitou."
  fi
  refs=()
  for nome in "$@"; do
    if git show-ref --verify --quiet "refs/heads/$nome"; then
      refs+=("refs/heads/$nome:refs/heads/$nome")
    elif git show-ref --verify --quiet "refs/tags/$nome"; then
      refs+=("refs/tags/$nome:refs/tags/$nome")
    else
      recusar "não achei a branch nem o marcador \"$nome\"."
    fi
  done
  exec git -c core.hooksPath=/dev/null -c core.fsmonitor=false -c safe.bareRepository=explicit push "$url" "${refs[@]}"
fi

# Pasta com arquivos e sem git (por exemplo, a pasta de uma rodada que já
# terminou): pergunta antes, mostrando quantos itens a IA vai ver.
itens=$(ls -A | { if git_vazia; then grep -vx .git || true; else cat; fi; } | wc -l | tr -d ' ')
if [ "$itens" -gt 0 ] && [ "$tinha_git" = 0 ] && [ "${CONFIRMAR:-}" != "1" ]; then
  echo "Atenção: $AQUI tem $itens itens e não é um projeto com git."
  echo "Tudo o que está nela fica visível dentro do contêiner."
  resposta=""
  if { : < /dev/tty; } 2>/dev/null; then
    printf "Continuar nesta pasta? [s/N] " > /dev/tty
    read -r resposta < /dev/tty || true
  fi
  [ "$resposta" = "s" ] || [ "$resposta" = "S" ] || recusar "use uma pasta vazia ou a pasta do projeto (ou CONFIRMAR=1 para pular a pergunta)."
fi

if ! docker image inspect "$IMAGEM" >/dev/null 2>&1; then
  echo "Preparando a imagem do curso (só na primeira vez)..."
  docker build -t "$IMAGEM" "$FERRAMENTAS"
fi

# Só a pasta atual entra no contêiner. A casa do usuário é nova a cada rodada
# (some no fim), para uma rodada não herdar a memória da outra.
# A entrada do contêiner fecha a rede local (o seu computador e o roteador) e
# depois roda tudo como usuário comum. Para isso, ela precisa do NET_ADMIN só no
# começo; o usuário comum não tem como usá-lo.
# --init: um processo pequeno (tini) repassa o Ctrl+C, mesmo sem terminal, ao grupo
# inteiro de processos (o servidor do jogo é neto do processo do contêiner).
BASE=(--rm -i --init -e TINI_KILL_PROCESS_GROUP=1 --cap-add NET_ADMIN
  -v "$AQUI:/projeto" -w /projeto
  --tmpfs /home/node:exec,uid=1000,gid=1000
  -e HOME=/home/node)
if [ -t 0 ] && [ -t 1 ]; then
  BASE+=(-t)
fi
# Num projeto com git, a IA faz commits, mas não muda a configuração do git nem
# os hooks da pasta .git: é o que o git do seu computador leria e rodaria. A
# pasta .git entra presa no lugar, para não ser trocada por outra.
if [ "$tinha_git" = 1 ]; then
  mkdir -p .git/hooks
  BASE+=(-v "$AQUI/.git:/projeto/.git"
    -v "$AQUI/.git/config:/projeto/.git/config:ro"
    -v "$AQUI/.git/hooks:/projeto/.git/hooks:ro")
fi
# Pasta sem git (rodada nova): se a IA criar um repositório, ele fica só dentro
# do contêiner e some no fim. Assim, o git do seu computador nunca lê, nem
# durante a rodada, uma configuração escrita por ela. No seu computador, sobra
# uma pasta .git vazia (o ponto de montagem), que o git do seu computador ignora.
if [ "$tinha_git" = 0 ]; then
  BASE+=(--tmpfs /projeto/.git:uid=1000,gid=1000)
fi
# Commits feitos dentro do contêiner (pela IA ou por você, no modo terminal)
# saem com esta identidade, para ficar claro no histórico o que veio de lá.
BASE+=(-e "GIT_AUTHOR_NAME=${GIT_AUTHOR_NAME:-IA no conteiner}"
  -e "GIT_AUTHOR_EMAIL=${GIT_AUTHOR_EMAIL:-ia@conteiner.invalid}"
  -e "GIT_COMMITTER_NAME=${GIT_COMMITTER_NAME:-IA no conteiner}"
  -e "GIT_COMMITTER_EMAIL=${GIT_COMMITTER_EMAIL:-ia@conteiner.invalid}")
# safe.directory: a pasta vem do seu computador, com outro dono; sem isto, o git
# recusa trabalhar nela. core.hooksPath: os hooks do projeto (.githooks, aula
# 3.3) ligam só aqui dentro; no seu computador, ficam desligados.
BASE+=(-e GIT_CONFIG_COUNT=2
  -e GIT_CONFIG_KEY_0=safe.directory -e GIT_CONFIG_VALUE_0=/projeto
  -e GIT_CONFIG_KEY_1=core.hooksPath -e GIT_CONFIG_VALUE_1=/projeto/.githooks)

# Ctrl+C para o contêiner, mas não este script: a conferência do fim sempre roda.
trap ':' INT
status=0
case "$1" in
  servir)
    docker run "${BASE[@]}" -p "127.0.0.1:$PORTA:$PORTA" "$IMAGEM" bash -c '
      if [ -f package.json ] && grep -q "\"dev\"" package.json; then
        npm install && npm run dev -- --host 0.0.0.0 --port '"$PORTA"'
      else
        npx --yes http-server -p '"$PORTA"' -c-1
      fi' || status=$?
    ;;
  terminal)
    docker run "${BASE[@]}" "$IMAGEM" bash || status=$?
    ;;
  *)
    # A chave do provedor pago (se houver) entra só na rodada da IA.
    if [ -n "${DEEPINFRA_API_KEY:-}" ]; then
      BASE+=(-e DEEPINFRA_API_KEY)
    fi
    inicio=$(date +%s)
    docker run "${BASE[@]}" "$IMAGEM" \
      timeout "$LIMITE" opencode run --standalone --auto -m "$MODELO" "$1" || status=$?
    fim=$(date +%s)
    echo
    echo "Tempo da rodada: $(( (fim - inicio) / 60 )) min $(( (fim - inicio) % 60 )) s"
    [ "$status" -eq 124 ] && echo "A rodada foi cortada no limite de $LIMITE."
    ;;
esac
trap - INT
depois_do_conteiner || exit $?
exit "$status"
