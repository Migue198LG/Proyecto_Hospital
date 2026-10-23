# Plan de ejecución M1 después de la revisión de propuestas

Estado: instrucciones de ejecución revisadas, 2026-10-16; sección de diagramas actualizada el 2026-10-18 por D-28 y D-29. El usuario autorizó las correcciones necesarias de la revisión. Su alcance funcional está registrado como D-24 en el [contexto](../docs/00-context.md); D-10–D-23 no se aprueban en bloque. Este plan versionado sustituye al plan local de Claude `~/.claude/plans/what-s-next-serene-heron.md` donde difieran. El [plan del proyecto](2026-10-16-project-plan.md) sigue siendo la hoja de ruta general.

Nota del 2026-10-21: las decisiones D-32–D-41 registradas en `docs/00-context.md` son posteriores a este plan y a la fecha de M1 del 2026-10-20; los diagramas y el diccionario de M1 reflejan las decisiones hasta D-31, y su actualización se sigue en `docs/09-roadmap.md`.

Nota del 2026-10-22: el propietario del proyecto cambió la fecha de M1 del 2026-10-20 al **2026-10-26**; las fechas de abajo que se refieren al calendario anterior se conservan como historial. La documentación refleja ahora D-32–D-49, los artefactos DFD y ER se actualizan en el mismo lugar a partir de los briefs en español actualizados (su estado se registra en la sección Resultado de los briefs y en `docs/09-roadmap.md`), y por solicitud del propietario se conservan fuentes XML editables de draw.io en `espanol/diagramas/`. Qué versiones de los artefactos entran en el PDF y el paquete finales de entrega se registra solo cuando el paquete se arme realmente.

## Alcance y responsables

Entregar el paquete de primera evaluación para el 2026-10-26 (cambiado el 2026-10-22 desde el 2026-10-20): planteamiento, RF/RNF, reglas de negocio, cuatro diagramas de flujo de datos separados (diagrama de contexto, nivel 0, nivel 1 y nivel 2; D-29), modelo ER y diccionario en Excel. Preparar PDF en español y exportaciones complementarias. No implementar la aplicación ni elegir proveedor de pagos solo para completar estos artefactos.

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
- Agregar preguntas al profesor sobre cancelación excepcional, restricción de menores, simulación permitida, el conjunto de DFD y la numeración de niveles (IQ-01, interpretación del equipo D-29) y tamaños del diccionario. El pago de consultas en línea ya está en D-04; no describir caja como ruta exigida por la fuente para pagar consultas.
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

Usar notación fiel de Gane y Sarson (D-29, que sustituye la cláusula anterior de notación de DFD de D-24): procesos como rectángulos redondeados divididos en un compartimento de número y uno de nombre, entidades externas rectangulares, almacenes como rectángulos abiertos por un extremo con un compartimento de identificador (un almacén repetido lleva la marca de duplicado) y flechas dirigidas con etiqueta. Un cilindro de base de datos no es un sustituto aceptable. Desde el 2026-10-18 el repositorio no renderiza ningún diagrama: el contenido de los DFD y del ER vive como tablas de texto (`docs/diagrams/context-dfd.md`; las tablas de relaciones en `docs/07-data-model.md`), y las imágenes se encargan a Claude Design solo a partir de los briefs en español, creadas directamente en español, sin duplicado en inglés.

Entregar cuatro diagramas separados (D-29), cada uno listado por separado en la cobertura de la rúbrica:

1. **Diagrama de contexto** (`dfd-context`): todo el sistema de gestión hospitalaria como un solo proceso con sus entidades externas y flujos principales; nunca se etiqueta como nivel 0.
2. **Nivel 0** (`dfd-level-0`): todo el sistema descompuesto en los procesos principales 1.0–8.0 y los almacenes D1–D12 (1.0–9.0 y D1–D13 desde D-33, 2026-10-21).
3. **Nivel 1** (`dfd-level-1-p3-scheduling`): descomposición del proceso 3.0 del nivel 0 (agenda, servicios y prepago en línea).
4. **Nivel 2** (`dfd-level-2-p3-2-reservation`): descomposición del proceso 3.2 del nivel 1 (validación de reglas y reserva del horario).

