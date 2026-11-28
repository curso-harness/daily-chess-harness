#!/bin/sh
# Entrada do contêiner do curso. Roda como root só para fechar a rede local,
# e depois passa para o usuário comum (node), sem nenhum poder de administrador.
set -eu

# A IA pode usar a internet (modelo, Lichess, npm), mas não a rede local:
# nem o seu computador (bancos, servidores, outros programas), nem o roteador.
servidor_dns="$(awk '/^nameserver/ { print $2; exit }' /etc/resolv.conf)"

iptables -A OUTPUT -o lo -j ACCEPT
iptables -A OUTPUT -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
if [ -n "$servidor_dns" ]; then
  iptables -A OUTPUT -d "$servidor_dns" -p udp --dport 53 -j ACCEPT
  iptables -A OUTPUT -d "$servidor_dns" -p tcp --dport 53 -j ACCEPT
fi
for rede in 10.0.0.0/8 172.16.0.0/12 192.168.0.0/16 169.254.0.0/16 100.64.0.0/10; do
  iptables -A OUTPUT -d "$rede" -j REJECT
done
# IPv6: só se o contêiner tiver IPv6. Toda saída por IPv6 é recusada (com IPv6
# global, a rede local também seria alcançável); a internet segue pelo IPv4. Se a
# regra falhar, o contêiner para (set -e), em vez de seguir com a rede aberta.
if [ -s /proc/net/if_inet6 ]; then
  ip6tables -A OUTPUT -o lo -j ACCEPT
  ip6tables -A OUTPUT -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
  ip6tables -A OUTPUT -j REJECT
fi

# Daqui para frente, usuário comum, sem como desfazer as regras acima.
exec setpriv --reuid=1000 --regid=1000 --init-groups \
  --inh-caps=-all --bounding-set=-all --no-new-privs "$@"
