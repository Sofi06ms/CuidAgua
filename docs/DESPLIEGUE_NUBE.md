# Despliegue de CuidAgua en la nube (24/7, con HTTPS)

Con esta guía CuidAgua queda en internet todo el tiempo, sin depender de ninguna computadora del equipo:

| Parte | Dónde corre | Costo |
|---|---|---|
| PostgreSQL 16, Keycloak 26, API Spring Boot | VM **Always Free** de Oracle Cloud (Docker Compose) | Gratis |
| Certificado HTTPS | Caddy + Let's Encrypt, en la misma VM | Gratis |
| App ciudadana y panel (Flutter web / PWA) | Netlify | Gratis |

El código del proyecto **no cambia**. En el servidor se usan los mismos `backend/docker-compose.yml` y `Dockerfile`, más tres archivos de `deploy/`:

- `docker-compose.prod.yml`: se suma al Compose original. Agrega Caddy (HTTPS), deja PostgreSQL, Keycloak y la API solo en la red interna, persiste los datos de Keycloak y exige secretos de producción.
- `Caddyfile`: proxy HTTPS hacia la API con encabezados de seguridad.
- `instalar_servidor.sh`: instala Docker, abre el firewall, genera contraseñas aleatorias, levanta todo y reemplaza el secreto y las contraseñas públicas de prueba en Keycloak.

Los secretos se generan **en el servidor** (`deploy/.env.prod` y `deploy/credenciales.txt`) y Git los ignora.

## 1. Crear la cuenta de Oracle Cloud

1. Ir a https://cloud.oracle.com/free → **Start for free**.
2. Elegir la **Home Region** (por ejemplo, *Mexico Central (Querétaro)* o *US West (Phoenix)*). No se puede cambiar después.
3. Verificar con tarjeta. Mientras se usen solo recursos *Always Free* no hay cargos.

## 2. Crear la máquina virtual

1. Menú ☰ → **Compute → Instances → Create instance**.
2. **Name:** `cuidagua`.
3. **Image:** *Canonical Ubuntu 24.04*.
4. **Shape:** *Ampere → VM.Standard.A1.Flex*, con **2 OCPU y 12 GB** (dentro del nivel gratuito). Si dice *Out of capacity*, intentar más tarde o con 1 OCPU y 6 GB.
5. **Networking:** dejar la VCN nueva y marcar **Assign a public IPv4 address**.
6. **Add SSH keys → Generate a key pair for me → Save private key**. Guardar el archivo `.key`.
7. **Create** y esperar a que diga *Running*. Copiar la **Public IP address**.

## 3. Abrir los puertos 80 y 443

1. En la instancia, entrar a la **Subnet** → **Security Lists** → *Default Security List*.
2. **Add Ingress Rules**, dos veces:
   - Source CIDR `0.0.0.0/0`, IP Protocol TCP, Destination Port `80`.
   - Source CIDR `0.0.0.0/0`, IP Protocol TCP, Destination Port `443`.

No se abren 5432, 8080 ni 8180: la base, Keycloak y la API no quedan expuestas directamente.

## 4. Conectarse e instalar

Desde PowerShell en Windows, en la carpeta donde quedó la llave:

```powershell
ssh -i .\ssh-key-AAAA-MM-DD.key ubuntu@IP_PUBLICA
```

(Si Windows se queja de los permisos de la llave: clic derecho → Propiedades → Seguridad → dejar solo a tu usuario.)

Ya en el servidor:

```bash
git clone -b develop https://github.com/Sofi06ms/CuidAgua.git
cd CuidAgua
bash deploy/instalar_servidor.sh
```

La primera vez tarda entre 5 y 15 minutos porque compila la API. Al final muestra:

- la **URL pública de la API**: `https://<ip-con-guiones>.sslip.io/api` (sslip.io es un DNS gratuito que apunta a la IP del servidor);
- las **cuentas nuevas** (`admin1`, `personal1`, `ciudadano1`…) con sus contraseñas, guardadas en `deploy/credenciales.txt`.

Comprobación desde cualquier navegador: `https://<dominio>/actuator/health` debe responder `{"status":"UP"}`.

> **Dominio propio (opcional):** con un subdominio gratuito de DuckDNS (o uno comprado) apuntando a la IP, se ejecuta `bash deploy/instalar_servidor.sh cuidagua.duckdns.org tu@correo.com` antes de la primera instalación, o se edita `DOMINIO` en `deploy/.env.prod` y se vuelve a ejecutar el script.

## 5. Publicar la app y el panel (Netlify)

En la computadora de desarrollo, en la raíz del repo:

```powershell
flutter build web --release -t lib/main.dart --dart-define=API_URL=https://<dominio>/api
```

1. Entrar a https://app.netlify.com/drop e iniciar sesión.
2. Arrastrar la carpeta `build\web`. Netlify da un link `https://<nombre>.netlify.app`: esa es la **app ciudadana**, instalable como PWA.
3. En **Site configuration → Change site name** se puede poner, por ejemplo, `cuidagua-app`.

Para el **panel**, repetir con `-t lib/main_admin.dart` y arrastrar `build\web` como **otro sitio** (por ejemplo, `cuidagua-panel`).

Para actualizar un sitio después: en Netlify, abrir el sitio → **Deploys** → arrastrar de nuevo la carpeta `build\web`.

## 6. APK con la API en la nube

```powershell
flutter build apk --release -t lib/main.dart --dart-define=API_URL=https://<dominio>/api
```

Como la dirección es fija y con HTTPS, el APK funciona en cualquier red.

## 7. Actualizar el servidor cuando cambie `develop`

```bash
cd ~/CuidAgua
git pull
bash deploy/instalar_servidor.sh
```

Conserva la base de datos, los usuarios, las contraseñas y el certificado.

## 8. Operación

Desde `~/CuidAgua` en el servidor:

```bash
# Estado de los contenedores
sudo docker compose -f backend/docker-compose.yml -f deploy/docker-compose.prod.yml --env-file deploy/.env.prod ps

# Registros de la API (Ctrl+C para salir)
sudo docker compose -f backend/docker-compose.yml -f deploy/docker-compose.prod.yml --env-file deploy/.env.prod logs -f api

# Respaldo de la base
sudo docker compose -f backend/docker-compose.yml -f deploy/docker-compose.prod.yml --env-file deploy/.env.prod \
  exec -T db pg_dump -U cuidagua -F c cuidagua > respaldo_$(date +%F).dump
```

Si la VM se reinicia, los contenedores vuelven a arrancar solos (`restart: unless-stopped`).

**No usar** `down -v`: borra la base de datos y los usuarios de Keycloak.
