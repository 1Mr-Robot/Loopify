# Guia Tecnica de Contribucion - Loopify

Este documento contiene toda la informacion tecnica necesaria para entender, modificar y contribuir al proyecto Loopify.

---

## Tabla de Contenidos

1. [Configuracion del Entorno](#configuracion-del-entorno)
2. [Estructura del Proyecto](#estructura-del-proyecto)
3. [Despliegue con Docker](#despliegue-con-docker)
4. [Tecnologias y Dependencias](#tecnologias-y-dependencias)
5. [API REST](#api-rest)
6. [Modulo de Configuracion](#modulo-de-configuracion)
7. [Script API Connection](#script-api-connection)
8. [Script Index](#script-index)
9. [Script Profile](#script-profile)
10. [Script Profile Posts](#script-profile-posts)
11. [Script Profile Likes Posts](#script-profile-likes-posts)
12. [Script Post](#script-post)
13. [Estructura HTML](#estructura-html)
14. [Estilos CSS](#estilos-css)
15. [Comunicacion entre Paginas](#comunicacion-entre-paginas)
16. [Manejo de Errores](#manejo-de-errores)
17. [Validacion de Formularios](#validacion-de-formularios)
18. [Convenciones de Codigo](#convenciones-de-codigo)

---

## Configuracion del Entorno

### Requisitos Previos
- Navegador web moderno (Chrome 90+, Firefox 88+, Edge 90+, Safari 14+)
- Editor de codigo (Visual Studio Code recomendado)
- Servidor local para desarrollo (opcional pero recomendado)
- Docker (opcional, solo para desplegar el sitio en un contenedor)

### Instalacion para Desarrollo

1. **Clonar el repositorio:**
   ```bash
   git clone https://github.com/1Mr-Robot/Loopify.git
   ```

2. **Abrir en Visual Studio Code:**
   ```bash
   code .
   ```

3. **Usar Live Server (recomendado):**
   - Instalar extension "Live Server" en VS Code
   - Click derecho en `index.html`
   - Seleccionar "Open with Live Server"

### Variables de Configuracion Globales

Cada script define las siguientes variables al inicio:

```javascript
var matricula = "2177709";
var llave = "5912fdbc-39b0-4071-ba39-71e52e188d78";
var dominio = "https://redsocial.luislepe.tech/api/";
```

- `matricula`: Identificador unico del usuario (tambien usado como idUsuario)
- `llave`: Token de autenticacion para la API (llave secreta)
- `dominio`: URL base de la API REST

---

## Estructura del Proyecto

```
Loopify/
|
|-- index.html                       # Pagina principal - Feed de publicaciones
|                                    # Carga: api-connection.js, index.js
|
|-- profile.html                     # Perfil del usuario
|                                    # Carga: api-connection.js, profile-posts.js,
|                                    #        profile.js
|
|-- profile-information.html         # Informacion del perfil (estatica)
|                                    # Carga: profile.js
|
|-- profile-likes.html               # Lista de publicaciones liked
|                                    # Carga: api-connection.js, profile-likes-posts.js,
|                                    #        profile.js
|
|-- post.html                        # Vista detallada de publicacion
|                                    # Carga: api-connection.js, post.js
|
|-- js/
|   |-- api-connection.js            # Configuracion de la API y funciones compartidas (CRUD likes, editar, eliminar)
|   |-- index.js                     # Logica del feed principal
|   |-- profile.js                   # Logica de ajuste responsivo del perfil
|   |-- profile-posts.js             # Logica de publicaciones del perfil
|   |-- profile-likes-posts.js       # Logica de seccion likes
|   |-- post.js                      # Logica de vista de publicacion y comentarios
|
|-- styles/
|   |-- layout.css                   # Estilos personalizados globales
|
|-- images/                          # Recursos graficos
|   |-- logo.png                     # Logo principal
|   |-- favicon.png                  # Icono del logo (favicon)
|   |-- banner.webp                  # Imagen de portada
|   |-- profile.webp                 # Foto de perfil del usuario
|   |-- default-profile.png          # Foto de perfil generica (otros usuarios)
|
|-- .dockerignore                    # Lista blanca de archivos que entran en la imagen
|-- Dockerfile                       # Imagen de Docker basada en Nginx
|-- nginx.conf                       # Configuracion del servidor Nginx del contenedor
|-- README.md                        # Documentacion general
|-- CONTRIBUTING.md                  # Este archivo
|-- LICENSE                          # Licencia del proyecto
```

---

## Despliegue con Docker

El sitio se despliega unicamente con el `Dockerfile`; el proyecto no usa Docker Compose. Los parametros de ejecucion (nombre del contenedor, puerto y politica de reinicio) se pasan directamente a `docker run`.

### Dockerfile

```dockerfile
FROM nginx:1.31.11@sha256:cacb487b866d9ff19a3c0080eff3cd5279eb9fdf7cb87a8d7b2a48670c558d05

# Elimina la configuración por defecto de nginx y sus páginas de ejemplo
RUN rm /etc/nginx/conf.d/default.conf /usr/share/nginx/html/*

# Copia la configuración de nginx.conf
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Copia solo los archivos del sitio al directorio de nginx
COPY *.html /usr/share/nginx/html/
COPY js/ /usr/share/nginx/html/js/
COPY styles/ /usr/share/nginx/html/styles/
COPY images/ /usr/share/nginx/html/images/

EXPOSE 80
```

1. Parte de la imagen oficial `nginx:1.31.11`, fijada por su digest `sha256` para que cada build use exactamente la misma imagen
2. Elimina la configuracion por defecto de Nginx y sus paginas de ejemplo, y usa `nginx.conf` en su lugar
3. Copia a `/usr/share/nginx/html` solo las paginas HTML y las carpetas `js/`, `styles/` e `images/`
4. Expone el puerto 80 del contenedor

Para actualizar Nginx, cambia la version y el digest en `FROM`. El digest de una version se obtiene con `docker buildx imagetools inspect nginx:<version>` (linea `Digest:`).

### .dockerignore

El `Dockerfile` copia al sitio solo las rutas que necesita. Ademas, `.dockerignore` funciona como lista blanca del contexto de build: excluye todo y solo permite lo necesario, para que archivos como `.git` (que permitiria descargar el historial completo del repositorio) nunca lleguen a la imagen.

```
*

!*.html
!js/
!styles/
!images/

!nginx.conf
```

- `*` excluye todo el contenido del repositorio
- Las lineas con `!` vuelven a incluir las paginas HTML de la raiz y las carpetas del sitio
- `nginx.conf` debe permitirse porque el `Dockerfile` lo copia con `COPY nginx.conf`; se copia solo a `/etc/nginx/conf.d/`, no al directorio publico del sitio

**Importante:** si se agrega una carpeta o un tipo de archivo nuevo que el sitio necesite (por ejemplo `Fuentes/` o un `.json` en la raiz), hay que permitirlo en `.dockerignore` y agregar su `COPY` en el `Dockerfile`. De lo contrario no entra en la imagen y el contenedor devuelve 404 para esas rutas, aunque funcionen con Live Server.

### nginx.conf

```nginx
server {
    listen 80;
    server_name localhost;

    # No revela la version de Nginx en cabeceras ni paginas de error
    server_tokens off;

    root /usr/share/nginx/html;
    index index.html;

    # Content Security Policy: solo se ejecutan los scripts propios y los archivos exactos de CDN
    # que usa el sitio. Bloquea scripts en linea y atributos como onclick.
    # Al agregar o actualizar una libreria de CDN hay que agregar aqui su URL exacta.
    set $csp "default-src 'self';";
    set $csp "${csp} script-src 'self' https://code.jquery.com/jquery-3.7.1.js https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js https://cdnjs.cloudflare.com/ajax/libs/moment.js/2.31.0/moment.min.js https://cdnjs.cloudflare.com/ajax/libs/moment.js/2.31.0/locale/es.min.js https://cdn.jsdelivr.net/npm/sweetalert2@11.26.27/dist/sweetalert2.all.min.js;";
    # 'unsafe-inline' en estilos: SweetAlert2 inyecta sus estilos y las paginas usan atributos style
    set $csp "${csp} style-src 'self' 'unsafe-inline' https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css https://cdn.jsdelivr.net/npm/bootstrap-icons@1.13.2/font/bootstrap-icons.min.css;";
    set $csp "${csp} font-src https://cdn.jsdelivr.net/npm/bootstrap-icons@1.13.2/font/fonts/;";
    set $csp "${csp} img-src 'self' data:;";
    set $csp "${csp} connect-src 'self' https://redsocial.luislepe.tech/api/;";
    set $csp "${csp} object-src 'none'; base-uri 'self'; form-action 'self'; frame-ancestors 'none'";

    add_header Content-Security-Policy $csp always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header X-Frame-Options "DENY" always;
    add_header Referrer-Policy "strict-origin-when-cross-origin" always;
    add_header Permissions-Policy "camera=(), microphone=(), geolocation=()" always;

    location / {
        try_files $uri $uri/ =404;
    }
}
```

- `server_tokens off` oculta la version de Nginx en las cabeceras y en las paginas de error
- `Content-Security-Policy` solo permite ejecutar los scripts propios y los archivos exactos de CDN de la tabla de librerias. Bloquea los scripts en linea y los atributos como `onclick`: por eso los botones de navegacion usan `data-href` con un listener en `js/profile.js`, y los botones de comentarios usan manejadores delegados de jQuery. Si se agrega o actualiza una libreria de CDN, hay que agregar su URL exacta a la CSP
- `style-src` permite `'unsafe-inline'` porque SweetAlert2 inyecta sus estilos y las paginas usan atributos `style`
- `frame-ancestors 'none'` y `X-Frame-Options` impiden mostrar el sitio dentro de un iframe (clickjacking); `X-Content-Type-Options`, `Referrer-Policy` y `Permissions-Policy` completan el endurecimiento

- Sirve los archivos estaticos desde `/usr/share/nginx/html`
- `index.html` es la pagina por defecto al entrar a `/`
- `try_files` devuelve el archivo solicitado o un error 404 si no existe; no hay reescritura de rutas

### Comandos

| Accion | Comando |
|--------|---------|
| Construir la imagen | `docker build -t loopify .` |
| Ejecutar el contenedor | `docker run -d --name loopify --restart always -p 8002:80 loopify` |
| Ver logs de Nginx | `docker logs -f loopify` |
| Detener el contenedor | `docker stop loopify` |
| Eliminar el contenedor | `docker rm loopify` |

Con el contenedor en ejecucion, el sitio queda disponible en `http://localhost:8002`.

- `-p 8002:80`: publica el puerto 80 del contenedor en el puerto 8002 del equipo
- `--restart always`: vuelve a iniciar el contenedor si se detiene o si se reinicia Docker

### Aplicar Cambios

Los archivos se copian a la imagen durante el `docker build`, asi que editar el codigo no cambia el contenedor en ejecucion. Para publicar cambios hay que reconstruir la imagen y recrear el contenedor:

```bash
docker build -t loopify .
docker rm -f loopify
docker run -d --name loopify --restart always -p 8002:80 loopify
```

### Consideraciones

- **Mayusculas y minusculas:** Nginx corre sobre Linux, donde las rutas distinguen mayusculas de minusculas. Un enlace a `JS/Index.js` funciona con Live Server en Windows, pero en el contenedor devuelve 404 porque el archivo es `js/index.js`.
- **Nombres de archivo:** Los archivos del proyecto no llevan espacios (se usan guiones), para que las rutas en `href`/`src` no necesiten codificarse como `%20`.

---

## Tecnologias y Dependencias

### Librerias CDN Utilizadas

| Libreria | Version | Uso | CDN |
|----------|---------|-----|-----|
| **jQuery** | 3.7.1 | Manipulacion DOM, AJAX | `https://code.jquery.com/jquery-3.7.1.js` |
| **Bootstrap** | 5.3.3 | Framework CSS, componentes UI | `https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css` |
| **Bootstrap JS** | 5.3.3 | Componentes interactivos | `https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js` |
| **Bootstrap Icons** | 1.13.2 | Iconos vectoriales | `https://cdn.jsdelivr.net/npm/bootstrap-icons@1.13.2/font/bootstrap-icons.min.css` |
| **Moment.js** | 2.31.0 | Formateo de fechas | `https://cdnjs.cloudflare.com/ajax/libs/moment.js/2.31.0/moment.min.js` |
| **Moment.js Locale ES** | 2.31.0 | Localizacion en espanol | `https://cdnjs.cloudflare.com/ajax/libs/moment.js/2.31.0/locale/es.min.js` |
| **SweetAlert2** | 11.26.27 | Alertas personalizadas | `https://cdn.jsdelivr.net/npm/sweetalert2@11.26.27/dist/sweetalert2.all.min.js` |

### Integridad de Recursos (SRI)

Todos los recursos de CDN usan una version exacta y Subresource Integrity (SRI): si el archivo que entrega el CDN cambia, el navegador no lo carga. No uses versiones flotantes como `@11` o sin version, porque su contenido cambia con cada publicacion y el hash deja de coincidir.

Para actualizar una libreria, cambia la version en la URL, calcula el nuevo hash y actualiza la URL en la CSP de `nginx.conf`:

```bash
curl -s <url-del-archivo> | openssl dgst -sha384 -binary | openssl base64 -A
```

Ejemplo:

```html
<script src="https://code.jquery.com/jquery-3.7.1.js" 
        integrity="sha256-eKhayi8LEQwp4NKxN+CfCh+3qOVUtJn3QNZ0TciWLP4=" 
        crossorigin="anonymous"></script>

<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js" 
        integrity="sha384-YvpcrYf0tY3lHB60NNkmXc5s9fDVZLESaAA55NDzOxhy9GkcIdslK1eN7N6jIeHz" 
        crossorigin="anonymous"></script>
```

---

## API REST

### Endpoints de la API

La API REST consume datos del endpoint base: `https://redsocial.luislepe.tech/api/`

#### Publicaciones

| Metodo | Endpoint | Descripcion | Parametros |
|--------|----------|-------------|------------|
| GET | `Publicaciones/all/{idUsuario}` | Obtener todas las publicaciones | `idUsuario` (string) |
| GET | `Publicaciones/{idUsuario}/{idPublicacion}` | Obtener una publicacion especifica | `idUsuario`, `idPublicacion` (strings) |
| POST | `Publicaciones` | Crear una publicacion | Body JSON |
| PUT | `Publicaciones/{idPublicacion}` | Actualizar una publicacion | Body JSON |
| DELETE | `Publicaciones/{idPublicacion}` | Eliminar una publicacion | Body JSON |

#### Likes

| Metodo | Endpoint | Descripcion | Parametros |
|--------|----------|-------------|------------|
| GET | `Likes/{idUsuario}/{idFiltro}` | Obtener publicaciones liked | `idUsuario`, `idFiltro` (strings) |
| POST | `Likes` | Crear un like | Body JSON |
| DELETE | `Likes` | Eliminar un like | Body JSON |

#### Comentarios

| Metodo | Endpoint | Descripcion | Parametros |
|--------|----------|-------------|------------|
| GET | `Comentarios/Publicacion/{idUsuario}/{idPublicacion}` | Obtener comentarios de una publicacion | `idUsuario`, `idPublicacion` (strings) |
| GET | `Comentarios/{idUsuario}/{idComentario}` | Obtener un comentario especifico | `idUsuario`, `idComentario` (strings) |
| POST | `Comentarios` | Crear un comentario | Body JSON |
| PUT | `Comentarios/{idComentario}` | Actualizar un comentario | Body JSON |
| DELETE | `Comentarios/{idComentario}` | Eliminar un comentario | Body JSON |

### Formato de Datos JSON

#### Publicacion (Request/Response)
```json
{
    "idPublicacion": 123,
    "idUsuario": "2177709",
    "nombre": "Uziel Omar Flores Torres",
    "contenido": "Texto de la publicacion",
    "fechaPublicacion": "2024-03-15T10:30:00.000Z",
    "cantidadLikes": 5,
    "cantidadComentarios": 3,
    "likePropio": true
}
```

#### Like (Request)
```json
{
    "idPublicacion": 123,
    "idUsuario": "2177709",
    "llave_Secreta": "5912fdbc-39b0-4071-ba39-71e52e188d78"
}
```

#### Like (Response)
```json
{
    "idLike": 456,
    "idPublicacion": 123,
    "idUsuario": "2177709"
}
```

#### Comentario (Request/Response)
```json
{
    "idComentario": 789,
    "idPublicacion": 123,
    "idUsuario": "2177709",
    "nombre": "Uziel Omar Flores Torres",
    "contenido": "Texto del comentario",
    "fechaPublicacion": "2024-03-15T11:00:00.000Z",
    "likePropio": false
}
```

### Codigos de Respuesta HTTP

| Codigo | Significado | Manejo en el Proyecto |
|--------|-------------|------------------------|
| 200 | OK | Operacion exitosa |
| 400 | Bad Request | Publicacion vacia o muy larga (3-500 caracteres) |
| 401 | Unauthorized | Credenciales invalidas |
| 429 | Too Many Requests | Rate limit - esperar 1 minuto entre publicaciones |
| 500 | Internal Server Error | Error del servidor |

---

## Modulo de Configuracion

### Ubicacion
`js/api-connection.js` (lineas 1-3)

### Descripcion
Contiene las variables globales de configuracion utilizadas en todas las paginas.

```javascript
var matricula = "2177709";
var llave = "5912fdbc-39b0-4071-ba39-71e52e188d78";
var dominio = "https://redsocial.luislepe.tech/api/";
```

### Notas de Implementacion
- Estas variables se redeclaran en cada script para mantener autonomia
- Los scripts solo reasignan estas variables si necesitan usarlas
- La `llave` es un token de autenticacion de la API (no debe exponerse en produccion)

---

## Script API Connection

### Ubicacion
`js/api-connection.js`

### Proposito
Contiene funciones compartidas y reutilizables usadas en multiples paginas.

### Funciones Principales

#### `editarPublicacion(idPub, nuevoContenido)`
Edita el contenido de una publicacion existente.

```javascript
function editarPublicacion(idPub, nuevoContenido)
```

**Parametros:**
- `idPub` (string/number): ID de la publicacion a editar
- `nuevoContenido` (string): Nuevo texto para la publicacion

**Metodo HTTP:** PUT
**Endpoint:** `dominio + "Publicaciones/" + idPub`

**Cuerpo de la solicitud:**
```json
{
    "idPublicacion": idPub,
    "idUsuario": matricula,
    "contenido": nuevoContenido,
    "llave_Secreta": llave
}
```

**Comportamiento:**
1. Envia solicitud PUT a la API
2. Si tiene exito, actualiza el DOM directamente
3. Si falla, muestra SweetAlert con el codigo de error

---

#### `eliminarPublicacion(idPub)`
Elimina una publicacion del servidor y del DOM.

```javascript
function eliminarPublicacion(idPub)
```

**Parametros:**
- `idPub` (string/number): ID de la publicacion a eliminar

**Metodo HTTP:** DELETE
**Endpoint:** `dominio + "Publicaciones/" + idPub`

**Cuerpo de la solicitud:**
```json
{
    "idPublicacion": idPub,
    "idUsuario": matricula,
    "contenido": "a",
    "llave_Secreta": llave
}
```

**Comportamiento:**
1. Envia solicitud DELETE a la API
2. Si tiene exito, remueve el elemento del DOM con jQuery
3. Si falla, muestra SweetAlert con el codigo de error

---

#### `crearLike(idPub, botonLike)`
Crea un like en una publicacion.

```javascript
function crearLike(idPub, botonLike)
```

**Parametros:**
- `idPub` (string/number): ID de la publicacion
- `botonLike` (jQuery object): Referencia al elemento del boton de like

**Metodo HTTP:** POST
**Endpoint:** `dominio + "Likes"`

**Cuerpo de la solicitud:**
```json
{
    "idPublicacion": idPub,
    "idUsuario": matricula,
    "llave_Secreta": llave
}
```

**Comportamiento:**
1. Incrementa el contador de likes en 1
2. Cambia el icono de `bi-hand-thumbs-up` a `bi-hand-thumbs-up-fill`
3. Actualiza el texto del boton

---

#### `eliminarLike(idPub, botonLike)`
Elimina un like de una publicacion.

```javascript
function eliminarLike(idPub, botonLike)
```

**Parametros:**
- `idPub` (string/number): ID de la publicacion
- `botonLike` (jQuery object): Referencia al elemento del boton de like

**Metodo HTTP:** DELETE
**Endpoint:** `dominio + "Likes"`

**Comportamiento:**
1. Decrementa el contador de likes en 1
2. Cambia el icono de `bi-hand-thumbs-up-fill` a `bi-hand-thumbs-up`
3. Actualiza el texto del boton

---

### Delegacion de Eventos

El script utiliza delegacion de eventos de jQuery para manejar clicks en elementos dinamicos:

```javascript
$("#Publicaciones").on("click", ".likebtn", function () { ... });
$("#PublicacionesUsuario").on("click", ".likebtn", function () { ... });
$("#vistaPublicacion").on("click", ".likebtn", function () { ... });
```

**Nota:** La delegacion es necesaria porque las publicaciones se cargan dinamicamente despues de que el DOM esta listo.

---

### Modales de Edicion y Eliminacion

#### Modal de Edicion
```javascript
$("#modalEditar").on("show.bs.modal", function (event) { ... });
```
- Captura el contenido actual del textarea de edicion
- Almacena el ID de publicacion en el boton "Listo"

#### Modal de Eliminacion
```javascript
$("#modalEliminar").on("show.bs.modal", function (event) { ... });
```
- Almacena el ID de publicacion en el boton "Eliminar"

---

## Script Index

### Ubicacion
`js/index.js`

### Proposito
Controla la funcionalidad de la pagina principal (feed de publicaciones).

### Funciones Principales

#### `Publicaciones()`
Carga todas las publicaciones del feed.

```javascript
function Publicaciones()
```

**Endpoint:** `dominio + "Publicaciones/all/" + matricula`

**Proceso:**
1. Realiza peticion GET a la API
2. Itera sobre cada publicacion en la respuesta
3. Genera el HTML dinamico segun el tipo de publicacion
4. Inserta las publicaciones en el contenedor `$("#Publicaciones")`

**Logica de Renderizado:**
- Si `likePropio` es true: icono filled
- Si el usuario es el dueno: muestra menu de opciones (editar/eliminar)
- Si no es el dueno: muestra foto generica de perfil

---

#### `PublicacionNueva(idPub)`
Carga una publicacion recien creada y la inserta al inicio.

```javascript
function PublicacionNueva(idPub)
```

**Endpoint:** `dominio + "Publicaciones/" + matricula + "/" + idPub`

**Diferencia con Publicaciones():**
- Usa `prepend()` en lugar de `append()`
- Inserta en `$("#Publicaciones")` y `$("#PublicacionesUsuario")`

---

#### `crearPublicacion()`
Envuelve la logica de crear una nueva publicacion.

```javascript
function crearPublicacion()
```

**Endpoint:** `dominio + "Publicaciones"`

**Manejo de Errores Especifico:**
```javascript
switch(codigoRespuesta) {
    case 400: // Contenido invalido
    case 401: // No autorizado
    case 429: // Rate limit
    case 500: // Error del servidor
    default:  // Error desconocido
}
```

---

### Formulario de Publicacion

```javascript
$("#publicar").submit(function (event) { ... });
```

**Comportamiento:**
1. Previene el envio por defecto del formulario
2. Valida que el campo no este vacio
3. Llama a `crearPublicacion()`
4. Limpia el campo de texto
5. Agrega la clase `was-validated` para mostrar feedback visual

---

### Navegacion a Vista de Publicacion

```javascript
$("#Publicaciones").on("click", ".combtn", function () { ... });
```

Al hacer clic en "Comentarios", almacena el ID de publicacion en `localStorage` y redirige a `post.html`.

---

### Auto-ajuste de Textarea

```javascript
texto.addEventListener("input", function() {
    this.style.height = "auto"
    let nuevaAlt = Math.min(this.scrollHeight, altmax)
    this.style.height = nuevaAlt + "px"
});
```

**Constante:** `altmax = 300` (altura maxima en pixeles)

---

## Script Profile

### Ubicacion
`js/profile.js`

### Proposito
Maneja el ajuste responsivo de elementos del perfil cuando cambia el tamano de la ventana.

### Funcion Principal

#### `ajustarCosas()`
Ajusta el tamano de elementos del perfil segun el ancho de la pantalla.

```javascript
function ajustarCosas()
```

**Punto de quiebre:** 576px

| Elemento | Desktop (>576px) | Mobile (<576px) |
|----------|------------------|-----------------|
| Botones | `btn-lg` | `btn-sm` |
| Foto perfil | `.perfil` (200px) | `.perfilxs` (100px) |
| Portada | `.portada` (300px) | `.portadaxs` (150px) |

**Eventos:**
```javascript
window.addEventListener("resize", ajustarCosas);
ajustarCosas(); // Ejecucion inicial
```

---

## Script Profile Posts

### Ubicacion
`js/profile-posts.js`

### Proposito
Carga las publicaciones del usuario actual en su perfil.

### Funciones Principales

#### `PublicacionesUsuario()`
Obtiene las publicaciones del usuario actual.

```javascript
function PublicacionesUsuario()
```

**Endpoint:** `dominio + "Publicaciones/all/" + matricula + "/" + matricula`

**Diferencia con `Publicaciones()` en `js/index.js`:**
- El segundo parametro `matricula` indica que filtra solo las publicaciones del usuario

---

#### `crearPublicacion()`
Similar a `js/index.js` pero sin la logica de switch de errores detallada.

---

## Script Profile Likes Posts

### Ubicacion
`js/profile-likes-posts.js`

### Proposito
Carga las publicaciones que el usuario ha dado like.

### Funciones Principales

#### `PublicacionesLike()`
Obtiene las publicaciones liked por el usuario.

```javascript
function PublicacionesLike()
```

**Endpoint:** `dominio + "Likes/" + matricula + "/" + matricula`

---

#### `eliminarLikePost(idPub, botonLike)`
Elimina un like y remueve la publicacion de la lista.

```javascript
function eliminarLikePost(idPub, botonLike)
```

**Diferencia con `eliminarLike()` en `js/api-connection.js`:**
- No decrementa el contador visualmente
- Remueve directamente la publicacion del DOM (`pub.remove()`)

---

## Script Post

### Ubicacion
`js/post.js`

### Proposito
Maneja la vista detallada de una publicacion y su sistema de comentarios.

### Funciones Principales

#### `vistaPublicacion()`
Carga los datos de la publicacion actual.

```javascript
function vistaPublicacion()
```

**Endpoint:** `dominio + "Publicaciones/" + matricula + "/" + idPub`

**Fuente del ID:** `localStorage.getItem("idPub")`

---

#### `comentarios()`
Carga todos los comentarios de la publicacion.

```javascript
function comentarios()
```

**Endpoint:** `dominio + "Comentarios/Publicacion/" + matricula + "/" + idPub`

**Renderizado:**
- Los comentarios se insertan al final de la lista (`append()`)
- La publicacion principal se inserta al inicio (`prepend()`)

---

#### `crearComentario()`
Crea un nuevo comentario en la publicacion.

```javascript
function crearComentario()
```

**Endpoint:** `dominio + "Comentarios"`

**Comportamiento:**
1. Incrementa el contador de comentarios
2. Actualiza el boton de comentarios
3. Llama a `ComentarioNuevo()` para renderizar

---

#### `editarComentario(idCom, nuevoContenido)`
Edita un comentario existente.

```javascript
function editarComentario(idCom, nuevoContenido)
```

**Endpoint:** `dominio + "Comentarios/" + idCom`

**Metodo HTTP:** PUT

---

#### `eliminarComentario(idCom)`
Elimina un comentario de la publicacion.

```javascript
function eliminarComentario(idCom)
```

**Endpoint:** `dominio + "Comentarios/" + idCom`

**Metodo HTTP:** DELETE

**Comportamiento:**
1. Decrementa el contador de comentarios
2. Remueve el elemento del DOM
3. Verifica que no sea menor a 0

---

#### `ComentarioNuevo(idCom)`
Carga y renderiza un comentario recien creado.

```javascript
function ComentarioNuevo(idCom)
```

**Endpoint:** `dominio + "Comentarios/" + matricula + "/" + idCom`

---

### Modales Especificos

#### `modalEliminarVisPub`
Modal para eliminar la publicacion desde la vista de publicacion.

```javascript
$("#modalEliminarVisPub").on("show.bs.modal", function (event) { ... });
$("#footerEliminarVisPub .btn-danger").on("click", function () { ... });
```

#### `modalEditarCom` y `modalEliminarCom`
Modales para editar y eliminar comentarios.

---

## Estructura HTML

### Plantilla Base

Todas las paginas siguen la misma estructura base:

```html
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Titulo de la Pagina</title>
    <!-- CDN CSS -->
    <!-- Estilos propios -->
    <!-- Favicon -->
</head>
<body class="bg-dark text-white">
    
    <!-- Navbar -->
    <nav class="navbar ... fixed-top">
        <!-- Navegacion -->
    </nav>

    <!-- Contenido Principal -->
    <div class="container" data-bs-theme="dark">
        <!-- Contenido especifico de la pagina -->
    </div>

    <!-- Footer -->
    <footer class="bg-dark-subtle ... py-5">
        <!-- Informacion del footer -->
    </footer>

    <!-- CDN JS (orden importante) -->
    <!-- Scripts propios -->
</body>
</html>
```

### Navbar

```html
<nav class="navbar navbar-expand-lg bg-dark-subtle border-bottom border-body fixed-top">
    <div class="container-fluid">
        <a class="navbar-brand" href="index.html">
            <img src="images/logo.png" alt="Logo" height="30" class="d-inline-block align-text-top logo me-2">
            Loopify
        </a>
        <!-- Menu toggle -->
        <!-- Navegacion -->
        <!-- Foto de perfil -->
    </div>
</nav>
```

### Contenedor de Publicaciones

```html
<div id="Publicaciones">
    <!-- Publicaciones generadas dinamicamente -->
</div>
```

### Estructura de Publicacion (Renderizado JS)

```html
<div class="card mb-3 clrtar" id="publicacion-{idPublicacion}">
    <div class="card-body">
        <div class="d-flex mb-3">
            <img src="{foto}" alt="Perfil" class="border border-secondary border-3 rounded-circle" height="60">
            <div class="ps-3">
                <h5 class="card-title {espOp}">{nombre}</h5>
                <h6 class="card-subtitle mb-1 text-body-secondary">{idUsuario}</h6>
                <p class="small text-body-secondary">Publicacion #{idPublicacion}, {fechaFormateada}</p>
            </div>
        </div>
        {opciones}
        <p class="card-text">{contenido}</p>
    </div>
    <div class="card-footer text-body-secondary text-center">
        <div class="btn-group w-100">
            <button type="button" class="btn likebtn" data-id-publicacion="{idPublicacion}">
                <i class="bi {tipoLike}"></i>{cantidadLikes} Me gusta
            </button>
            <button type="button" class="btn combtn" data-id-publicacion="{idPublicacion}">
                <i class="bi bi-chat-left"></i>{cantidadComentarios} Comentarios
            </button>
        </div>
    </div>
</div>
```

### Menu de Opciones (Solo Dueno)

```html
<div class="dropdown position-absolute top-0 end-0 p-2">
    <button class="btn dropdown-toggle" type="button" data-bs-toggle="dropdown">
        <i class="bi bi-gear-fill"></i>
    </button>
    <ul class="dropdown-menu">
        <li>
            <a class="dropdown-item" href="#" data-bs-toggle="modal" data-bs-target="#modalEditar" 
               data-id-publicacion="{idPublicacion}" data-contenido="{contenido}">
                <i class="bi bi-pencil-square me-1"></i>Editar
            </a>
        </li>
        <li>
            <a class="dropdown-item" href="#" data-bs-toggle="modal" data-bs-target="#modalEliminar" 
               data-id-publicacion="{idPublicacion}">
                <i class="bi bi-trash me-1"></i>Eliminar
            </a>
        </li>
    </ul>
</div>
```

---

## Estilos CSS

### Ubicacion
`styles/layout.css`

### Reset Global

```css
* {
    box-sizing: border-box;
}
  
html, body {
    overflow-x: hidden;
}
```

### Estructura

```css
.container {
    padding-top: 50px;  /* Espacio para navbar fija */
}
```

### Logo

```css
.logo {
    filter: invert(100%);  /* Invierte colores para tema oscuro */
}
```

### Tema Oscuro de Tarjetas

```css
.clrtar {
    background-color: #093950;  /* Color azul oscuro para tarjetas */
}
```

### Clases de Perfil y Portada

```css
/* Desktop */
.perfil {
    height: 200px;
}

.portada {
    height: 300px;
    object-fit: cover;
    width: 100%;
}

/* Mobile */
.perfilxs {
    height: 100px;
}

.portadaxs {
    height: 150px;
    object-fit: cover;
    width: 100%;
}
```

---

## Comunicacion entre Paginas

### Uso de localStorage

El proyecto utiliza `localStorage` para pasar datos entre paginas:

```javascript
// Guardar (en index.html, profile.html, etc.)
localStorage.setItem("idPub", idPub);

// Leer (en post.html)
let idPub = localStorage.getItem("idPub");
```

**Dato compartido:**
- `idPub`: ID de la publicacion seleccionada para ver en detalle

### Flujo de Navegacion

```
index.html
    |
    +-- Clic en "Comentarios" --> localStorage.setItem("idPub", id)
    |                               window.location.href = "post.html"
    |
    v
post.html
    |
    +-- Lee localStorage.getItem("idPub")
    +-- Carga datos de la publicacion
    +-- Carga comentarios
```

---

## Manejo de Errores

### Patron de Manejo AJAX

Todas las llamadas AJAX siguen el mismo patron:

```javascript
$.ajax({
    url: dominio + "endpoint",
    type: 'METODO',
    contentType: "application/json; charset=utf-8",
    dataType: 'json',
    data: JSON.stringify({ /* payload */ }),
    crossDomain: true
}).done(function (result) {
    // Exito: procesar resultado
    console.log(result);
}).fail(function (xhr, status, error) {
    // Error: mostrar notificacion
    let codigoRespuesta = xhr.status;
    Swal.fire({
        icon: "error",
        title: "Titulo del error",
        text: "Mensaje descriptivo. Codigo: " + codigoRespuesta
    });
});
```

### Notificaciones con SweetAlert2

**Error Generico:**
```javascript
Swal.fire({
    icon: "error",
    title: "Vaya, parece que hubo un error",
    text: "Tuvimos problemas [accion]. Codigo de respuesta: " + codigoRespuesta
});
```

**Errores Especificos (crearPublicacion en `js/index.js`):**
```javascript
switch(codigoRespuesta) {
    case 400:
        Swal.fire({
            icon: "warning",
            title: "Ups, no podemos publicar eso",
            text: "Verifica que tu publicacion sea mayor que tres caracteres y menor que quinientos."
        });
        break;
    case 401:
        Swal.fire({
            icon: "error",
            title: "No estas autorizado",
            text: "Parece que no tienes permisos para realizar esta accion."
        });
        break;
    case 429:
        Swal.fire({
            icon: "warning",
            title: "Ey, mas despacio velocista",
            text: "Recuerda que debes esperar minimo un minuto para volver a publicar."
        });
        break;
    case 500:
        Swal.fire({
            icon: "error",
            title: "Error del servidor",
            text: "Parece que se nos cayo el server, intentalo de nuevo."
        });
        break;
    default:
        Swal.fire({
            icon: "error",
            title: "Error desconocido",
            html: "Tuvimos problemas [accion].<br>Codigo: " + codigoRespuesta
        });
        break;
}
```

---

## Validacion de Formularios

### Validacion HTML5 Nativa

```html
<form id="publicar" class="needs-validation" novalidate>
    <textarea class="form-control" id="textopub" rows="3" required></textarea>
    <input type="submit" class="btn btn-primary" value="Publicar">
</form>
```

### Manejo con jQuery

```javascript
$("#publicar").submit(function (event) {
    if (!this.checkValidity()) {
        event.preventDefault();
        event.stopPropagation();
    } else {
        crearPublicacion();
        event.preventDefault();
    }
    this.classList.add('was-validated');
});
```

**Comportamiento:**
1. `checkValidity()` valida segun atributos HTML (ej: `required`)
2. Si invalido: previene envio, detiene propagacion
3. Si valido: ejecuta la funcion de creacion
4. Siempre previene el envio por defecto del formulario
5. `was-validated` activa los estilos de validacion de Bootstrap

---

## Convenciones de Codigo

### Nomenclatura de Variables y Funciones

| Tipo | Convencion | Ejemplo |
|------|------------|---------|
| Variables | camelCase | `idPublicacion`, `fechaTexto` |
| Constantes | camelCase | `altmax` |
| Funciones | PascalCase | `crearPublicacion()`, `Publicaciones()` |
| IDs de elementos | kebab-case | `textopub`, `modalEditar` |
| Clases CSS | kebab-case | `.btn-primary`, `.clrtar` |

### Estructura de Funciones AJAX

```javascript
function nombreFuncion(parametros) {
    $.ajax({
        url: dominio + "endpoint",
        type: 'METODO',
        contentType: "application/json; charset=utf-8",
        dataType: 'json',
        data: JSON.stringify({
            // payload
        }),
        crossDomain: true
    }).done(function (result) {
        // Logica de exito
    }).fail(function (xhr, status, error) {
        // Logica de error
    });
}
```

### Uso de Template Literals

```javascript
let publicacion = `
    <div class="card" id="publicacion-${publicacionresponse.idPublicacion}">
        <p class="card-text">${contenido}</p>
    </div>
`;
$("#Publicaciones").append(publicacion);
```

### jQuery Selectores

```javascript
// Por ID
$("#Publicaciones")

// Por clase
$(".likebtn")

// Delegacion de eventos
$("#Publicaciones").on("click", ".likebtn", function () { ... });

// Data attributes
$(this).data("id-publicacion")
```

### Formateo de Fechas

```javascript
let fecha = publicacionresponse.fechaPublicacion;
let fechaTexto = moment(fecha).locale('es').format('L');
```

**Salida:** "15 de marzo de 2024" (formato corto espanol)

---

## Notas Importantes para Contribuidores

### No Eliminar Contenido Original
El README.md contiene informacion del examen original que debe conservarse.

### Compatibilidad con CORS
El parametro `crossDomain: true` es necesario para permitir peticiones a dominios diferentes.

### Manejo de Estados de Likes
El estado visual del like se determina por la clase del icono:
- `bi-hand-thumbs-up`: No liked
- `bi-hand-thumbs-up-fill`: Liked

### Actualizacion de la API
Si la API cambia de dominio, actualizar la variable `dominio` en todos los scripts.

### Seguridad
- La `llave` de API no debe exponerse en repositorios publicos
- Considerar usar variables de entorno en produccion

---

## Recursos Adicionales

- [Documentacion de jQuery](https://api.jquery.com/)
- [Documentacion de Bootstrap 5](https://getbootstrap.com/docs/5.3/)
- [Documentacion de SweetAlert2](https://sweetalert2.github.io/)
- [Documentacion de Moment.js](https://momentjs.com/docs/)
- [Bootstrap Icons](https://icons.getbootstrap.com/)