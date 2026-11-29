# MusicLink (iOS)

App nativa en SwiftUI que reutiliza el backend de `descargar-music` (`/api/resolve`) para leer metadatos de enlaces de Spotify y YouTube, y abre el **reproductor oficial** dentro de la app. No descarga, extrae ni convierte audio protegido.

## Requisitos

- Xcode 27 (iOS 17 o superior).
- Cuenta de Spotify (gratis o Premium) para escuchar completo. Sin sesión, Spotify limita a la muestra de 30 s.
- Backend desplegado en `https://descargar-music.vercel.app` (no hay secretos dentro de la app).

## Abrir y ejecutar en tu iPhone

1. Abre `MusicLink.xcodeproj` en Xcode.
2. Selecciona el esquema **MusicLink** y tu iPhone como destino.
3. Si Xcode pide elegir equipo, usa tu cuenta personal (**Moises Rojas**, `XP84K976QZ`, ya configurado). Xcode registra el identificador `com.moisesrojas.musiclink` la primera vez.
4. Ejecuta (⌘R). Si el iPhone pide activar el Modo de desarrollador, actívalo en Ajustes → Privacidad y seguridad.

El proyecto se genera con XcodeGen (`project.yml`). Si cambias `project.yml`, ejecuta `xcodegen generate` antes de compilar.

## Uso

1. Pega un enlace de álbum, playlist o canción de Spotify (o un video de YouTube) y pulsa **Analizar enlace**.
2. **Reproducir todo** (o **Reproducir** en una canción suelta) abre el reproductor oficial de Spotify dentro de la app; **Aleatorio** abre una canción al azar. En YouTube, el botón reproduce el video con el reproductor oficial.
3. La primera vez, dentro del reproductor pulsa **Iniciar sesión en Spotify** y entra con tu **correo o con Google**. La sesión queda guardada en el `WKWebView` y no se repite.
4. **Spotify** abre el contenido en la app oficial (respaldo si el reproductor web falla); **Copiar** guarda el enlace; **CSV** comparte la lista de canciones.

### Acceso con Google

La página de Spotify dentro de la app ya ofrece **Continuar con Google**. Para que Google no la rechace por estar en una webview, el `WKWebView` se identifica como Safari (`customUserAgent`), que es lo que permite completar el OAuth.

Si Google aun así bloqueara el acceso, dos salidas:
- Entrar con tu correo y contraseña de Spotify. Si creaste la cuenta con Google y nunca tuviste contraseña, créala desde «¿Olvidaste tu contraseña?» con ese mismo correo.
- Usar el botón **Spotify** de la ficha: abre la app oficial con tu sesión.

Importante: el audio completo depende del **plan de Spotify**, no de cómo inicies sesión. Con cuenta gratis Spotify puede poner anuncios o límites también con Google.

### Cuenta gratis

Con cuenta gratis Spotify puede añadir anuncios o aplicar límites al reproductor web. Si alguna canción no suena completo, el botón **Spotify** de la ficha (o el ↗ del reproductor) abre la app oficial, donde sí suena con tu cuenta (con las reglas de Spotify Free).

## Detalles técnicos

- **Metadatos:** `GET /api/resolve?url=<enlace>`; el JSON se decodifica con tolerancia a campos vacíos.
- **Spotify en la app:** `WKWebView` con almacén de datos persistente (`websiteDataStore = .default()`), cargando `open.spotify.com/embed/<tipo>/<id>`. El login se hace en `accounts.spotify.com` y vuelve al embed con `continue`.
- **YouTube en la app:** el embed se sirve dentro de un HTML con origen `https://descargar-music.vercel.app` porque cargar `youtube.com/embed` como página suelta en `WKWebView` devuelve el error 153. El video se reproduce en modo `playsinline`.
- **Deep link:** `musiclink://resolve?url=<enlace codificado>` abre la app y analiza el enlace.
- **Historial:** últimas 10 consultas en `UserDefaults`.
- **Modo de prueba (solo DEBUG):** argumentos `-resolvedURL <enlace>`, `-autoPlayer` y `-autoLogin` para abrir resultados y el reproductor directamente desde `simctl`.