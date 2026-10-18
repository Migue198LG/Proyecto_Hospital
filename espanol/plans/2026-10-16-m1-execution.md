# Plan de ejecución M1 después de la revisión de propuestas

Estado: instrucciones de ejecución revisadas, 2026-10-16. El usuario autorizó las correcciones necesarias de la revisión. Su alcance funcional está registrado como D-24 en el [contexto](../docs/00-context.md); D-10–D-23 no se aprueban en bloque. Este plan versionado sustituye al plan local de Claude `~/.claude/plans/what-s-next-serene-heron.md` donde difieran. El [plan del proyecto](2026-10-16-project-plan.md) sigue siendo la hoja de ruta general.

## Alcance y responsables

Entregar el paquete de primera evaluación para el 2026-10-20: planteamiento, RF/RNF, reglas de negocio, DFD 0/1/2, modelo ER y diccionario en Excel. Preparar PDF en español y exportaciones complementarias. No implementar la aplicación ni elegir proveedor de pagos solo para completar estos artefactos.

Inspeccionar el árbol de trabajo antes de editar. Parte de T1–T5 ya existe en docs 01–03, 07 y 09 y sus espejos; conciliarla en lugar de regenerar o revertirla. Un agente es responsable de cada archivo a la vez. Terminar con espejos y comprobaciones estructurales. Un commit inicial no es requisito para avanzar, y este plan no autoriza commit/push ni entrega al curso; `/commit-push` sigue como activador separado.

## Correcciones que rigen los documentos

Usar D-24 como autoridad; conservar identificadores y anotar adopción parcial de PRN-09–PRN-12/PRN-14 sin renumerarlos.

1. **Pagos:** ocho horas desde `created_at`; aceptar verificación hasta el instante exacto del límite y vencer estrictamente después. Separar fecha de pago del proveedor y verificación del sistema. Notificación tardía y pago tardío son distintos, pero ninguno restaura una cita vencida/cancelada; dinero verificado no aplicado pasa a conciliación/reembolso en línea. Evidencia faltante/no confiable no permite verificar pago. Caja maneja solo medicamentos/servicios adicionales. P-01/P-07 siguen rigiendo proveedor y ejecución de excepciones.
2. **Acceso clínico:** terminar acceso amplio y captura clínica ordinaria como máximo 24 horas después del inicio programado, o antes por cierre/cancelación/inasistencia. Leer documentos históricos propios y agregar corrección justificada no reabre todo el expediente. Poner resultados sin resolver en seguimiento de recepción; nunca inferir atención ni inasistencia.
3. **Cancelación del doctor:** recepción puede aplicar estado 5 después del inicio a una cita aún pagada y no atendida cuando no comenzó consulta; exigir motivo/evidencia y reembolso del 100% en línea. Cancelación del paciente sigue antes del inicio. Correcciones de resultados finales y atención interrumpida siguen en P-06. Agregar la interpretación del vacío de la fuente a preguntas al profesor.
4. **Menores:** autorregistro solo para adultos sigue propuesto. Si se conserva, dar al responsable verificado acceso limitado y temporal al pago en línea y estado del reembolso de esa cita, sin datos clínicos ni cuenta compartida del menor. Recepción mantiene reserva/cancelación. No dibujar un recorrido de pago al que nadie pueda acceder.
5. **Permisos/historia:** doctores leen sus campos sensibles sin editarlos. Correcciones clínicas agregan versiones/adendas vinculadas conservando valores originales. Distinguir cláusulas autorizadas por D-24 de supuestos contiguos aún propuestos en tablas y leyendas.
6. **Dinero/ventas:** unidades vendibles explícitas; reembolsos redondeados a dos decimales con empates alejándose de cero. Corregir ventas borrador antes del cobro. Errores de ventas finalizadas se registran como incidencias; no editar dinero/existencias silenciosamente ni afirmar reversión implementada.

## Retomar T1–T5: alinear reglas, requisitos y modelo

- Conciliar docs 00/02/03/04/07/09, SPEC-001 y el plan del proyecto con D-24. Actualizar espejos. Conservar extracción de fuentes de doc 06; modificar solo decisiones posteriores del equipo cuando corresponda.
- La matriz no queda confirmada porque su fundamento omita cierto identificador P. Cada cláusula hereda su estado real de fuente/decisión/propuesta, incluidas referencias P-06/P-09/P-10 y PRN.
- Conservar las 31 entidades propuestas como punto de partida, no cantidad obligatoria. Modelar fechas separadas de pago; conservar evidencia de verificación/correspondencia/resultado, vínculo al reembolso, versiones clínicas y acceso financiero acotado de responsables. La conciliación debe registrar quién/qué la resolvió, cuándo y con qué resultado financiero, aunque no exista una tabla separada.
- Agregar preguntas al profesor sobre cancelación excepcional, restricción de menores, simulación permitida, numeración DFD y tamaños del diccionario. El pago de consultas en línea ya está en D-04; no describir caja como ruta exigida por la fuente para pagar consultas.
- Actualizar solo afirmaciones sustentadas por archivos actuales. Existir no significa completado, renderizado, aprobado ni verificado.

## T6 y T9–T13: diccionario y libro

