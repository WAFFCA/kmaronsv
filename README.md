# kmaronsv – Servidor Minecraft (Paper + Geyser)

Servidor **Paper** con **Geyser + Floodgate**: se puede entrar desde **Java** y **Bedrock** (móvil, consola, Win10/11).
Con **6 GB de RAM** y Java portable (no toca el Java de tu sistema). El mundo se guarda en **Google Drive**.

## Uso rápido (en cualquier PC con Windows)

1. Clona el repo.
2. `setup.bat` → descarga Java, Paper, Geyser y Floodgate, y deja Google Drive listo (ver abajo).
3. `start.bat` → enciende el servidor. Para apagarlo escribe `stop` en la consola (no cierres la ventana).

| Quién entra | Dirección | Puerto |
|---|---|---|
| Java | tu IP / dominio | `25565` (TCP) |
| Bedrock | tu IP / dominio | `19132` (**UDP**) |

Para jugar fuera de tu casa abre esos puertos en el router (o usa un túnel tipo playit.gg).
En Bedrock, Floodgate permite entrar sin cuenta Java (el nombre lleva un prefijo `.`).

## Configuración (`config.json`)

```json
{ "version": "auto", "ramGB": 6, "port": 25565, "bedrockPort": 19132,
  "drive": { "enabled": true, "folderName": "MinecraftServer", "pathOverride": "" } }
```

- `version`: `"auto"` = última versión de Paper con build **STABLE**; o fija una, ej. `"1.21.11"`. El Java necesario se elige solo.
- `ramGB`: RAM asignada.
- `drive.enabled`: sincronizar con Google Drive (`false` = todo local).
- `drive.folderName`: carpeta dentro de "Mi unidad". `pathOverride`: ruta fija opcional.

> `setup.ps1` escribe `eula=true`: al usarlo aceptas el [EULA de Minecraft](https://aka.ms/MinecraftEULA).

## Estructura

```
setup.bat / start.bat      scripts principales
config.json                ajustes (sin rutas de tu PC)
scripts/setup.ps1          descarga e instala todo
scripts/drive-setup.ps1    detecta/instala Drive y crea la carpeta
scripts/drive-sync.ps1     pull/push con Drive + lock
scripts/lib.ps1            funciones compartidas (detección de Drive)
runtime/                   Java portable (se genera, no va a git)
server/                    mundo, plugins, properties (no va a git; vive en Drive)
```

## Google Drive: cómo funciona

El servidor **no corre dentro de Drive** (eso corrompe mundos por latencia y bloqueos de archivos). Drive es el almacén y el servidor corre en tu disco:

1. `start.bat` **baja** el mundo desde Drive (`pull`) y crea `server.lock`.
2. Corre el servidor localmente.
3. Al apagarlo, **sube** los cambios (`push`) y quita el lock.

El lock evita que dos PCs lo abran a la vez. Si se corta la luz o cierras la ventana a la fuerza, borra `server.lock` a mano en Drive.
No se sincronizan `paper.jar`, logs ni cachés (cada PC los genera con `setup.bat`).

**Detección automática:** `drive-setup.ps1` busca en todas las unidades una carpeta "Mi unidad" / "My Drive". Si no hay Drive, lo instala con `winget` (`Google.GoogleDrive`), abre la app, espera a que inicies sesión (hasta 5 min) y crea `MinecraftServer`.

**Hecho a mano la primera vez (lo que automatiza el script):**
1. Instalar Google Drive para escritorio e iniciar sesión (aparece `G:`).
2. Crear `G:\Mi unidad\MinecraftServer`.
3. Probar `drive-sync.ps1 pull` y `push`.

## Playit.gg (jugar desde internet sin abrir puertos)

Con `"playit": { "enabled": true }`, `setup.bat` descarga el agente (`playit.exe`, agente clásico v0.15.26) y lo vincula a tu cuenta (abre un enlace de aprobación, una sola vez; la clave queda en `runtime/playit.secret`, fuera de git). `start.bat` lo arranca y lo cierra junto al servidor.

**Túneles (una sola vez, en https://playit.gg/account/tunnels):**
- Minecraft **Java** → TCP, puerto local `25565`.
- Minecraft **Bedrock** → UDP, puerto local `19132`.

Playit te da una dirección para cada uno; esa es la que compartes.

**Modo desarrollo (solo local):** pon `"playit": { "enabled": false }` y conéctate a `localhost`.

## Problemas comunes

- **Bedrock no conecta**: abre el puerto **UDP** 19132 (no TCP).
- **"El servidor esta en uso por..."**: otro PC lo tiene abierto, o quedó un lock viejo.
- **Primera vez lento**: Paper genera el mundo y Geyser descarga archivos de Minecraft.
