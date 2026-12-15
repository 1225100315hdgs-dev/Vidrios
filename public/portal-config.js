// Configuración web de Firebase para el portal del cliente (c.html).
// Cómo llenarla (una sola vez):
//   1. Firebase Console › proyecto "vidrio-presupuestos-hdgs" › ⚙ Configuración del proyecto
//      › Tus apps › Agregar app › Web (</>) › nombre "Portal" (sin Hosting).
//   2. Copia los valores de "firebaseConfig" aquí abajo.
//   3. firebase deploy --only hosting
// Estos valores NO son secretos: las reglas de Firestore protegen los datos.
window.PORTAL_CONFIG = {
  apiKey: 'AIzaSyD5zHx0Qr8zAmn5OjhZV8e0KYpqEmpZuN4',
  authDomain: 'vidrio-presupuestos-hdgs.firebaseapp.com',
  projectId: 'vidrio-presupuestos-hdgs',
  appId: '1:821839030985:web:0e226363c91fcea3f7bb18',
};
