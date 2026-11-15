# Changelog

Registro de cambios de Rutevo. La entrada más reciente va siempre arriba.

## 2026-11-15 — El manifest se sirve como `application/manifest+json`

Cierra el punto que la entrada de abajo dejaba abierto.

### Qué se pidió

Añadir un `_headers` para que `/manifest.webmanifest` deje de servirse como
`application/octet-stream`.

### Qué cambió

Commit `9669dbc`, 1 fichero, +6.

- `_headers` (nuevo, el primero del repo): una sola regla, acotada a
  `/manifest.webmanifest`, que fija `Content-Type: application/manifest+json`.

### Qué se verificó y con qué comando

- **Deploy** — Netlify `6af9daabd70f538defd5c28f`, `state: ready`,
  `context: production`, `commit_ref: 9669dbc2…`, 4 s, con **"1 header rule
  processed · All header rules deployed without errors"** y las 3 reglas de
  redirect igual de intactas.
- **Cabecera real** — `curl -D -` sobre `https://rutevo.app/manifest.webmanifest`
  → `Content-Type: application/manifest+json` (antes, `application/octet-stream`).
- **Sin daños colaterales** — `curl` sobre `/`, `/login`, `/agenda`, `/og.png`,
  `/icon-512.png`: tipos sin cambios (`text/html`, `image/png`).
  `/ruta-inexistente-xyz` → **404 real**.
- **Instalabilidad intacta** — Chrome DevTools sobre `https://rutevo.app/login`:
  `beforeinstallprompt: true`, `serviceWorkers: 0`, manifest parsea.
- **Invariante** — `bash scripts/check-wire.sh` → **VERDE, exit 0**.

### Qué NO se hizo

- El `_headers` **solo** declara el tipo del manifest: ni cabeceras de caché, ni de
  seguridad, ni reglas para otras rutas.
- Sigue sin tocarse `_redirects`, `rt-guard`, el wire `rt-*` ni la lógica de
  sesión. No se creó `netlify.toml`.

### Decisiones

- `application/manifest+json` **sin** parámetro `charset`: el manifest es UTF-8 por
  especificación y ese parámetro no está registrado para el tipo.
- Entrada nueva en lugar de reescribir la anterior: aquella era cierta para su
  commit, y el changelog no se reescribe hacia atrás.

### Qué queda abierto

Lo mismo que la entrada de abajo **menos** el `Content-Type`, ya cerrado:

- `rt-pwa` y `rt-install` se inyectan en sesión igual que `rt-guard`, y no hay
  generador versionado: **correr `bash scripts/check-wire.sh` tras regenerar
  cualquier HTML y antes de commitear**.
- Flujo en standalone (instalar → cerrar y reabrir → sesión caducada → nuevo
  deploy), pendiente de Alberto, en Chrome y en Edge.
- Edge sigue sin medirse.
- Aviso preexistente `Multiple GoTrueClient instances detected`.
- Móvil.

### Estado del repo

`main` = `9669dbc` más el commit de esta entrada, desplegado y verificado en
producción. Árbol limpio.

### Reversión

Borrar `_headers` y desplegar: el manifest vuelve a `application/octet-stream` y la
instalación sigue funcionando igual (está medido que Chrome lo parsea de las dos
formas).

## 2026-11-15 — PWA instalable en escritorio (sin service worker)

### Qué se pidió

Convertir la app de `https://rutevo.app` en una **PWA instalable en escritorio**
(Chrome/Edge). Móvil, más adelante. Condiciones fijadas de antemano: **sin service
worker** de entrada; `manifest.webmanifest` en raíz con valores concretos; bloque
marcado `<!-- rt-pwa -->` **byte-idéntico** en las 8 páginas (7 de app + login);
`index.html` solo og + favicon; botón "Instalar app" en la cabecera en bloque
propio al final del `<body>`, nunca dentro de `rt-guard`; y un script que vigile
que esos bloques no se pierdan. Sin tocar `_redirects`, `rt-guard`, el wire `rt-*`
ni la lógica de sesión.

