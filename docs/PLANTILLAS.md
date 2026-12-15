# Plantillas de trabajos

En el paso 2 del presupuesto, **Usar plantilla** pide las medidas del hueco y
calcula las piezas de corte y los accesorios. Las holguras se pueden cambiar en
cada uso. El cálculo vive en `lib/features/plantillas/domain/plantilla.dart`
(Dart puro) y se prueba en `test/features/plantillas/plantilla_test.dart`.

| Plantilla | Cortes | Accesorios |
|---|---|---|
| Ventana corrediza (2 a 4 hojas) | hoja = (ancho + traslape × (hojas − 1)) / hojas − marco; alto − marco | 2 rodamientos y 1 jaladera por hoja |
| Ventana fija | ancho − marco × alto − marco | — |
| Cancel de baño corredizo | 2 hojas de (ancho + traslape) / 2 − perfiles; pulidas; 2 perforaciones en la corrediza | riel, 2 rodamientos, jaladera |
| Puerta de vidrio abatible | ancho − 2 × holgura lateral; alto − holgura al piso − holgura lateral | 2 bisagras (3 si el claro pasa de 200 cm), jaladera, chapa |
| Espejo con canto pulido | ancho × alto × cantidad | 4 tornillos por espejo |
| División de oficina | (largo − junta × (módulos + 1)) / módulos; alto − 2 × junta | 2 perfiles por módulo |

- Las medidas se redondean a milímetros.
- Los accesorios se sugieren con el primero de su categoría en el catálogo y se
  pueden cambiar o quitar; se guardan en la primera pieza del conjunto.
- Con mano de obra de importe fijo, el importe se cobra una sola vez.
- Cada pieza se valida contra la medida máxima de la configuración.
