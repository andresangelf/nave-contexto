# Agente temporal en el servidor de NAVE

29 de diciembre de 2026. **Reemplaza lo que `PLAN.md` dice de correr en la Mac** (fase 1, puente, secretos). Lo demás (modos sugerir/automático, candados, Houston, política) sigue igual. Estado: **nada instalado ni cambiado.** Es temporal, hasta que Houston sea el agente final.

Este archivo es público; los datos concretos del servidor (dirección, usuarios, servicios que ya corren) no se escriben aquí.

## 1. Resultado de la revisión en solo lectura

El servidor existe, es de Ángel y sirve, con dos cuidados fuertes:

1. **No se puede meter el agente de clientes en el Gateway de OpenClaw que ya corre ahí.** OpenClaw dice que un Gateway es una sola frontera de confianza, y ese ya tiene canales y herramientas de un asistente personal. Mezclar texto de clientes ahí mezclaría datos y permisos.
2. **La memoria es el límite.** Tiene 3,7 GB de RAM y poco más de 1 GB disponible, con swap en uso. Un segundo Gateway cabe, pero justo. Si el servidor se pone lento, se apaga primero el agente de NAVE.

Cumple lo demás: Node compatible, acceso solo con llave, firewall activo solo para la red privada, actualizaciones automáticas.

## 2. Qué se instala (lo más simple que sea seguro)

Un **usuario del sistema aparte, `nave`**, sin `sudo`, con su carpeta personal. Dentro:
- Su propia instalación de OpenClaw (para que actualizar uno no rompa al otro).
- Un Gateway con el agente `salas`, en el puerto **19789**, solo loopback.
- El puente (`puente.mjs`) como servicio de usuario.

No se instala Docker, no se abre ningún puerto, no se usa `tailscale serve` ni funnel, no hay canales ni plugins, y no se toca nada del otro usuario.

Límite honesto: el usuario existente tiene `sudo` sin contraseña, así que su asistente personal, con herramientas de shell, podría leer la carpeta de `nave`. Esto separa contra errores y movimientos laterales, no contra el otro usuario comprometido. Mientras dure, que ese asistente no use `sudo`.

## 3. Pasos (nada se ejecuta hasta que Ángel diga «adelante»)

```bash
# 1) Usuario aislado, sin sudo, con servicios que arrancan sin sesión abierta (como el usuario administrador)
sudo adduser --disabled-password --gecos "" nave
sudo loginctl enable-linger nave
sudo -iu nave
```
```bash
# 2) OpenClaw propio (antes: npm view openclaw version)
npm install -g --prefix ~/openclaw openclaw@latest --allow-scripts=openclaw
export PATH=$HOME/openclaw/bin:$PATH
openclaw --version
```
```bash
# 3) Configuración del agente (el repo es público, no lleva claves)
git clone https://github.com/andresangelf/nave-contexto ~/app
mkdir -p ~/.openclaw ~/.config/nave ~/.local/state/nave
cp ~/app/integracion-openclaw/openclaw/openclaw.json5 ~/.openclaw/openclaw.json
cp -r ~/app/integracion-openclaw/openclaw/workspace-salas ~/.openclaw/
openssl rand -hex 32 > ~/.config/nave/gateway.token && chmod 600 ~/.config/nave/gateway.token
# Poner ese token en ~/.openclaw/openclaw.json (gateway.auth.token). Después, la llave de OpenAI:
openclaw onboard --auth-choice openai-api-key     # llave dedicada de NAVE con límite de gasto
openclaw config validate && openclaw security audit
```
```bash
# 4) Gateway como servicio de usuario
openclaw gateway install --port 19789
openclaw gateway start && openclaw gateway status   # debe decir bind=loopback, puerto 19789
free -m                                              # medir memoria antes y después
```
```bash
# 5) Puente: solo cuando la nube tenga la tercera puerta y la política esté publicada
cp ~/app/integracion-openclaw/servidor/puente.env.ejemplo ~/.config/nave/puente.env && chmod 600 ~/.config/nave/puente.env
# editar valores; NAVE_AGENTE_ACTIVO queda en «no»
mkdir -p ~/.config/systemd/user
cp ~/app/integracion-openclaw/servidor/nave-puente.service ~/.config/systemd/user/
systemctl --user daemon-reload && systemctl --user enable nave-puente   # sin «start» todavía
```

