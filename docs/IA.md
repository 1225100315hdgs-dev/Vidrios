# Inteligencia artificial

La app usa **Gemini** de Google mediante **Firebase AI Logic** con el
proveedor **Gemini Developer API**:

- Funciona en el **plan gratuito Spark** (con los límites de la capa gratuita).
- No necesita servidor ni Cloud Functions.
- La clave de Gemini la guarda Firebase; **no va dentro de la app**.
- Paquete: `firebase_ai: 5.3.0`. Modelo: `gemini-flash-latest` (el Flash vigente); si no existe en el proyecto, usa `gemini-2.5-flash`.

## Activarla (una sola vez)
1. Entra a https://console.firebase.google.com › proyecto **vidrio-presupuestos-hdgs**.
2. Menú **AI Logic** (en "Compilación" o "AI") › **Comenzar**.
3. Elige **Gemini Developer API** (no requiere facturación) y confirma. Firebase activa las APIs y crea la clave.
4. En PowerShell, dentro del proyecto: `flutter pub get` y `flutter run`.

Si la IA responde "La IA no está activada en Firebase", falta el paso 3.

## Vidrín, el personaje
La IA se llama **Vidrín**: un pequeño panel de vidrio con cara (dibujado en
código, sin imágenes) que flota, parpadea, mira hacia arriba cuando piensa y
mueve la boca cuando responde.

- **Burbuja flotante** sobre todas las pestañas. Se arrastra a cualquier lado y
  se pega a la orilla; recuerda su posición. La primera vez saluda.
- **Tocar** la burbuja abre su **ventana**: un panel de cristal que crece desde
  la burbuja, con la cara de Vidrín, su estado (pensando / escribiendo), el chat,
  el botón para leer una hoja y la opción de pantalla completa.
- **Mantener presionado**: hablar, leer hoja u ocultar. Se vuelve a mostrar en
  **Ajustes › Vidrín**.
- La conversación no se pierde al cerrar la ventana; "Nueva conversación" la reinicia.
- Mientras responde, la burbuja muestra un punto ámbar.

## Funciones
| Función | Dónde | Qué envía a Gemini |
|---|---|---|
| Leer hoja con IA | Inicio › "Leer hoja de medidas con IA" o Herramientas | La foto que eliges |
| Vidrín (chat) | Burbuja flotante, tarjeta de Inicio, Ajustes o Herramientas | Tu pregunta, el nombre del negocio y los precios del catálogo |
| Mejorar mensaje | Mensajes rápidos › al abrir una plantilla: Más amable / Más formal / Más corto | El texto del mensaje |
| Analizar con IA | Ajustes › Reportes | Un resumen numérico, sin datos de clientes |

### Leer hoja con IA
Toma la foto de la hoja, nota o pizarrón del cliente. La IA lee las medidas en cm, mm, m o pulgadas (con fracciones como 47 1/2"), las convierte a centímetros y marca las dudosas. Tocas una medida para corregirla, agregas o quitas filas y **Cotizar con N medidas** abre la cotización con ancho, alto y piezas ya escritos.

### Vidrín (chat)
Conoce tu catálogo y tus precios: recomienda vidrio y grosor, estima precios mostrando la cuenta (m² × precio), explica diferencias entre vidrios y redacta mensajes. Las respuestas se pueden copiar o compartir. Siempre recomienda templado o laminado en baños, puertas, barandales y mesas.

## Límites y cuidados
- **60 usos al día por teléfono** (se reinicia a medianoche) para no agotar la capa gratuita. Cada lectura de hoja, mensaje de chat, mejora de texto o análisis cuenta como un uso.
- Si se alcanza el límite gratuito de Google, la app avisa y se puede intentar unos minutos después.
- La IA puede equivocarse: revisa medidas y precios antes de cortar o cobrar.
- No se guardan las fotos ni las conversaciones. El aviso de privacidad lo explica.
- Opcional, más seguridad: activar **App Check** (Play Integrity) en Firebase para que solo tu app use la IA. No funciona en teléfonos Huawei sin Google.

## Código
- `lib/features/ia/domain/ia.dart`: instrucciones, lectura de respuestas, límite diario y mensajes de error (sin Firebase, con pruebas).
- `lib/features/ia/data/servicio_ia.dart`: llamadas a Gemini con salida JSON estructurada para las medidas y chat con respuesta en tiempo real.
- `lib/features/ia/presentation/`: `vidrin_avatar.dart` (el personaje), `burbuja_vidrin.dart` (burbuja y ventana), `asistente_ia_pantalla.dart` (chat), `leer_hoja_ia_pantalla.dart` y la tarjeta de Inicio.
- `lib/features/ia/data/conversacion_vidrin.dart`: la conversación compartida y la opción de mostrar u ocultar la burbuja.
- Pruebas: `test/features/ia_test.dart`.
