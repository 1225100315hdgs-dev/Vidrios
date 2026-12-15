# Cómo trabajar en este repositorio

Proyecto individual de Hugo Daniel Godoy Solano (GTID243). Estas reglas
mantienen un historial ordenado y fácil de revisar.

## 1. Configurar Git (una sola vez por computadora)
```bash
git config --global user.name "Hugo Daniel Godoy Solano"
git config --global user.email "el-correo-de-tu-cuenta-de-github"
```
El correo debe ser el de la cuenta de GitHub; si no, los commits no aparecen
a tu nombre en el repositorio.

## 2. Ciclo de trabajo
```bash
git switch main
git pull
git switch -c feat/lista-corte-pdf     # una rama por tarea
# ... cambios ...
flutter test
git add .
git commit -m "feat(presupuestos): exporta la lista de cortes en PDF"
git push -u origin feat/lista-corte-pdf
```
En GitHub abre un **Pull Request** hacia `main`, revisa los cambios y únelo.
Para cambios pequeños también puedes hacer commit directo en `main`.

## 3. Mensajes de commit
Formato: `tipo(módulo): qué cambia`, en presente y en español.

| Tipo | Cuándo | Ejemplo |
|---|---|---|
| `feat` | Función nueva | `feat(catalogo): agrega favoritos` |
| `fix` | Corrección | `fix(medidas): acepta fracciones como 47 1/2"` |
| `test` | Pruebas | `test(recordatorios): cubre presupuestos vencidos` |
| `docs` | Documentación | `docs(readme): instrucciones de AppGallery` |
| `style` | Diseño sin cambiar lógica | `style(inicio): botón principal más grande` |
| `refactor` | Reorganizar código | `refactor(auth): separa el repositorio de sesión` |
| `chore` | Configuración, dependencias | `chore(android): firma de publicación` |

Evita mensajes como `cambios`, `avance` o `final`: no dicen qué se hizo.
Haz commits pequeños, uno por cambio con sentido.

## 4. Antes de cada commit
- `flutter test` sin errores.
- No subas `android/key.properties`, archivos `.jks`, `.keystore`, `.env` ni APK
  (ya están en `.gitignore`).
- No uses datos de clientes reales en pruebas ni capturas.
- Si cambias la versión, actualiza `pubspec.yaml` y `CHANGELOG.md`.