Indicar el proceso padre de cada diagrama inferior, conservar las entradas y salidas externas del padre (tablas de balanceo para contexto→0, 3.0→nivel 1 y 3.2→nivel 2) y etiquetar cada flujo. Incluir los flujos de cuentas de cajero de recepción (D-28) a través del proceso de acceso. Validar con el profesor que este conjunto responde al texto de S2 "tres diagramas de contexto, niveles 0, 1 y 2" (IQ-01). Incluir servicio de pagos en línea como entidad externa; identificar simulador solo si se elige. Separar ventas de caja de pagos/reembolsos de consultas. Relacionar almacenes con tablas.

Encargar el diagrama de contexto, los tres niveles de DFD y los paneles ER mediante la capacidad de artefactos de Claude Design a partir de `espanol/docs/briefs/context-dfd.md` y `espanol/docs/briefs/er-logical-model.md`, con los nombres de artefacto `dfd-context-es`, `dfd-level-0-es`, `dfd-level-1-p3-scheduling-es`, `dfd-level-2-p3-2-reservation-es` y `er-logical-model-es` con sus paneles. Revisar cada artefacto devuelto en cuanto a notación, completitud frente a las tablas de texto, balanceo, recortes, traslapes y legibilidad; registrar enlace, fecha, idioma, estado y revisión pendiente en el Resultado del brief. Un artefacto es candidato a revisión hasta que el equipo lo acepte; una exportación entra al repositorio solo cuando realmente se importa.

## T15–T19: integrar y verificar el paquete obligatorio

- Actualizar README/docs 05/docs 09 con rutas, comandos, estado, evidencia y preguntas sin responder reales. No afirmar que todas las decisiones posteriores a D-09 están sin aprobar: D-24 está registrada, mientras D-10–D-23 siguen propuestas salvo correcciones adoptadas explícitamente.
- Ejecutar `python3 scripts/trace_check.py`; corregir errores, revisar advertencias e informarlas. Buscar manualmente texto obsoleto sobre pagos, ventana clínica y cancelación. Buscar palabras como “confirmado” no es una auditoría de aprobación; las decisiones legítimas deben conservar su estado correcto.
- Reservar tiempo el 25 de octubre (el 19 de octubre en el calendario anterior) para **T19 obligatoria: PDF de entrega en español**. Usar la habilidad PDF para renderizar y revisar visualmente. Incluir todos los elementos S2 y referencias claras al libro adjunto. Asegurar diagramas legibles a tamaño normal.
- Preparar paquete final con PDF, diccionario Excel, diagramas y manifiesto de hashes y revisión/estado del árbol de trabajo. Mantener evidencia de envío pendiente hasta que alguien entregue realmente por el canal autorizado del curso.
- Si revisores no responden, registrar “revisión no recibida”, nunca aprobación. Conservar como pendientes las decisiones de negocio/profesor no resueltas.

## Orden de recortes y evidencia de terminación

Si falta tiempo, recortar primero decoración, diagramas generales redundantes y ampliación arquitectónica opcional. No recortar PDF, campos del diccionario, notación, balance, requisitos existentes de historia clínica ni entidades de disponibilidad mientras las reglas conservadas dependan de ellas. Propagar cualquier recorte consistentemente por RF/RN, modelo, diccionario, diagramas y espejos.

Terminado significa que cada fila S2 tiene artefacto existente y evidencia real: comprobación estructural, diccionario/FK completo, comparación del libro reabierto, diagramas revisados, PDF revisado y cobertura fuente-artefacto. No significa que aplicación, VPN, pagos, esquema SQL o controles clínicos estén implementados.
