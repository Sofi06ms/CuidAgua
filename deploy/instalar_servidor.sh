#!/usr/bin/env bash
# Instala o actualiza CuidAgua en un servidor Linux (Ubuntu 22.04/24.04, x86 o ARM),
# por ejemplo la VM gratuita de Oracle Cloud. Desde la raíz del repo clonado:
#
#   bash deploy/instalar_servidor.sh [DOMINIO] [CORREO]
#
# - DOMINIO (opcional): si no se da, se usa <ip-publica>.sslip.io, que apunta solo a la IP.
# - CORREO  (opcional): correo para Let's Encrypt (avisos de vencimiento del certificado).
#
# Se puede volver a ejecutar para actualizar: conserva datos, contraseñas y certificados.
set -euo pipefail

RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_PROD="$RAIZ/deploy/.env.prod"
CREDENCIALES="$RAIZ/deploy/credenciales.txt"
COMPOSE=(sudo docker compose -f "$RAIZ/backend/docker-compose.yml" -f "$RAIZ/deploy/docker-compose.prod.yml" --env-file "$ENV_PROD")

paso() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
aleatorio() { openssl rand -hex "${1:-24}"; }

# ---------------------------------------------------------------- 1. Docker
if ! command -v docker >/dev/null 2>&1; then
  paso "Instalando Docker"
  curl -fsSL https://get.docker.com | sudo sh
fi
sudo systemctl enable --now docker >/dev/null

# ---------------------------------------------------------------- 2. Firewall del sistema (imágenes de Oracle traen iptables cerrado)
paso "Abriendo los puertos 80 y 443 en el firewall del sistema"
for puerto in 80 443; do
  if ! sudo iptables -C INPUT -p tcp --dport "$puerto" -j ACCEPT 2>/dev/null; then
    sudo iptables -I INPUT 1 -p tcp --dport "$puerto" -j ACCEPT
  fi
done
if ! sudo iptables -C INPUT -p udp --dport 443 -j ACCEPT 2>/dev/null; then
  sudo iptables -I INPUT 1 -p udp --dport 443 -j ACCEPT
fi
if command -v netfilter-persistent >/dev/null 2>&1; then
  sudo netfilter-persistent save >/dev/null 2>&1 || true
fi

# ---------------------------------------------------------------- 3. Configuración de producción (solo se crea la primera vez)
IP_PUBLICA="$(curl -fsS https://api.ipify.org || curl -fsS https://ifconfig.me)"
if [[ ! -f "$ENV_PROD" ]]; then
  paso "Generando deploy/.env.prod con contraseñas aleatorias"
  DOMINIO="${1:-${IP_PUBLICA//./-}.sslip.io}"
  CORREO="${2:-admin@${DOMINIO}}"
  umask 077
  cat > "$ENV_PROD" <<EOF
# Generado por deploy/instalar_servidor.sh. NO subir a Git.
DOMINIO=$DOMINIO
CORREO_CERTIFICADO=$CORREO
POSTGRES_PASSWORD=$(aleatorio)
KEYCLOAK_ADMIN_PASSWORD=$(aleatorio)
KEYCLOAK_ADMIN_CLIENT_SECRET=$(aleatorio 32)
EOF
fi
set -a; source "$ENV_PROD"; set +a

# ---------------------------------------------------------------- 4. Levantar todo
paso "Construyendo y levantando PostgreSQL, Keycloak, la API y Caddy (la primera vez tarda varios minutos)"
"${COMPOSE[@]}" up -d --build

paso "Esperando a que Keycloak esté listo"
for _ in $(seq 1 60); do
  estado="$(sudo docker inspect -f '{{.State.Health.Status}}' "$("${COMPOSE[@]}" ps -q keycloak)" 2>/dev/null || true)"
  [[ "$estado" == "healthy" ]] && break
  sleep 5
done

# ---------------------------------------------------------------- 5. Secretos de producción en Keycloak
paso "Aplicando el secreto del cliente y contraseñas nuevas en Keycloak"
KCADM=("${COMPOSE[@]}" exec -T keycloak /opt/keycloak/bin/kcadm.sh)
"${KCADM[@]}" config credentials --server http://localhost:8180 --realm master \
  --user admin --password "$KEYCLOAK_ADMIN_PASSWORD" >/dev/null

ID_CLIENTE="$("${KCADM[@]}" get clients -r cuidagua -q clientId=cuidagua-api --fields id --format csv --noquotes | tr -d '\r' | head -n1)"
"${KCADM[@]}" update "clients/$ID_CLIENTE" -r cuidagua -s "secret=$KEYCLOAK_ADMIN_CLIENT_SECRET"

# Las cuentas de prueba del README tienen contraseñas públicas: en el servidor se reemplazan.
if [[ ! -f "$CREDENCIALES" ]]; then
  umask 077
  {
    echo "# Cuentas de CuidAgua en https://$DOMINIO (generado por instalar_servidor.sh). NO compartir en público."
    for usuario in admin1 personal1 ciudadano1 maria.gonzalez laura.mendez; do
      echo "$usuario $(openssl rand -base64 12 | tr -d '/+=' | cut -c1-12)"
    done
  } > "$CREDENCIALES"
fi
while read -r usuario clave; do
  [[ -z "${usuario:-}" || "$usuario" == \#* ]] && continue
  "${KCADM[@]}" set-password -r cuidagua --username "$usuario" --new-password "$clave" 2>/dev/null \
    || echo "  (no existe el usuario $usuario; se omite)"
done < "$CREDENCIALES"

# ---------------------------------------------------------------- 6. Comprobación
paso "Esperando a la API y al certificado HTTPS"
for _ in $(seq 1 60); do
  if curl -fsS "https://$DOMINIO/actuator/health" 2>/dev/null | grep -q UP; then
    OK=1; break
  fi
  sleep 5
done

echo
if [[ "${OK:-0}" == 1 ]]; then
  printf '\033[1;32mCuidAgua está en línea.\033[0m\n'
else
  printf '\033[1;33mLos contenedores están arriba, pero https://%s aún no responde.\033[0m\n' "$DOMINIO"
  echo "Revisa que la VCN de Oracle permita los puertos 80 y 443 (paso 3 de docs/DESPLIEGUE_NUBE.md)"
  echo "y mira los registros con: sudo docker compose -f backend/docker-compose.yml -f deploy/docker-compose.prod.yml --env-file deploy/.env.prod logs caddy api"
fi
echo
echo "  API pública:  https://$DOMINIO/api"
echo "  Salud:        https://$DOMINIO/actuator/health"
echo
echo "  Compila la app y el panel con:"
echo "    --dart-define=API_URL=https://$DOMINIO/api"
echo
echo "  Cuentas (también en deploy/credenciales.txt):"
grep -v '^#' "$CREDENCIALES" | sed 's/^/    /'
