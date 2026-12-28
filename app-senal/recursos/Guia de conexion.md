# Conectar NAVE Señal con Facebook e Instagram

Se hace una sola vez y toma cerca de media hora. Hazlo con el usuario de Facebook que administra las páginas de NAVE. Los nombres de los botones aparecen en inglés porque así los muestra Meta.

## Antes de empezar

- **Una página de Facebook por marca.** Meta publica en páginas, no en perfiles personales. Necesitas una para NAVE Café y otra para NAVE Systems, y tu usuario debe tener control total de ambas. [Crear una página](https://www.facebook.com/pages/create)
- **Instagram en modo profesional.** En la app de Instagram entra a Configuración, Tipo de cuenta y herramientas, y cambia a cuenta profesional de empresa.
- **Cada Instagram vinculado a su página.** En la página de Facebook entra a Configuración, Cuentas vinculadas, Instagram. Sin este paso la app encuentra la página pero no el Instagram.
- **Una dirección con la política de privacidad.** Meta la pide para activar la app. Al final de esta guía hay un texto listo para subir a nave.company.

## 1. Crea la app en Meta

1. Entra a [developers.facebook.com/apps/creation](https://developers.facebook.com/apps/creation/) y acepta el registro de desarrollador si es tu primera vez.
2. En **App details** escribe el nombre, por ejemplo NAVE Publicaciones, y tu correo. No uses las palabras Facebook, Insta ni Meta en el nombre, porque Meta lo rechaza.
3. En **Use cases** marca **Manage everything on your Page** y **Manage messaging & content on Instagram**.
4. En **Business** elige el portafolio comercial de NAVE. Si todavía no existe, puedes crearlo ahí mismo. No hace falta verificarlo mientras solo publiques en tus propias cuentas.
5. Termina con **Go to dashboard**.

## 2. Agrega los permisos

En **Use cases**, abre cada caso con **Customize** y agrega lo que falte de esta lista.

En **Manage everything on your Page**:

- `pages_show_list`
- `pages_read_engagement`
- `pages_manage_posts`
- `pages_manage_engagement`
- `business_management`

En **Manage messaging & content on Instagram**, elige **API setup with Facebook Login** y presiona **Add all required permissions**. Después confirma que estén:

- `instagram_basic`
- `instagram_content_publish`
- `instagram_manage_comments`

Es importante elegir Facebook Login y no Instagram Login. Cada app de Meta admite solo una de las dos opciones, y NAVE Señal usa la de Facebook porque sirve para ambas redes.

## 3. Autoriza la ventana de entrada

1. En el menú izquierdo abre **Facebook Login for Business** y luego **Settings**.
2. En **Client OAuth settings** activa **Embedded Browser OAuth Login**.
3. En **Valid OAuth Redirect URIs** pega `https://www.facebook.com/connect/login_success.html` y guarda.

## 4. Conecta desde NAVE Señal

1. En Meta abre **App settings, Basic**. Ahí están **App ID** y **App secret**.
2. En NAVE Señal abre Ajustes, Cuentas. Pega el identificador y la clave secreta. La clave se guarda en el Llavero de tu Mac y permite que la conexión no caduque cada dos meses.
3. Presiona **Entrar con Facebook**. Tu contraseña la escribes en la página de Facebook y la app no la ve.
4. Cuando Facebook pregunte, marca las dos páginas y los dos Instagram, y acepta todos los permisos.
5. Elige qué página corresponde a Café y cuál a Systems. La app guarda el permiso y lo manda a la nube para publicar con la Mac apagada.

Si Facebook no deja entrar desde esa ventana, abre el [Explorador de la API](https://developers.facebook.com/tools/explorer/), elige tu app, agrega los mismos permisos, presiona **Generate Access Token** y pega el resultado en **O pega un permiso**.

## 5. Activa la app en Meta

Mientras la app de Meta esté en modo desarrollo, lo que publique en Facebook solo lo ven las personas con un rol en ella. Para que lo vea todo el mundo:

1. En **App settings, Basic** agrega el ícono, la categoría, la política de privacidad y la dirección para eliminar datos.
2. En el menú izquierdo abre **Publish**, revisa la lista y presiona **Publish**.

No necesitas App Review mientras la app publique solo en cuentas que tú administras.

## 6. Prueba

Crea una historia sencilla, prográmala para dentro de quince minutos y cierra la Mac. En Actividad queda el registro con el enlace a lo publicado.

## Si algo falla

- **No aparece la página.** Entra otra vez y revisa que la hayas marcado en la lista de Facebook. También puede faltar `business_management` si la página vive en un portafolio.
- **Aparece la página sin Instagram.** Falta vincularlos o el Instagram sigue siendo personal.
- **La conexión caducó.** Pasa si cambias tu contraseña de Facebook o quitas el permiso. Entra otra vez desde Ajustes, Cuentas.
- **Se publicó pero nadie lo ve en Facebook.** La app de Meta sigue en modo desarrollo. Repite el paso 5.

## Lo que Meta no permite por esta vía

- Stickers, música, encuestas o enlaces interactivos dentro de las historias. La historia sale como imagen o video. La app te ofrece recordatorio cuando quieras agregarlos a mano desde el teléfono.
- Más de 100 publicaciones de Instagram en 24 horas.
- Editar una foto o un video de Instagram ya publicado.

## LinkedIn y TikTok

Las dos quedan preparadas en el editor, con sus formatos, límites y opciones. Mientras no estén aprobadas, NAVE Señal te avisa a la hora con el texto copiado y los archivos listos.

- **LinkedIn** exige una página de empresa y solicitar **Community Management API**. Primero aprueban el nivel de desarrollo y después piden un video de la herramienta funcionando para el nivel estándar.
- **TikTok** exige registrar una app, solicitar **Content Posting API** y pasar una auditoría. Antes de aprobarla, todo lo publicado queda privado. Su guía excluye las herramientas de uso solamente interno, así que la aprobación no está asegurada.

## Texto para la política de privacidad

Sube este texto a una dirección como nave.company/privacidad y usa la misma en los dos campos que pide Meta. Revísalo antes de publicarlo.

> **Política de privacidad de NAVE Publicaciones**
>
> NAVE Publicaciones es una herramienta de uso propio. NAVE la utiliza para programar y publicar contenido en sus páginas de Facebook y cuentas de Instagram.
>
> La herramienta guarda el nombre y el identificador de esas páginas y cuentas, el permiso que Meta entrega para publicar y el contenido programado. No recoge datos de seguidores ni de visitantes, y no vende ni comparte información con terceros.
>
> El permiso de publicación se guarda cifrado. Los archivos programados se borran del servicio cuando terminan de publicarse.
>
> Para eliminar los datos, quita NAVE Publicaciones desde la configuración de Facebook, en Integraciones comerciales, o escribe a marketing@nave.company. Los borramos en un plazo de 30 días.
