# Conectar NAVE Señal con Facebook e Instagram

Se hace una sola vez y toma cerca de media hora. Hazlo con el usuario de Facebook que administra las páginas de NAVE. Los pasos 1 a 5 ya están hechos para NAVE: quedan aquí como referencia.

## Antes de empezar

- **Una página de Facebook por marca.** Meta publica en páginas, no en perfiles personales. Necesitas una para NAVE Café y otra para NAVE Systems, y tu usuario debe tener control total de ambas. [Crear una página](https://www.facebook.com/pages/create)
- **Instagram en modo profesional.** En la app de Instagram entra a Configuración, Tipo de cuenta y herramientas, y cambia a cuenta profesional de empresa.
- **Cada Instagram vinculado a su página.** En la página de Facebook entra a Configuración, Cuentas vinculadas, Instagram. Sin este paso la app encuentra la página pero no el Instagram.
- **Una dirección con la política de privacidad.** Meta la pide para activar la app. La de NAVE ya está publicada.

## 1. Crea la app en Meta

1. Entra a [developers.facebook.com/apps/creation](https://developers.facebook.com/apps/creation/) y acepta el registro de desarrollador si es tu primera vez.
2. Escribe el nombre y tu correo. No uses las palabras Facebook, Insta ni Meta en el nombre, porque Meta lo rechaza. La de NAVE se llama **Nave Señal**.
3. Marca estos cinco casos de uso:
   - **Administrar todo en tu página**
   - **Administrar mensajes y contenido en Instagram**
   - **Interactuar con los clientes en Messenger from Meta**
   - **Conectarte con los clientes a través de WhatsApp**
   - **Medir los datos de rendimiento de los anuncios con la API de marketing**
4. Elige el portafolio comercial de NAVE, el mismo donde están las páginas, la cuenta publicitaria y WhatsApp.

Es una app aparte de «Nave Café Barista», la que usa Houston. Así ninguna de las dos cambia lo que hace la otra.

## 2. Agrega los permisos

En **Casos de uso**, abre cada uno con **Personalizar** y agrega lo que falte. Son 17:

- **Publicar:** `pages_show_list`, `pages_read_engagement`, `pages_read_user_content`, `pages_manage_posts`, `pages_manage_engagement`, `instagram_basic`, `instagram_content_publish`, `instagram_manage_comments`, `business_management`
- **Mensajes:** `pages_messaging`, `pages_manage_metadata`, `instagram_manage_messages`
- **Campañas y resultados:** `ads_read`, `read_insights`, `instagram_manage_insights`
- **WhatsApp:** `whatsapp_business_management`, `whatsapp_business_messaging`

En Instagram elige la configuración **con inicio de sesión de Facebook**, no la de Instagram. Cada app de Meta admite solo una de las dos, y NAVE Señal usa la de Facebook porque sirve para ambas redes.

Si al entrar aparece «Invalid Scopes», falta agregar en la app el permiso que nombra el mensaje. Meta agrega por su cuenta los que otro permiso necesita, como `pages_read_user_content`.

## 3. Autoriza la ventana de entrada

1. En el menú izquierdo abre **Inicio de sesión con Facebook para empresas** y luego **Configuración**.
2. Activa **Inicio de sesión de OAuth en navegadores insertados**.
3. La dirección que usa la app es `https://www.facebook.com/connect/login_success.html`. Meta no deja agregarla a la lista, porque es una dirección de Facebook, pero su validador la acepta como válida. No hace falta hacer nada más.

## 4. Conecta desde NAVE Señal

1. En Meta abre **Configuración de la app, Básica**. Ahí están el identificador y la clave secreta.
2. En NAVE Señal abre Ajustes, Cuentas. Pega los dos. La clave se guarda en el Llavero de tu Mac.
3. Presiona **Entrar con Facebook**. Tu contraseña la escribes en la página de Facebook y la app no la ve.
4. Cuando Facebook pregunte, marca las dos páginas y los Instagram, y acepta todos los permisos.
5. Elige qué página corresponde a Café y cuál a Systems. La app guarda el permiso y lo manda a la nube para publicar con la Mac apagada.

### Volver a vincular una sola página

En Ajustes, Cuentas, cada marca tiene su botón **Volver a vincular**.

- **Renovar** pide otra vez el permiso de esa página y vuelve a leer su Instagram. Úsalo si dejó de publicar o si le vinculaste un Instagram. Lo programado sigue igual.
- **Cambiar a esta** pasa la marca a otra página. Lo que Facebook tenía programado se retira de la anterior y se programa en la nueva a la misma hora.

La otra marca no se toca en ninguno de los dos casos. Si tienes que entrar otra vez con Facebook, deja marcadas las páginas de las dos marcas: Facebook retira el permiso de las que desmarques.

## 5. Activa la app en Meta

Mientras la app de Meta esté en modo desarrollo, lo que publique en Facebook solo lo ven las personas con un rol en ella. Para que lo vea todo el mundo:

1. En **Configuración de la app, Básica** agrega el ícono, la categoría, la política de privacidad y la dirección para eliminar datos.
2. En el menú izquierdo abre **Publicar**, revisa la lista y confirma.

Para publicar, leer mensajes y ver resultados en cuentas que administran personas con un rol en la app, Meta no debería pedir su revisión. Si en algún momento limita los mensajes de clientes a personas con un rol, hay que pedir **acceso avanzado** para `pages_messaging`, `instagram_manage_messages` y `whatsapp_business_messaging`. Eso incluye verificar el negocio y grabar un video de la app en uso.

## 6. Activa WhatsApp

WhatsApp no deja consultar los mensajes: los envía a una dirección. Por eso llegan primero a la nube de NAVE Señal y de ahí a tu Mac.

1. En NAVE Señal abre Ajustes, Mensajes y resultados, y presiona **Buscar números**. Elige el +503 2501 5032.
2. La app muestra una dirección y una palabra. Cópialas en Meta, en la app Nave Señal, **WhatsApp, Configuración**, y guarda. Después suscribe los campos `messages` y `smb_message_echoes`.
3. Vuelve a NAVE Señal y presiona **Empezar a recibir**.

El número sigue funcionando en el celular y Houston sigue igual. **No registres ni migres el 2501 5032 en la API**, aunque Meta lo ofrezca: lo sacaría del celular.

Desde la app se responde dentro de las 24 horas siguientes al último mensaje de la persona. Meta cobra estas respuestas desde octubre de 2026, con mil sin costo al mes. Las que envías desde el celular no se cobran.

## 7. Elige la cuenta publicitaria

En NAVE Señal abre Resultados. La primera vez pide elegir la cuenta de cada marca. La app solo la lee: no crea, pausa ni cambia presupuestos.

## 8. Prueba

Crea una historia sencilla, prográmala para dentro de quince minutos y cierra la Mac. En Actividad queda el registro con el enlace a lo publicado.

## Si algo falla

- **No aparece la página.** Entra otra vez y revisa que la hayas marcado en la lista de Facebook. También puede faltar `business_management` si la página vive en un portafolio.
- **Aparece la página sin Instagram.** Falta vincularlos o el Instagram sigue siendo personal.
- **La conexión caducó.** Pasa si cambias tu contraseña de Facebook o quitas el permiso. Entra otra vez desde Ajustes, Cuentas.
- **Se publicó pero nadie lo ve en Facebook.** La app de Meta sigue en modo desarrollo. Repite el paso 5.
- **No llegan los mensajes de Instagram.** En la app de Instagram entra a Configuración, Mensajes y respuestas a historias, Controles de mensajes, Herramientas conectadas, y activa **Permitir acceso a los mensajes**. Si sigue vacío, falta el acceso avanzado que explica el paso 5.
- **No llegan los mensajes de WhatsApp.** Revisa en Meta que la dirección esté guardada y los dos campos suscritos, y presiona **Activar otra vez**.
- **Campañas o WhatsApp piden entrar otra vez.** El permiso de tu usuario dura 60 días. Entrar de nuevo lo renueva. Publicar y leer Facebook e Instagram no caduca.
- **Falla solo una marca.** Usa **Volver a vincular** en esa marca.

## Lo que Meta no permite por esta vía

- Stickers, música, encuestas o enlaces interactivos dentro de las historias. La historia sale como imagen o video. La app te ofrece recordatorio cuando quieras agregarlos a mano desde el teléfono.
- Más de 100 publicaciones de Instagram en 24 horas.
- Editar una foto o un video de Instagram ya publicado.

## LinkedIn y TikTok

Las dos quedan preparadas en el editor, con sus formatos, límites y opciones. Mientras no estén aprobadas, NAVE Señal te avisa a la hora con el texto copiado y los archivos listos.

- **LinkedIn** exige una página de empresa y solicitar **Community Management API**. Primero aprueban el nivel de desarrollo y después piden un video de la herramienta funcionando para el nivel estándar.
- **TikTok** exige registrar una app, solicitar **Content Posting API** y pasar una auditoría. Antes de aprobarla, todo lo publicado queda privado. Su guía excluye las herramientas de uso solamente interno, así que la aprobación no está asegurada.

## Qué datos guarda la app

- **WhatsApp:** teléfono, nombre de perfil, texto, fecha, estado y referencia del archivo recibido. Quedan en la nube de NAVE Señal y en tu Mac durante 180 días, y después se borran solos. Los archivos no se guardan en la nube.
- **Facebook e Instagram:** las conversaciones quedan solo en tu Mac, también por 180 días.
- **Campañas y resultados:** se leen al momento y quedan solo en tu Mac.
- **Borrar:** el menú **Más** de cada conversación la quita de la Mac y, si es de WhatsApp, también de la nube.

Los mensajes no se envían a ningún servicio de inteligencia artificial ni entran en los respaldos de la app.