El diccionario canónico sigue en `docs/07-data-model.md`, con formato de `sql-conventions`. El espejo español es fuente del libro de entrega. Usar la habilidad de hojas de cálculo al crear el exportador/libro real.

- Probar primero analizador/exportador con una muestra completa desechable de `role` y `user_account`, incluido destino FK. No es el diccionario final del hospital. Probar filas malformadas, columnas duplicadas, FK inexistentes, nulabilidad inválida y fallas sin salida parcial.
- No relajar validación FK para aceptar un esqueleto hospitalario incompleto de tres tablas. En cada exportación intermedia, incluir todas las dependencias o esperar al diccionario completo antes de afirmar validación exitosa.
- Conservar clave/campo/tipo/tamaño/nulos exigidos por S2, además de valores predeterminados, restricciones y descripciones. Definir tamaño para longitud, precisión/escala y tipos de tamaño fijo; no dejar silenciosamente vacíos datos requeridos. Documentar interpretación dependiente del profesor.
- Incluir índice enlazado, anchos/ajuste legibles, filtros y encabezados congelados. Reabrir y comparar cada campo con su fuente; inspeccionar apariencia en una aplicación de hojas de cálculo o vista renderizada.
- Garantizar contenido semántico repetible. Fijar solo `wb.properties.created` no demuestra archivos XLSX idénticos byte a byte. Registrar sumas de comprobación de artefactos finales reales; afirmar reproducibilidad binaria solo tras controlar y probar serialización/metadatos ZIP.
- Los paneles ER con pata de cuervo deben cubrir todas las FK y opcionalidad. Asignar a cada relación un panel canónico en una tabla de cobertura; permitir entidades de contexto repetidas. Mostrar atributos compuestos/multivaluados en anotaciones y tabla de correspondencia. Conservar justificación de normalización y datos históricos congelados.

## T7–T8 y T14: diagramas

Usar Yourdon-DeMarco fiel: procesos circulares, entidades externas rectangulares y almacenes como dos líneas paralelas. Un cilindro de base de datos no es el sustituto acordado. Usar Graphviz DOT para DFD si Mermaid no representa fielmente la notación; conservar Mermaid para ER con pata de cuervo. Registrar excepción de formato DFD en docs 05 y sincronizar ambos idiomas.

Nivel 0 contiene un proceso del sistema; nivel 1 lo descompone; nivel 2 descompone reservas/pagos en línea. Etiquetar flujos y comprobar balance padre/hijo. Incluir servicio de pagos en línea como entidad externa; identificar simulador solo si se elige. Separar ventas de caja de pagos/reembolsos de consultas. Relacionar almacenes con tablas.

Exportar entradas Mermaid y DOT mediante el script previsto a PNG/SVG, con herramientas fijadas/probadas y selección explícita de motor. Evitar que rutas de navegador de una plataforma sean la única configuración admitida. Exigir nombres únicos entre todos los archivos de entrada de cada idioma, no solo dentro de cada archivo. Nunca sobrescribir otro diagrama con el mismo nombre. Inspeccionar recortes, traslapes, etiquetas y legibilidad de cada salida; actualizar manifiesto solo al generar con éxito.

## T15–T19: integrar y verificar el paquete obligatorio

- Actualizar README/docs 05/docs 09 con rutas, comandos, estado, evidencia y preguntas sin responder reales. No afirmar que todas las decisiones posteriores a D-09 están sin aprobar: D-24 está registrada, mientras D-10–D-23 siguen propuestas salvo correcciones adoptadas explícitamente.
- Ejecutar `python3 scripts/trace_check.py`; corregir errores, revisar advertencias e informarlas. Buscar manualmente texto obsoleto sobre pagos, ventana clínica y cancelación. Buscar palabras como “confirmado” no es una auditoría de aprobación; las decisiones legítimas deben conservar su estado correcto.
- Reservar tiempo el 19 de octubre para **T19 obligatoria: PDF de entrega en español**. Usar la habilidad PDF para renderizar y revisar visualmente. Incluir todos los elementos S2 y referencias claras al libro adjunto. Asegurar diagramas legibles a tamaño normal.
- Preparar paquete final con PDF, diccionario Excel, diagramas y manifiesto de hashes y revisión/estado del árbol de trabajo. Mantener evidencia de envío pendiente hasta que alguien entregue realmente por el canal autorizado del curso.
- Si revisores no responden, registrar “revisión no recibida”, nunca aprobación. Conservar como pendientes las decisiones de negocio/profesor no resueltas.

## Orden de recortes y evidencia de terminación

Si falta tiempo, recortar primero decoración, diagramas generales redundantes y ampliación arquitectónica opcional. No recortar PDF, campos del diccionario, notación, balance, requisitos existentes de historia clínica ni entidades de disponibilidad mientras las reglas conservadas dependan de ellas. Propagar cualquier recorte consistentemente por RF/RN, modelo, diccionario, diagramas y espejos.

Terminado significa que cada fila S2 tiene artefacto existente y evidencia real: comprobación estructural, diccionario/FK completo, comparación del libro reabierto, diagramas revisados, PDF revisado y cobertura fuente-artefacto. No significa que aplicación, VPN, pagos, esquema SQL o controles clínicos estén implementados.
