import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/espacios.dart';
import '../../../core/config/datos_legales.dart';
import '../../auth/data/auth_repositorio.dart';
import '../../../core/widgets/moderno.dart';

enum DocumentoLegal { privacidad, terminos }

/// Aviso de privacidad y Términos. Los datos del responsable viven en
/// DatosLegales; la versión web está en public/ (Firebase Hosting).
/// Conviene que un abogado revise los textos.
class LegalPantalla extends StatelessWidget {
  const LegalPantalla({super.key, required this.documento});

  final DocumentoLegal documento;

  static const _privacidad = [
    ('Responsable',
        '${DatosLegales.responsable}, con domicilio en ${DatosLegales.domicilio}, '
            'es responsable del tratamiento de los datos personales que se '
            'recaban en la aplicación Vidrio Presupuestos.'),
    ('Datos que se recaban',
        'De los usuarios de la app: nombre, correo electrónico y la vidriería '
            'a la que pertenecen. De los clientes de cada vidriería: nombre, '
            'teléfono y, si el negocio lo captura, correo, dirección, RFC y '
            'notas. También los presupuestos y ventas que el negocio registra y, '
            'si usa la galería o las fotos de medidas, las fotos que sube.'),
    ('Finalidades',
        'Permitir el acceso a la cuenta, elaborar y enviar presupuestos, dar '
            'seguimiento a las ventas y dar soporte. No se usan con fines '
            'publicitarios ni se venden a terceros.'),
    ('Dónde se guardan',
        'En servicios de Google Firebase (Google Cloud): Firebase '
            'Authentication y Cloud Firestore. Los datos viajan cifrados. Las '
            'contraseñas las administra Firebase; la app nunca las almacena.'),
    ('Derechos ARCO',
        'Puedes solicitar el Acceso, Rectificación, Cancelación u Oposición al '
            'tratamiento de tus datos escribiendo a ${DatosLegales.correoContacto}. '
            'Responderemos en un plazo máximo de 20 días hábiles.'),
    ('Eliminación de la cuenta',
        'Desde la app: Más > Mi cuenta > Eliminar mi cuenta. Si eres el '
            'administrador, se borran todos los datos de tu negocio.'),
    ('Cambios a este aviso',
        'Cualquier cambio se publicará en la app y se pedirá aceptarlo de '
            'nuevo. Versión: $versionDocumentosLegales.'),
  ];

  static const _terminos = [
    ('Objeto',
        'Vidrio Presupuestos es una herramienta para que vidrierías elaboren '
            'presupuestos, administren clientes y den seguimiento a sus ventas.'),
    ('Cuentas',
        'Quien registra una vidriería es su administrador y responde por las '
            'cuentas de socios y clientes que invita. Un cliente solo ve sus propias '
            'cotizaciones. Cada usuario cuida su contraseña.'),
    ('Responsabilidad sobre los cálculos',
        'La app calcula con los precios, medidas y reglas que captura el '
            'negocio. El negocio debe revisar cada presupuesto antes de '
            'enviarlo. Las advertencias de seguridad del vidrio son las que '
            'defina el negocio y no certifican el cumplimiento de normas.'),
    ('Datos de terceros',
        'El negocio declara que tiene autorización de sus clientes para '
            'registrar sus datos y usarlos para cotizar.'),
    ('Disponibilidad',
        'El servicio puede interrumpirse por mantenimiento o fallas de '
            'terceros. La app guarda una copia local para trabajar sin conexión.'),
    ('Contacto',
        '${DatosLegales.correoContacto}. Ley aplicable: leyes de los Estados '
            'Unidos Mexicanos. Versión: $versionDocumentosLegales.'),
  ];

  @override
  Widget build(BuildContext context) {
    final esPrivacidad = documento == DocumentoLegal.privacidad;
    final secciones = esPrivacidad ? _privacidad : _terminos;
    return Scaffold(
      appBar: AppBar(
        title: Text(esPrivacidad ? 'Aviso de privacidad' : 'Términos y condiciones'),
      ),
      body: ListView(
        padding: Espacios.lista(context, const EdgeInsets.all(20)),
        children: [
          EncabezadoHero(
            icono: Icons.gavel_rounded,
            titulo: esPrivacidad ? 'Aviso de privacidad' : 'Términos y condiciones',
            subtitulo: 'Versión $versionDocumentosLegales · léelo con calma',
          ),
          const SizedBox(height: 16),
          if (!DatosLegales.completos) ...[
            Card(
              color: Theme.of(context).colorScheme.tertiaryContainer,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text('Plantilla: llena los datos marcados con [COMPLETAR] '
                    'en lib/core/config/datos_legales.dart.'),
              ),
            ),
            const SizedBox(height: 16),
          ],
          for (final (titulo, texto) in secciones) ...[
            Text(titulo, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(texto),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }
}