**Arranque automático:** `enable-linger` hace que los servicios de `nave` arranquen con el servidor. El puente sale después del Gateway.

**Acceso al Gateway:** solo loopback. Para ver el panel, un túnel SSH desde la Mac por la red privada (`ssh -L 19789:127.0.0.1:19789 <alias>`) y abrir `http://127.0.0.1:19789`.

**Dónde viven las claves** (nunca en el repo ni en el chat):

| Clave | Dónde |
|---|---|
| Llave de OpenAI | Perfil de autenticación de OpenClaw en `/home/nave/.openclaw/` (600) |
| Token del Gateway | `/home/nave/.config/nave/gateway.token` y dentro de `openclaw.json` (600) |
| Llave del agente para la nube | `/home/nave/.config/nave/puente.env` (600) |
| Llave en el panel de OpenAI | Proyecto aparte de NAVE, con límite mensual; se revoca al desmontar |

## 4. Datos de clientes en el servidor

El texto reciente de las conversaciones (sin nombre ni teléfono) queda en el historial de sesiones de OpenClaw en `/home/nave/.openclaw/`. Es **otro lugar** con texto de clientes, además de la Mac, Supabase y OpenAI. Hay que:
- Decirlo en la política nueva (servidor propio de NAVE y su ubicación).
- Borrar esas sesiones a los 7 días con un `cron` de `nave` (`find` sobre la carpeta de sesiones; confirmar la ruta exacta tras la primera prueba, no la comprobé).
- Incluirlo en el borrado cuando una persona lo pida.

Tampoco se miran conversaciones reales hasta que la política esté publicada.

## 5. Houston y el candado

`houston_activo` sigue en «sí». Ángel dice que Houston es el agente final y todo indica que hoy no atiende clientes, pero **no está comprobado**. Antes de apagar el candado: la comprobación con su propio número (sección 3 de `PLAN.md`) y confirmar si la app «Nave Café Barista» está publicada. Mientras tanto, el agente solo sugiere.

## 6. Apagar y desmontar

**Pausa rápida** (cualquiera basta):
1. Apagar el interruptor general en la nube.
2. `sudo -iu nave systemctl --user stop nave-puente`
3. `sudo -iu nave systemctl --user stop openclaw-gateway`

**Si el servidor se pone lento:** detener primero el Gateway de `nave`. Si queda menos de unos 500 MB disponibles de forma sostenida, agregar RAM o prescindir de OpenClaw: como el agente no usa herramientas, el puente puede llamar a OpenAI directo. Es más simple y liviano, pero no es OpenClaw.

**Desmontaje completo cuando Houston atienda:**
```bash
sudo -iu nave systemctl --user disable --now nave-puente openclaw-gateway
sudo loginctl disable-linger nave
sudo deluser --remove-home nave      # borra instalación, sesiones y claves locales
```
Además: apagar `encendido` en la nube, borrar `senal.sugerencias` y la llave del agente, revocar la llave de OpenAI, quitar la tercera puerta `x-nave-agente` de `senal-mensajes`, y anotar en la política que el agente temporal dejó de usarse y cuándo.

## 7. Lo que no comprobé

- Que la unidad de systemd de OpenClaw permita limitar la memoria del segundo Gateway; se ve con `gateway status` tras instalar.
- La carpeta exacta de sesiones de `nave`.
- La memoria real que usa el segundo Gateway: hay que medirla.
- Que el servidor pueda salir a internet hacia OpenAI y Supabase (revisé la entrada, no la salida).
- Dónde está físicamente el servidor, para la política.
