// Configuración web de Firebase para el portal del cliente (c.html).
// Cómo llenarla (una sola vez):
//   1. Firebase Console › proyecto "vidreria" › ⚙ Configuración del proyecto
//      › Tus apps › Agregar app › Web (</>) › nombre "Portal" (sin Hosting).
//   2. Copia los valores de "firebaseConfig" aquí abajo.
//   3. firebase deploy --only hosting
// Estos valores NO son secretos: las reglas de Firestore protegen los datos.
window.PORTAL_CONFIG = {
  apiKey: 'PEGA_AQUI_TU_API_KEY_WEB',
  authDomain: 'vidreria.firebaseapp.com',
  projectId: 'vidreria',
  appId: 'PEGA_AQUI_TU_APP_ID_WEB',
};