### Qué cambió

Commit `9d64657`, 17 ficheros, +521 −8.

**Nuevos**

- `manifest.webmanifest` — `name`/`short_name` "Rutevo", `id` `/`, `display`
  standalone, `start_url` `/agenda`, `scope` `/`, `theme_color` `#0E1F3D`,
  `background_color` `#F5F6F8`, 3 iconos.
- `icon-192.png`, `icon-512.png`, `icon-512-maskable.png`, `apple-touch-icon.png`
  (180), `favicon-32.png` — generados del SVG de marca que ya vivía inline en
  `index.html` / `login.html` (curva `#2563EB` + círculos `#2563EB`/`#10B981`),
  renderizados con Chrome headless. El maskable lleva la marca al 54 % del lienzo,
  dentro de la zona segura del 80 %.
- `og.png` (1200×630) — marca + wordmark + "OMS para operadores logísticos".
- `scripts/check-wire.sh` — invariante de los bloques inyectados en sesión.

**Modificados** (solo inserción de bloques; ninguna línea existente reescrita salvo
las que contenían `</head>` y `</body>`, que pasan a su propia línea)

- 7 páginas de app (`agenda`, `agenda-estado`, `incidencias`,
  `gestionar-incidencia`, `clientes-plantillas`, `pedidos-entrantes`,
  `panel-estados`) + `login.html`: bloque `<!-- rt-pwa -->` en el `<head>`.
- Esas mismas 7 de app: bloque `<!-- rt-install -->` antes de `</body>`, con el
  botón "Instalar app" que se inserta en el `<header>` entre la campana y el avatar
  **solo** si el navegador dispara `beforeinstallprompt`.
- `index.html`: bloque `<!-- rt-og -->` (og/twitter + favicon PNG). Antes no tenía
  ni favicon.

### Qué se verificó y con qué comando

- **Invariante de wire** — `bash scripts/check-wire.sh` → **VERDE, exit 0**.
  `rt-guard` = `677916ac9de2e02a198adc61b723549d` en las 7 páginas de app, el mismo
  hash medido antes de empezar (no se tocó);
  `rt-pwa` = `c9812a3394628ecb6b199692fe5fda9a` en las 8;
  `rt-install` = `c31d3f700a9ee413fc31ccd0216619f9` en las 7.
- **Instalabilidad sin service worker** — Chrome DevTools (`evaluate_script`) sobre
  `https://rutevo.app/login`: `beforeinstallprompt: true` con
  `serviceWorkers: 0`. Mismo resultado en local. **Por eso no se creó `sw.js`.**
- **Manifest e iconos** — `fetch` desde la propia página: manifest 200 y parsea; los
  3 iconos 200, `image/png`, y sus dimensiones reales coinciden con las declaradas
  (`createImageBitmap`). `og.png` 200 `image/png`.
- **Routing intacto** — `curl -o /dev/null -w '%{http_code}'` sobre 18 rutas, en un
  servidor local que imita a Netlify y en producción: `/`, `/agenda`,
  `/agenda/todos` (→ `agenda-estado`, 79 806 B), `/login`, `/incidencias`,
  `/clientes-plantillas`, `/pedidos-entrantes`, `/panel-estados`,
  `/gestionar-incidencia?id=` → **200**, con **bytes idénticos** entre local y
  producción. `/ruta-inexistente-xyz` → **404 real**. `/sw.js` → **404**.
- **Deploy** — Netlify deploy `6af9d8266f2e2aa5c9c2f4ff`, `state: ready`,
  `context: production`, `commit_ref: 9d646579…` (este commit), 7 s, y
  *"3 redirect rules processed. All redirect rules deployed without errors"*.
- **Visual** — capturas a 1440×900 y 1920×1080 sobre un banco local con el markup
  real: el botón entra en el `<header>` (118×37) entre campana y avatar, con el
  mismo estilo que los controles existentes; nada se descoloca.

### Qué NO se hizo

