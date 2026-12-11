# SCALA TRANSPORTES

App web de solicitudes de transporte (camión y buseta). Funciona en cualquier navegador, se instala en el celular como una app y no requiere cuenta de Claude.

- **Administrador:** daniel.moreno@scala.cr. Al registrarse con ese correo queda como administrador automáticamente.
- **Costo:** US$0. Usa Supabase (plan gratuito) y GitHub Pages (gratuito).

---

## Paso 1 · Crear la base de datos (Supabase), unos 10 minutos

1. Entre a **supabase.com** y toque **Start your project**. Cree una cuenta (puede usar su correo de Google).
2. Toque **New project**.
   - Name: `scala-transportes`
   - Database password: invente una y guárdela.
   - Region: la más cercana, por ejemplo *East US*.
   - Plan: **Free**.
3. Espere unos 2 minutos a que se cree el proyecto.
4. En el menú izquierdo abra **SQL Editor** y toque **New query**. Pegue **todo** el contenido del archivo `supabase/schema.sql` y toque **Run**. Debe aparecer *Success*.
5. En el menú izquierdo abra **Authentication** y luego **Sign In / Providers** (en algunas versiones: *Providers → Email*). **Apague "Confirm email"** y guarde.
   Así nadie tiene que confirmar el correo: crea su cuenta y queda esperando su aprobación dentro de la app.
6. Abra **Project Settings → API** (o el botón **Connect** arriba) y copie dos datos:
   - **Project URL**, que se ve así: `https://abcdefgh.supabase.co`
   - **anon public key**, una clave larga que empieza con `eyJ…`

## Paso 2 · Poner los datos en la app

Abra el archivo `config.js` con el Bloc de notas y reemplace los dos textos `PEGAR_AQUI…` por los datos del paso anterior. Guarde el archivo.

> La *anon key* puede quedar a la vista sin problema: está hecha para ser pública. La seguridad real la ponen las reglas de la base de datos, que ya vienen en `schema.sql`.

## Paso 3 · Publicar la app (GitHub Pages), unos 10 minutos

1. Entre a **github.com** y cree una cuenta, por ejemplo con el usuario `scala-cr`.
2. Toque **New repository**.
   - Name: `scala-transportes`
   - Visibilidad: **Public** (GitHub Pages es gratis para repositorios públicos)
   - Toque **Create repository**.
3. Toque **uploading an existing file** y arrastre **todo el contenido** de esta carpeta: `index.html`, `config.js`, `sw.js`, `manifest.webmanifest` y las carpetas `js`, `icons` y `supabase`. Toque **Commit changes**.
4. Vaya a **Settings → Pages**.
   - En *Source* elija **Deploy from a branch**.
   - Branch: **main**, carpeta **/(root)**.
   - Toque **Save**.
5. En 1 o 2 minutos su app queda en:
   **`https://SU-USUARIO.github.io/scala-transportes/`**
6. De vuelta en Supabase, abra **Authentication → URL Configuration** y ponga ese link en **Site URL**.

*(Opcional)* Si la empresa controla el dominio scala.cr, en *Settings → Pages → Custom domain* puede usar algo como `transportes.scala.cr`.

## Paso 4 · Primer ingreso

1. Abra el link y toque **Crear cuenta** con **daniel.moreno@scala.cr**. Entra directo como administrador.
2. Envíe el link al equipo y a los choferes. Cada uno toca **Crear cuenta**.
3. A usted le aparecen en la pestaña **Usuarios**. Elija su función (*Pide transporte*, *Chofer del camión* o *Chofer de la buseta*) y toque **Dar acceso**. La pantalla de la persona se abre sola.

### Instalar en el celular, como una app

- **Android (Chrome):** abra el link, toque el menú **⋮** y luego **Instalar app** o **Agregar a pantalla de inicio**.
- **iPhone (Safari):** abra el link, toque **Compartir** y luego **Agregar a pantalla de inicio**.

Queda un ícono amarillo con el camión. La sesión queda guardada y el chofer no tiene que volver a escribir su contraseña.

---

## Uso diario y mantenimiento

- **Contraseña olvidada:** en Supabase abra **Authentication → Users**, busque a la persona y use **Send password recovery**. También puede borrar el usuario para que cree su cuenta de nuevo.
- **Cambios en la app:** pídalos a Claude. Para que Claude los publique directamente, conecte su cuenta de GitHub en claude.ai (Configuración → Conectores) y comparta el repositorio en el chat. Cada cambio se publica solo en 1 o 2 minutos. Si prefiere hacerlo a mano, suba el archivo nuevo en GitHub con *Add file → Upload files*.
- Al publicar cambios, suba el número de `VERSION` en `sw.js` (por ejemplo `scala-v2`) para que los celulares tomen la versión nueva de inmediato.

### Límites del plan gratuito (de sobra para este uso)

- **Base de datos:** 500 MB.
- **Fotos y documentos:** 1 GB. La app reduce las fotos a unos 200 KB cada una, así que caben miles.
- Supabase **pausa** los proyectos gratuitos que pasan **7 días sin uso**. Con uso diario no pasa. Si se pausa, se reactiva desde el panel de Supabase con un botón.
- Los adjuntos quedan en una carpeta pública con nombres imposibles de adivinar: solo los ve quien tiene el enlace desde la app.

## Archivos

| Archivo | Para qué sirve |
|---|---|
| `index.html` | La app completa |
| `config.js` | Conexión con Supabase (los 2 datos del paso 2) |
| `js/supabase.js` | Librería de Supabase, incluida para no depender de otros sitios |
| `sw.js`, `manifest.webmanifest`, `icons/` | Hacen que se instale como app y abra rápido gastando pocos datos |
| `supabase/schema.sql` | Tablas, reglas de acceso y almacenamiento de adjuntos |
