# Reinicio nocturno de "Cafés hoy" (gratis, Google Apps Script)

Pone en **2** el contador de todos los pases "NAVE Café · Café gratis 1 año" cada noche, entre 12 y 1 AM (hora de El Salvador).

## 1. Crea la llave API en Passcreator (lo haces tú)
1. En Passcreator ve a **Integrations → API Keys → Create**.
2. Ponle de nombre "Reinicio cafés" y cópiala. **No la pegues en el chat.**

## 2. Crea el script
1. Ve a https://script.google.com con la cuenta de Google de Nave y haz clic en **Nuevo proyecto**. Ponle de nombre "NAVE · Reinicio cafés".
2. Borra el contenido y pega el código de abajo.
3. Ve a **Configuración del proyecto** (el engranaje) → **Propiedades del script** → **Agregar propiedad**:
   - Propiedad: `PASSCREATOR_API_KEY`
   - Valor: la llave que copiaste
4. En la misma pantalla, pon la **Zona horaria** en `(GMT-06:00) Central America Time - El Salvador`.

## 3. Pruébalo una vez
En el editor, elige la función `reiniciarCafes` y presiona **Ejecutar**. Google te pedirá permiso la primera vez; acéptalo. En el **Registro de ejecución** debe aparecer `OK 202`. Después de un minuto, el pase de prueba debe mostrar "HOY: 2 de 2".

## 4. Programa la ejecución diaria
Elige la función `crearDisparadorDiario` y presiona **Ejecutar** una sola vez. Desde ahí corre sola cada noche.

```javascript
const TEMPLATE_ID = 'b34898a3-af5e-4010-b03f-11be585a6913'; // NAVE Café · Café gratis 1 año
const CAFES_POR_DIA = 2;

function reiniciarCafes() {
  const apiKey = PropertiesService.getScriptProperties().getProperty('PASSCREATOR_API_KEY');
  if (!apiKey) throw new Error('Falta la propiedad PASSCREATOR_API_KEY');
  const body = {
    filter: { query: { templateId: TEMPLATE_ID, groups: [] } },
    data: { storedValue: CAFES_POR_DIA }
  };
  const res = UrlFetchApp.fetch('https://app.passcreator.com/api/v3/pass/bulk', {
    method: 'patch',
    contentType: 'application/json',
    headers: { Authorization: apiKey },
    payload: JSON.stringify(body),
    muteHttpExceptions: true
  });
  const code = res.getResponseCode();
  console.log((code >= 200 && code < 300 ? 'OK ' : 'ERROR ') + code + ' ' + res.getContentText().slice(0, 500));
  if (code >= 300) throw new Error('Passcreator respondió ' + code);
}

function crearDisparadorDiario() {
  ScriptApp.getProjectTriggers()
    .filter(t => t.getHandlerFunction() === 'reiniciarCafes')
    .forEach(t => ScriptApp.deleteTrigger(t));
  ScriptApp.newTrigger('reiniciarCafes').timeBased().everyDays(1).atHour(0).create();
  console.log('Listo: se reinicia todos los días entre 12 y 1 AM.');
}
```

Si la prueba da `ERROR`, copia solo el código y el mensaje de error (sin la llave) en el chat y lo ajusto.
