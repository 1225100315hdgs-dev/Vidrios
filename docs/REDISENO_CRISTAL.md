# Rediseño "Cristal" (Vidrio Presupuestos 2.1)

> **Ya no se usa.** Se guarda como historia del proyecto. El diseño vigente es
> [«Fachadas»](PROMPT_REDISENO_FACHADAS.md).

Concepto: tarjetas de vidrio translúcido (glassmorphism) sobre un fondo con
degradado y manchas de color difuminadas. Material 3, azul cristal `#0EA5E9`
como semilla y turquesa `#14B8A6` como acento, tipografía Poppins, esquinas de
16 a 24 px e íconos redondeados. **No se tocó la lógica**: cálculo, reglas de
negocio, folios, PDF, permisos y modo sin conexión siguen igual.

## Tema (lib/core/theme/)
| Archivo | Qué hace |
|---|---|
| `app_palette.dart` | Único lugar con colores fijos: semillas de marca, tonos de las muestras de vidrio y colores semánticos. |
| `app_theme.dart` | `AppTheme.lightTheme` y `darkTheme`: `ColorScheme.fromSeed` (azul) con el turquesa como `tertiary` tomado de su propio esquema accesible; textos, botones (≥ 52 dp), campos, AppBar transparente, NavigationBar de vidrio, chips, pestañas, diálogos y transiciones. |
| `cristal_theme.dart` | `ThemeExtension` con degradados, relleno y borde del vidrio, reflejo, desenfoque, sombras y tonos de estado (éxito, advertencia, peligro, información). Tiene `lerp`, así el cambio claro↔oscuro también es suave en el vidrio. |
| `theme_mode_provider.dart` | `themeModeProvider` (Riverpod): Sistema, Claro u Oscuro, guardado en SharedPreferences con la misma clave de antes (`modo_tema`), así la elección anterior se respeta. |

La transición entre temas es la de `MaterialApp` (que internamente es un
`AnimatedTheme`) con 450 ms y curva suave (`app.dart`).

## Componentes (lib/core/widgets/)
`GlassCard` (vidrio con desenfoque opcional, reflejo y escala al tocar) ·
`PrimaryButton` (degradado de marca, carga y escala) · `StatCard` ·
`FondoCristal` · `Shimmer`, `SkeletonBox`, `GridEsqueleto` ·
`PressableScale`, `EntradaEscalonada` (listas que aparecen escalonadas, sin
timers) · `ThemeToggleButton` (sol/luna con `AnimatedSwitcher`) ·
`EstadoVacio` ahora con ilustración de paneles de vidrio · `Seccion` de vidrio.

Todas las animaciones se apagan si el teléfono tiene "Quitar animaciones".

## Botones
| Botón | Dónde | Cómo se ve |
|---|---|---|
| `PrimaryButton` | Iniciar sesión, Siguiente / Vista previa de la cotización, Usar plantilla, Agregar pieza(s), Guardar cliente, Guardar configuración, Agregar a cotización, Guardar en la galería | Degradado azul→turquesa, sombra de color, se encoge al presionar y muestra un círculo de carga mientras guarda. |
| `SecondaryButton` | Pieza a mano | Vidrio translúcido con desenfoque y borde azul fino. |
| `GlassIconButton` | Paso anterior de la cotización | Círculo de vidrio de 48 dp; versión destacada en azul. |
| `BotonFlotante` | Nueva cotización, Nuevo cliente, Producto/Accesorio, Nuevo trabajo, Invitar | Píldora con degradado, sombra de color y escala al presionar. |

Los demás botones de Material se actualizaron desde el tema: `FilledButton`
con sombra que aparece al pasar o enfocar, `OutlinedButton` con fondo de
vidrio y borde azul, `TextButton` en seminegrita, `IconButton` de 48 dp y FAB
en forma de píldora. Todos miden al menos 48 dp de alto.

## Navegación
Barra inferior de vidrio con **Inicio · Catálogo · Cotizaciones · Ajustes**.
En tableta (≥ 840 px) se usa `NavigationRail`. Clientes quedó dentro de
Cotizaciones como pestaña superior (`/presupuestos?vista=clientes`). Galería,
clientes y formularios se abren a pantalla completa.

