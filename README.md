# Vidrio Presupuestos

> App Android para que una vidriería haga presupuestos de vidrio en menos de
> dos minutos, con precios exactos y sin que el cliente espere.

![Flutter](https://img.shields.io/badge/Flutter-3.47-02569B?logo=flutter)
![Firebase](https://img.shields.io/badge/Firebase-Spark%20(gratis)-FFCA28?logo=firebase)
![Android](https://img.shields.io/badge/Android-7.0%2B-3DDC84?logo=android)
![Versión](https://img.shields.io/badge/versión-1.0.0-blue)

**Distribución:** Huawei AppGallery · **Asignatura:** Desarrollo de Aplicaciones
Móviles, Unidad IV · Universidad Tecnológica del Norte de Guanajuato

---

## Contenido
1. [Propósito](#propósito)
2. [Funciones](#funciones)
3. [Requisitos](#requisitos)
4. [Instalación para usuarios (AppGallery)](#instalación-para-usuarios-appgallery)
5. [Uso](#uso)
6. [Instalación para desarrollo](#instalación-para-desarrollo)
7. [Estructura del repositorio](#estructura-del-repositorio)
8. [Pruebas](#pruebas)
9. [Publicación en AppGallery](#publicación-en-appgallery)
10. [Seguridad y privacidad](#seguridad-y-privacidad)
11. [Autor y contribuciones](#equipo-y-contribuciones)
12. [Documentación](#documentación)

## Propósito
En una vidriería, cotizar a mano (medir, calcular m², sumar pulido,
perforaciones e IVA) tarda y provoca errores: el cliente espera y a veces el
precio sale mal. **Vidrio Presupuestos** hace la cotización en una sola
pantalla, guarda la foto de la hoja de medidas del cliente como respaldo ante
reclamaciones y congela los precios para que el presupuesto no cambie
después.

**Usuarios:** el administrador de la vidriería (dueño, y socios si quiere)
y sus clientes, que con un código entran a ver SOLO sus cotizaciones.

## Funciones
| Área | Qué hace |
|---|---|
| Cotización rápida | Una sola pantalla: vidrio, varias medidas a la vez y total al momento |
| Medidas | Centímetros, metros, milímetros o pulgadas, con fracciones (`47 1/2"`) |
| Respaldo | Foto de la hoja de medidas del cliente dentro del presupuesto |
| Precios | Precio por m² editable, redondeo configurable, pulido, perforaciones, descuento e IVA |
| Precisión | Resumen antes de enviar, medidas validadas y precios congelados |
| Documentos | PDF para compartir por WhatsApp o correo; lista de cortes para el taller, sin precios |
| Catálogo | Vidrios y accesorios, favoritos, plantillas de trabajos |
| Clientes y ventas | Clientes, estados del presupuesto, galería de trabajos y gráfica de ventas |
| Clientes con cuenta | El cliente entra con un código: ve sus cotizaciones, las acepta o rechaza, firma, sigue su trabajo y sus puntos |
| Avisos | Recordatorios de seguimiento, aviso de vencimiento y notificaciones push |
| Sin internet | Guarda en el teléfono y sincroniza al volver la conexión |
| Demostración | Modo para probarla sin crear cuenta |
| Simulador visual | Sobre la foto del cliente, marca el vidrio y muestra esmerilado, polarizado, espejo, templado o reflecta con color de aluminio; se envía como imagen |
| Medir con foto | Medidas aproximadas con una referencia (hoja carta, tarjeta, flexómetro) que pasan directo a la cotización |
| Asistente de vidrio | 4 preguntas y sugiere vidrio, grosor y acabado con las razones para el cliente |
| Guía de cuidados | Limpieza y mantenimiento por tipo de vidrio y aluminio, lista para WhatsApp |
| Mensajes rápidos | Plantillas de WhatsApp: pedir medidas, seguimiento, aviso de corte, instalación y entrega |
| Seguimiento del trabajo | Línea de tiempo Cotizado → Aprobado → En corte → En instalación → Terminado, con aviso al cliente |
| Agenda de visitas | Calendario para ir a medir, recordatorio una hora antes y confirmación por WhatsApp |
| Programa de puntos | Puntos por compra y recomendación, canje por descuento y ranking de clientes |
| Tablero "Hoy" | Visitas del día, trabajos en corte o por instalar y material por agotarse, en Inicio |
| Portal del cliente | Enlace web donde el cliente ve su cotización, la aprueba y sigue su trabajo |
| Cobros y anticipos | Liga de pago y CLABE para pedir el anticipo por WhatsApp y en el portal |
| Firma del cliente | Firma de conformidad en el teléfono; aparece en el PDF |
| Optimizador de cortes | Cuántas hojas de vidrio se necesitan y dónde va cada pieza |
| Inventario | Hojas, perfiles y herrajes con aviso de lo que se agota y pedido al proveedor |
| Buscador universal | Una caja para encontrar clientes y cotizaciones, ir a cualquier herramienta o preguntarle a Vidrín |
| Vidrín te avisa | Avisos del día en Inicio: visitas, cotizaciones por vencer, seguimientos, ventas contra el mes pasado y vidrio estrella |
| Vidrín (IA) | Personaje en burbuja flotante con ventana de chat; lee la hoja de medidas con una foto, asistente por chat con tus precios, mejorar mensajes y analizar reportes (Gemini, plan gratuito) |
| Reportes y CSV | Cotizado contra aprobado por mes, vidrios más vendidos, exportar a Excel |

## Requisitos
**Para usar la app**
- Teléfono Android 7.0 (API 24) o superior. Funciona en Huawei con o sin servicios de Google.
- Internet para crear la cuenta; después funciona también sin conexión.

**Para desarrollar**
| Herramienta | Versión |
|---|---|
| Flutter | 3.47 o superior (Dart 3.13) |
| Android Studio | Con Android SDK 36 y `keytool` |
| Java | 17 (incluido en Android Studio) |
| Firebase CLI | Para reglas, índices y páginas legales (`npm install -g firebase-tools`) |
| Git | Para clonar y contribuir |

## Instalación para usuarios (AppGallery)
1. Abre **AppGallery** en tu teléfono.
2. Busca **Vidrio Presupuestos** e instálala.
3. Ábrela y elige:
   - **Crear cuenta** para registrar tu vidriería (quedas como administrador), o
   - **Probar sin cuenta (modo demostración)** para conocerla sin guardar nada.

> Mientras la app está en revisión en AppGallery, el equipo puede compartir el
> APK firmado para pruebas.

## Uso
**Primera vez (administrador)**
1. Registra tu cuenta y el nombre de tu vidriería.
2. En **Ajustes › Reglas de cobro** revisa IVA, redondeo de medidas y descuento máximo.
3. En **Catálogo** ajusta los precios por m² de tus vidrios.

**Hacer un presupuesto**
1. En **Inicio** toca **Nueva cotización**.
2. Elige el cliente y el vidrio.
3. Escribe las medidas (puedes agregar varias filas) y, si el cliente trajo su hoja, tómale foto.
4. Revisa el **resumen** y toca **Enviar**: se genera el PDF para WhatsApp o correo.
5. En el detalle del presupuesto, el botón de tijeras abre la **lista de cortes** para mandarla al taller.

**Herramientas** (Inicio › Herramientas o Ajustes › Herramientas): agenda de
visitas, trabajos en proceso, programa de puntos, simulador visual, medir con
foto, asistente de vidrio, guía de cuidados y mensajes rápidos. Detalle en [docs/HERRAMIENTAS.md](docs/HERRAMIENTAS.md).

**Invitar a un cliente a la app:** Cotizaciones › Clientes › el cliente › Invitar a la app; el cliente instala la app, elige "Tengo un código de invitación" y solo ve lo suyo. Otro administrador se invita en Ajustes › Usuarios › Invitar socio.

## Instalación para desarrollo
```bash
git clone https://github.com/1225100315hdgs-dev/Vidrios.git
cd Vidrios
flutter pub get
flutter test
flutter run
```
La configuración de Firebase del proyecto `vidrio-presupuestos-hdgs` ya está incluida
(`lib/firebase_options.dart` y `android/app/google-services.json`).
Para publicar reglas, índices y las páginas legales:
```bash
firebase login
firebase deploy --only firestore
firebase deploy --only hosting
```

**APK firmado para AppGallery (Windows):**
```powershell
powershell -ExecutionPolicy Bypass -File tool\compilar_appgallery.ps1
```
La primera vez crea la llave de firma; deja el APK en el Escritorio.

## Estructura del repositorio
```
vidrio-presupuestos/
├── lib/
│   ├── main.dart                 Punto de entrada
│   ├── firebase_options.dart     Configuración de Firebase
│   ├── core/                     Código compartido
│   │   ├── calculos/             Cálculo de áreas e importes (en centavos)
│   │   ├── config/               Datos legales y constantes
│   │   ├── demo/                 Modo demostración (Firestore en memoria)
│   │   ├── firebase/             Inicialización, sin conexión y sincronización
│   │   ├── notificaciones/       Recordatorios locales y push
│   │   ├── router/               Rutas (go_router) y permisos por rol
│   │   ├── sesion/               Usuario y negocio actuales
│   │   ├── theme/ · widgets/     Diseño "Cristal" y componentes
│   │   └── utilidades/           Formatos, medidas y validaciones
│   └── features/                 Una carpeta por pantalla o módulo
│       ├── auth/ · cuenta/ · usuarios/          Acceso, cuenta, socios y clientes
│       ├── presupuestos/ · plantillas/          Cotización, detalle, lista de cortes
│       ├── catalogo/ · clientes/ · galeria/     Datos del negocio
│       ├── documentos/                          PDF
│       ├── herramientas/                        Simulador, medir con foto, asistente, cuidados, mensajes
│       ├── agenda/ · trabajo/ · puntos/         Visitas técnicas, seguimiento del trabajo, puntos
│       ├── portal/ · cobros/ · firma/           Enlace web del cliente, anticipos, firma
│       ├── taller/ · inventario/ · reportes/    Optimizador de cortes, existencias, reportes
│       ├── ia/                                  Gemini: leer hoja, asistente, mensajes, análisis
│       ├── inicio/ · mas/ · configuracion/      Navegación y ajustes
│       └── legal/ · splash/                     Aviso de privacidad y arranque
├── test/                         Pruebas unitarias y de widgets
├── android/                      Proyecto Android (firma en app/build.gradle.kts)
├── assets/                       Ícono, fuentes
├── public/                       Aviso de privacidad, términos, eliminar cuenta y portal del cliente c.html (Firebase Hosting)
├── docs/                         Guías: AppGallery, ficha, pruebas, evidencias
├── tool/                         Scripts de compilación y subida
├── firestore.rules               Reglas de seguridad de la base de datos
├── CHANGELOG.md                  Notas de versión
└── CONTRIBUTING.md               Cómo trabajar en equipo y escribir commits
```
Cada módulo de `features/` sigue la misma organización: `data/`
(repositorios de Firebase), `domain/` (modelos y reglas) y `presentation/`
(pantallas).

## Pruebas
```bash
flutter test
```
Cubren el cálculo de importes, la conversión de medidas, los recordatorios, la
lista de cortes, la navegación por rol y las pantallas principales. Las pruebas
con usuarios están en [docs/PRUEBAS_USUARIOS.md](docs/PRUEBAS_USUARIOS.md).

## Publicación en AppGallery
| Paso | Estado |
|---|---|
| Cuenta de desarrollador y verificación de identidad | En revisión |
| Aviso de privacidad publicado (`vidrio-presupuestos-hdgs.web.app/privacidad.html`) | Listo para `firebase deploy --only hosting` |
| APK firmado | Con `tool\compilar_appgallery.ps1` |
| Ficha (descripciones, capturas, privacidad) | [docs/FICHA_DISTRIBUCION.md](docs/FICHA_DISTRIBUCION.md) |
| Envío a revisión | Pendiente |

Guía completa: [docs/APPGALLERY.md](docs/APPGALLERY.md).

## Seguridad y privacidad
- La llave de firma (`*.jks`) y `android/key.properties` **no están en el
  repositorio** (ver `.gitignore`); `android/key.properties.example` muestra el formato.
- La clave de API de Firebase no es un secreto; los datos se protegen con
  `firestore.rules` (cada negocio solo ve lo suyo).
- La app no usa ubicación, no lee los contactos del teléfono y no tiene
  anuncios. El usuario puede eliminar su cuenta desde la app.
- Aviso de privacidad: https://vidrio-presupuestos-hdgs.web.app/privacidad.html

## Equipo y contribuciones
Proyecto individual.

| Autor | GitHub | Aportación |
|---|---|---|
| Hugo Daniel Godoy Solano (GTID243) | [@1225100315hdgs-dev](https://github.com/1225100315hdgs-dev) | Análisis, diseño, desarrollo, pruebas y publicación |

Todos los commits son del autor. Convenciones de ramas y mensajes:
[CONTRIBUTING.md](CONTRIBUTING.md).

## Documentación
- [Publicar en AppGallery](docs/APPGALLERY.md)
- [Ficha de distribución](docs/FICHA_DISTRIBUCION.md)
- [Distribución y actualizaciones](docs/DISTRIBUCION.md)
- [Pruebas con usuarios](docs/PRUEBAS_USUARIOS.md)
- [Evidencias Unidad IV](docs/EVIDENCIAS_U4.md)
- [Herramientas](docs/HERRAMIENTAS.md)
- [Inteligencia artificial](docs/IA.md)
- [Mejoras hechas y pendientes](docs/MEJORAS_FUTURAS.md)
- [Notificaciones](docs/NOTIFICACIONES.md) · [Versión completa](docs/VERSION_COMPLETA.md) · [Notas de versión](CHANGELOG.md)

**Contacto:** 1225100315.hdgs@gmail.com
