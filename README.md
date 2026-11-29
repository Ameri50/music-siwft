# MusicLink (iOS)

App nativa en SwiftUI que reutiliza el backend de `descargar-music` (`/api/resolve`) para leer metadatos de enlaces de Spotify y YouTube, y abre el **reproductor oficial** dentro de la app. No descarga, extrae ni convierte audio protegido.

## Requisitos

- Xcode 27 (iOS 17 o superior).
- App de Spotify instalada para escuchar canciones completas (con cuenta Premium para reproducir a la carta; la cuenta gratis aplica modo aleatorio y anuncios).
- Backend desplegado en `https://descargar-music.vercel.app` (no hay secretos dentro de la app).

## Abrir y ejecutar en tu iPhone

1. Abre `MusicLink.xcodeproj` en Xcode.
2. Selecciona el esquema **MusicLink** y tu iPhone como destino.
3. Si Xcode pide elegir equipo, usa tu cuenta personal (**Moises Rojas**, `XP84K976QZ`, ya configurado). Xcode registra el identificador `com.moisesrojas.musiclink` la primera vez.
4. Ejecuta (⌘R). Si el iPhone pide activar el Modo de desarrollador, actívalo en Ajustes → Privacidad y seguridad.

El proyecto se genera con XcodeGen (`project.yml`). Si cambias `project.yml`, ejecuta `xcodegen generate` antes de compilar.

## Uso

1. Pega un enlace de álbum, playlist o canción de Spotify (o un video de YouTube) y pulsa **Analizar enlace**.
2. **Escuchar completo** abre el contenido en la **app oficial de Spotify**, la única que reproduce la canción entera. **Vista previa** reproduce el reproductor incrustado dentro de MusicLink (solo fragmentos de 30 s, ver abajo). **Aleatorio** abre una canción al azar.
3. En YouTube, el video se reproduce dentro de la app con el reproductor oficial.
4. **Copiar** guarda el enlace; **CSV** comparte la lista de canciones.

### Por qué la vista previa no suena completo

Spotify retiró la reproducción de audio completo para apps de terceros. En iPhone, el reproductor incrustado (`open.spotify.com/embed`) solo entrega **muestras de 30 segundos** dentro de cualquier webview. Esto **no depende de la sesión**: da igual entrar con Google, con correo o con cuenta Premium, el fragmento sigue siendo de 30 s. Tampoco hay forma de arreglarlo desde el código de la app: es una limitación del servicio de Spotify.

La única vía soportada para audio completo dentro de una app es el **App Remote SDK**, que requiere la app de Spotify instalada y controla su reproducción; MusicLink en su lugar abre la app oficial con un toque, que logra lo mismo sin permisos extra.

### Cuenta y sesión

El login de Spotify dentro de la app (con Google o con correo) es **opcional**: sirve para ver tu cuenta y contenido en el embed, pero **no desbloquea el audio completo**. La página ya ofrece **Continuar con Google**; para que Google no la rechace por estar en una webview, el `WKWebView` se identifica como Safari (`customUserAgent`).

Si Google aun así bloqueara el acceso, entra con tu correo y contraseña de Spotify. Si creaste la cuenta con Google y nunca tuviste contraseña, créala desde «¿Olvidaste tu contraseña?» con ese mismo correo.

### Escucha completa

- **Premium:** la app oficial reproduce cualquier canción a la carta, completa.
- **Gratis:** la app oficial funciona con modo aleatorio, anuncios y límites de Spotify Free; algunas canciones no se pueden elegir directamente.
- **Alternativas:** Apple Music (MusicKit permite reproducir dentro de apps de terceros), YouTube Premium o comprar la música.

## Detalles técnicos

- **Metadatos:** `GET /api/resolve?url=<enlace>`; el JSON se decodifica con tolerancia a campos vacíos.
- **Spotify en la app:** `WKWebView` con almacén de datos persistente (`websiteDataStore = .default()`), cargando `open.spotify.com/embed/<tipo>/<id>`. El login se hace en `accounts.spotify.com` y vuelve al embed con `continue`.
- **YouTube en la app:** el embed se sirve dentro de un HTML con origen `https://descargar-music.vercel.app` porque cargar `youtube.com/embed` como página suelta en `WKWebView` devuelve el error 153. El video se reproduce en modo `playsinline`.
- **Deep link:** `musiclink://resolve?url=<enlace codificado>` abre la app y analiza el enlace.
- **Historial:** últimas 10 consultas en `UserDefaults`.
- **Modo de prueba (solo DEBUG):** argumentos `-resolvedURL <enlace>`, `-autoPlayer` y `-autoLogin` para abrir resultados y el reproductor directamente desde `simctl`.