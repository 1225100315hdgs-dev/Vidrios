# Evidencias del reto de publicación — Unidad IV

Llena lo que falta y entrégalo como PDF en Google Classroom con el nombre
`GodoySolanoHugoDaniel-EvidenciasPublicacion-U4.pdf`.

## Datos generales
- Nombre completo: Hugo Daniel Godoy Solano
- Matrícula:
- Grupo: GTID243
- Compañero o compañera: no aplica (individual)
- Nombre de la aplicación: Vidrio Presupuestos
- URL del repositorio de GitHub:
- Ruta de distribución elegida: **Huawei AppGallery**
- Enlace de la app en AppGallery:
- Fecha:
- Versión distribuida: 1.0.0 (1.0.0+1)

## Registro de evidencias
| N.º | Evidencia | Qué debe mostrar | Dónde está | Listo |
|---|---|---|---|---|
| 1 | Compilación exitosa | Captura de PowerShell con `flutter build apk --release` (o el script) terminado | | ☐ |
| 2 | Paquete generado | `VidrioPresupuestos-1.0.0+1.apk` en el Escritorio | | ☐ |
| 3 | Prueba de instalación | La app abierta en el teléfono | | ☐ |
| 4 | Publicación en AppGallery | Ficha en AppGallery Connect (en revisión o aprobada) y la app instalada desde la tienda | | ☐ |
| 5 | Repositorio y README | Repositorio con README (propósito, funciones, requisitos, instalación y uso), CONTRIBUTING.md y commits descriptivos (proyecto individual) | README.md, CONTRIBUTING.md | ☐ |
| 6 | .gitignore y seguridad | `.gitignore` con `key.properties` y `*.jks`; salida vacía de `git ls-files \| findstr /i "key.properties .jks"` | .gitignore | ☐ |
| 7 | Ficha de distribución | Título, descripciones, categoría, capturas y privacidad | docs/FICHA_DISTRIBUCION.md | ☐ |
| 8 | Capturas de la app | 3 a 5 pantallas actuales | | ☐ |
| 9 | Pruebas con usuarios | Al menos 3 usuarios (A, B, C) | docs/PRUEBAS_USUARIOS.md | ☐ |

## Bitácora de problemas y soluciones
| Problema | Cómo lo detecté | Solución aplicada | Resultado |
|---|---|---|---|
| Al registrarse salía "No se pudo completar la operación (unknown)" | Prueba en el teléfono | Se activó Correo/contraseña en Firebase Authentication y se publicaron las reglas e índices de Firestore | |
| El script proponía un `applicationId` distinto al registrado en Firebase | Revisión antes de compilar | Se fijó `com.tunegocio.vidrio_presupuestos`, el mismo de `google-services.json` | |
| El APK de publicación se firmaba con la llave de depuración | Revisión con el manual (sección 3) | Firma de publicación en `build.gradle.kts` leyendo `key.properties` | |
| `.gitignore` no excluía llaves ni secretos | Lista de verificación del manual | Se agregaron `key.properties`, `*.jks`, `*.keystore`, `.env`, `*.apk`, `*.aab` | |
| | | | |

## Reflexión final
1. ¿Qué falló durante el proceso?
2. ¿Qué corregiste?
3. ¿Qué harías antes de una publicación comercial?

## Declaración de seguridad
☐ No hay credenciales, keystore ni datos personales en el repositorio ni en las capturas.
☐ Las capturas no contienen información sensible.
☐ El trabajo es propio y puedo explicarlo.

> Nota: `google-services.json` y `lib/firebase_options.dart` tienen la clave
> de API de Firebase. No es un secreto (Firebase la manda a cada teléfono);
> los datos están protegidos por las reglas de Firestore (`firestore.rules`).