- **No se creó `sw.js`.** No hace falta para instalar, y un service worker es el
  único componente capaz de servir datos viejos o romper el 404 real.
- **No se tocó** `_redirects`, `rt-guard`, el wire `rt-*` ni la lógica de sesión.
  No se creó `netlify.toml` (no existe) ni `_headers`.
- **No se verificó end-to-end el flujo en standalone**: instalar la app, cerrarla y
  reabrirla, y comprobar que la sesión persiste y que una sesión caducada manda a
  `/login` *dentro* de la ventana. Requiere pulsar el botón de instalación del
  navegador, que no es contenido de página y queda fuera de lo que puedo accionar.
  **Pendiente de Alberto** (ver "queda abierto").
- **Edge no se midió**, solo Chrome. Mismo motor y mismos criterios de
  instalabilidad, pero es inferencia, no medición.
- `login.html` **no** lleva botón "Instalar app": no tiene `<header>`. Desde el
  login se instala con el icono de la barra de direcciones.
- `login.html` conserva su favicon SVG inline además del PNG nuevo; se dejó como
  estaba para no tocar más de lo pedido.
- Nada de móvil.

### Decisiones

- **Sin service worker**, por medición, no por preferencia: Chrome dispara
  `beforeinstallprompt` con 0 SW registrados. Si algún día hace falta, la estrategia
  acordada es allowlist estricta — cachear **solo** iconos y manifest, **nunca**
  `*.supabase.co`, **nunca** HTML, **nunca** no-GET y **nunca** fallback de
  navegación.
- **`start_url: /agenda` y `scope: /`**: el tenant se resuelve por sesión
  (`tenants` con RLS), no por URL, así que un `start_url` fijo es correcto en
  multi-tenant. `scope: /` mantiene `/login` y `/agenda/*` dentro de la ventana de
  la app.
- **Iconos sobre fondo blanco**, como aparece la marca en el producto; el maskable
  al 54 % para sobrevivir al recorte circular.
- **El bloque empieza siempre en su propia línea.** El primer intento lo pegó a la
  línea del `<title>`, que es distinta en cada página, y `check-wire.sh` lo cazó en
  rojo: la extracción por líneas daba hashes distintos. Arreglado en origen.
- **Dos commits**: el trabajo (`9d64657`) y este changelog. El changelog registra la
  verificación del deploy, que solo existe después de publicar.

### Qué queda abierto

- **`rt-pwa` y `rt-install` se inyectan en sesión, igual que `rt-guard`: no hay
  generador versionado.** Tras cualquier regeneración de HTML, **correr
  `bash scripts/check-wire.sh` antes de commitear**. Si sale ROJO, el bloque se
  perdió en la exportación y hay que reinyectarlo.
- **Flujo en standalone, pendiente de verificar** (Chrome y Edge): instalar →
  cerrar y reabrir (¿persiste la sesión?) → sesión caducada (¿manda a `/login`
  dentro de la ventana?) → nuevo deploy (¿entra sin borrar caché?). Lo esperable es
  que sí: la app instalada comparte origen y almacenamiento con el navegador, y el
  HTML se sirve con `Cache-Control: public,max-age=0,must-revalidate`.
- **`/manifest.webmanifest` se sirve como `application/octet-stream`**: Netlify no
  conoce la extensión. Chrome lo parsea igual y la instalación funciona (medido),
  pero lo correcto sería `application/manifest+json`. Arreglarlo exige un fichero
  `_headers` nuevo, que no se añadió por no tocar configuración de deploy sin
  avisar.
- **Aviso preexistente** en consola: `Multiple GoTrueClient instances detected`
  (hay dos `createClient` por página, en `rt-guard` y en los wires). No lo introduce
  este cambio.
- Móvil: iconos y manifest ya valen; falta decidir `display`, orientación y pruebas.

### Estado del repo

`main` = `9d64657` + el commit de este changelog, desplegado y verificado en
producción. Árbol limpio. Sin `netlify.toml`, sin `package.json`, sin suite de
tests: la única verificación automatizable del repo es `scripts/check-wire.sh`.