## Pantallas
| Pantalla | Cambios |
|---|---|
| Splash | Degradado de marca, fundido de entrada y reflejo de luz que cruza el logotipo; si falla Firebase, el reflejo se detiene y aparece Reintentar. |
| Inicio | Encabezado con degradado, saludo según la hora y botón de tema; 4 tarjetas (cotizaciones del mes, pendientes, aprobadas, vendido); **gráfica de ventas de 6 meses** (fl_chart); accesos rápidos; por vencer y recientes. |
| Catálogo | Cuadrícula responsiva con "foto" dibujada de cada vidrio según su tipo (claro, templado, laminado, espejo, esmerilado, tintado, reflectivo), tipo, grosor y precio por m²; buscador; chips de filtro por tipo y **favoritos**; accesorios en lista. |
| Detalle de producto (nueva) | Muestra grande con animación **Hero** desde la cuadrícula, características, precio, favorito y **Agregar a cotización** (abre la cotización con el producto listo para agregar). |
| Nueva cotización | Cabecera tipo **Stepper** (Cliente · Medidas · Extras · Revisión; se puede volver tocando un paso), transición entre pasos y total que cuenta hasta el nuevo valor. |
| Pieza a mano | **Calculadora visual de medidas**: dibuja la pieza a escala según ancho y alto, muestra los m² (y m² × piezas) y se pone en rojo si excede la medida máxima. |
| Cotizaciones | Pestañas Cotizaciones/Clientes; historial con búsqueda y filtros por **fecha, estado y cliente**; tarjetas de vidrio con chips de estado de color. |
| Ajustes | Perfil; tema (Sistema/Claro/Oscuro); datos del negocio y logotipo; **moneda (MXN/USD)**; IVA; galería; usuarios; cuenta. |
| Galería de trabajos (nueva) | Fotos de antes/después: cuadrícula, alta con cámara o galería y detalle con comparador deslizable. |
| Login | Fondo de cristal. |

Las demás pantallas (formularios, detalle de cotización y de cliente, vista
previa, usuarios, cuenta) toman el nuevo estilo desde el tema.

## Funciones nuevas
- **Estados con chips de color**: Borrador, Pendiente, Enviada, Aprobada,
  Rechazada, Cancelada y Vencida, con ícono y texto (no solo color).
- **PDF por WhatsApp**: ya existía (pdf + share_plus) y no cambió.
- **Moneda**: `Moneda` en `dinero.dart`; cambia el símbolo y el importe con
  letra ("DÓLARES … USD"). Los importes siguen en centavos.
- **Galería sin plan de pago**: Cloud Storage requiere Blaze, así que las
  fotos se comprimen en el teléfono (paquete `image`, en otro hilo) y se
  guardan en Firestore: miniatura ≤ 40 KB en el documento y foto completa
  ≤ 450 KB en `trabajos/{id}/fotos/{antes|despues}` (el límite de un
  documento es 1 MiB). Cada foto cuesta lecturas y espacio de la cuota
  gratuita; para muchos cientos de fotos conviene pasar a Storage.
- **Fotos de la medida**: en cada pieza (Pieza a mano) hay una sección para
  tomar fotos con la cámara o elegirlas de la galería (hasta 6): el hueco con
  la cinta métrica, el croquis, etc. Se ven en grande con zoom y aparecen en el
  detalle de la cotización. Se comprimen igual que la galería y se guardan en
  `negocios/{n}/fotosMedidas` (sin Storage). Funcionan aunque la cotización no
  esté guardada o no haya internet. Al quitar una foto de la pieza solo se
  desliga (las cotizaciones duplicadas comparten la misma foto); se borran
  todas al eliminar el negocio. No se imprimen en el PDF.
- **Favoritos**: se guardan en el teléfono por usuario y negocio (no gastan
  escrituras de Firestore; no se sincronizan entre teléfonos).

## Reglas e índices
`firestore.rules`: nueva colección `trabajos` (lee cualquier miembro activo;
crea con tamaño limitado; borra el admin o el autor; no se edita) y validación
de `moneda`. La eliminación del negocio también borra la galería.

## Dependencias nuevas (pubspec.yaml)
`google_fonts 8.2.0`, `fl_chart 1.2.0`, `image 4.8.0`.
Poppins: copia los `.ttf` a `assets/google_fonts/` (ver LEEME) para usarla
sin internet; si no, se descarga una vez.
fl_chart dibuja con su propio estilo: todos sus colores se le pasan desde el
tema para que funcione en claro y oscuro.

## Pruebas
`test/core/app_theme_test.dart` (contraste ≥ 4.5:1 en ambos modos, incluido
el texto sobre el degradado y los chips de estado),
`test/core/widgets_cristal_test.dart`, `test/features/rediseno_test.dart`
(tipo de vidrio, filtro del catálogo, ventas por mes, compresión de fotos,
moneda, m²), y `navegacion_test.dart` actualizado (4 secciones, Clientes
dentro de Cotizaciones, tema guardado y botón sol/luna).
