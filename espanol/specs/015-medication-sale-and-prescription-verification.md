# SPEC-015 — Venta de medicamentos y verificación de receta

Estado: **borrador**. Responsable: propietario del proyecto con Claude/Codex. Fecha: 2026-12-01. Cubre el módulo M7 de `plans/2026-12-01-post-entrega-plan.md`: la venta de medicamentos en caja, la verificación de los medicamentos que requieren receta (fracciones I–IV), el folio del recibo, los movimientos de existencias y las pantallas de consulta del cajero. Las solicitudes de anulación y la decisión del administrador son SPEC-016; el cobro de las compras de servicios queda en pausa (fase 9), ya sin esperar al dueño desde D-94 y D-105–D-111 (2026-12-04).

## Necesidad y alcance

El cajero vende medicamentos del catálogo a un paciente registrado, a un registro de cliente sin cuenta o a un comprador identificado solo por nombre, y puede partir del folio de una receta del hospital emitida; después entrega un recibo. Un medicamento que requiere receta nunca se registra como vendido sin que el cajero la verifique antes. Cada venta congela sus precios, asigna un folio de recibo `VTA-AAAA-NNNNNN` y escribe movimientos de existencias que nunca se editan. El resultado se observa en las pantallas del cajero UI-K01, UI-K03, UI-K04 y UI-K06 y en las cifras de existencias.

Dentro del alcance: búsqueda de receta del hospital por folio (solo folio y nombres de medicamentos); la venta y su finalización atómica; el registro de verificación; el recibo; la lista de existencias y los movimientos que escribe una venta; la conciliación de existencias; la búsqueda de pacientes, la lista de recibos y el resumen del día del cajero (propuesto). Las incidencias de venta se cubren solo como objeto de datos (véase "Comportamiento", punto 9).

Fuera del alcance: solicitudes de anulación y decisión del administrador (SPEC-016); entradas y ajustes de existencias y el catálogo de medicamentos (administrador, SPEC-017; quién los registra sigue abierto, P-02); pagos o reembolsos de consultas (D-04); el cobro de las compras de servicios registradas en recepción (RN-65; D-83), que sigue en pausa para la fase 9 (D-94 y D-105–D-111 fijan sus reglas) y se especifica en el flujo de SPEC-007, que se reescribirá para ellas; el cierre de la receta y su PDF (SPEC-002); el inicio de sesión (SPEC-009).

## Referencias

- Requisitos: RF-13, RF-14, RF-32 (la parte del cobro solo como referencia); RNF-03, RNF-07.
- Reglas: RN-16, RN-17, RN-21, RN-22, RN-31, RN-33, RN-34, RN-55, RN-60, RN-61, RN-66. No se adopta ninguna propuesta PRN-*.
- Decisiones: D-04, D-24, D-38, D-39, D-41, D-45, D-49, D-51, D-56, D-70, D-83, D-85, D-86. Preguntas abiertas: P-02, P-07, P-08, P-31.
- Pantallas: UI-K01, UI-K03, UI-K04, UI-K06 (UI-K02 y UI-K05 están retiradas); UI-R07 produce las compras que el cajero cobra. Lienzo "Caja" (D-86).
- Elementos del plan de alineación (`plans/2026-11-30-artifact-alignment.md`): CAJ-06, CAJ-07 (lectura del lienzo sobre la verificación, no una decisión; P-08 sigue abierta), CAJ-08, CAJ-09, CAJ-10, CAJ-11, CAJ-15, CAJ-16, CAJ-17, CAJ-19, CAJ-20, CAJ-21, CAJ-22, CAJ-23; filas C-26 y C-30 del plan.
- Datos: `medicamento`, `venta`, `linea_venta`, `movimiento_inventario`, `incidencia_venta`, `receta`, `partida_receta`, `cliente_sin_cuenta`, `paciente` en `espanol/DB/001`–`007` (diccionario en `docs/07-data-model.md`).

## Actores, permisos y datos

- **Cajero (solo red del hospital, en sitio; D-41; RN-21; RNF-03):** busca el folio de una receta, arma y cobra una venta, consulta existencias, sus propios recibos y la búsqueda de pacientes. Nunca ve diagnóstico, indicaciones, hallazgos, peso, estatura, médico, paciente ni el expediente de una receta (RN-31).
- **Recepción y administrador:** no intervienen en la venta. El administrador lee ventas y existencias con su propio acceso de lectura (RF-30); las entradas y los ajustes de existencias son SPEC-017.
- **Paciente:** ninguno; el paciente es solo el comprador. Para un menor, el medicamento se vende al tutor presente (D-70; RN-55); si el tutor se registra en la venta sigue abierto (P-31).
- **Entradas:** un comprador (paciente registrado, registro sin cuenta o solo un nombre; exactamente una referencia), líneas (medicamento y cantidad entera de unidades de venta, al menos 1), el folio de la receta del hospital si lo hay, el registro de verificación y un token del cliente que vuelve idempotente el cobro.
- **Salidas:** el recibo (folio, fecha local y hora en formato de 12 horas, identificador del cajero, comprador, folio de la receta si lo hay, líneas, total, "Pago registrado en caja"). El dinero se muestra con dos decimales (RNF-07; D-24).
- **No se expone al cajero:** ningún campo clínico; la búsqueda de pacientes devuelve solo identificador, nombre completo y correo de acceso (CAJ-09).

## Comportamiento

1. **Precondiciones:** la sesión del cajero es válida y la solicitud viene de la red del hospital. Si el propietario responde la Q-1 del plan con la opción (b), se usa un actor de demostración configurado y el procedimiento vuelve a verificar el rol; de lo contrario, el actor sale de la sesión de SPEC-009.
2. **Búsqueda de receta:** el cajero captura un folio `RCT-AAAA-NNNNNN`; el sistema devuelve el folio y los nombres de los medicamentos de una receta emitida, y nada más. Un folio inexistente o de una receta no emitida devuelve "receta no encontrada". Las líneas de la receta no se vinculan al catálogo (RN-34; D-56), por lo que la pantalla marca cada nombre como en el catálogo, en la venta o no agregado mediante comparación de nombres en la aplicación (fila C-26 del plan); un medicamento que el hospital no maneja nunca bloquea la búsqueda, y una venta nunca modifica la receta.
3. **Armado de la venta:** el cajero agrega medicamentos del catálogo; la cantidad es un entero desde 1 hasta las existencias actuales, expresada en la unidad de venta del medicamento (D-24; RN-61). Comprar es opcional y puede incluir todos, algunos o ninguno de los nombres recetados (RN-34). Una venta sin líneas o sin comprador no puede cobrarse (CAJ-22).
4. **Verificación (RN-60; D-38; D-49):** cuando alguna línea es un medicamento con `requiere_receta = 1` (fracciones I–IV), debe registrarse una verificación antes de la venta. Lectura del lienzo (CAJ-06, CAJ-07; propuesta, no decisión, P-08 abierta): una verificación por venta con origen (receta del hospital con su folio o receta externa en papel), una confirmación de que nombra los medicamentos vendidos y, para antibióticos (fracción IV), dos revisiones (anotado en el libro de antibióticos; receta vigente con cantidad restante) y un destino del documento (devuelto sellado o retenido). Las fracciones V–VI no requieren verificación. Bajo esta lectura no se captura nombre del prescriptor, cédula ni fecha. La simulación es académica y no afirma cumplimiento legal (D-49).
5. **Finalización atómica:** un solo procedimiento, en una sola transacción, vuelve a leer las existencias bajo un bloqueo por medicamento, rechaza una línea mayor que las existencias, congela `precio_unitario` desde el catálogo (RN-33), asigna el folio VTA, escribe la venta ya finalizada, una `linea_venta` por línea, un `movimiento_inventario` negativo de tipo `sale` por cada línea de medicamento, actualiza la caché `existencia` y fija el total con `fn_total_venta`. Cualquier falla revierte todo.
6. **Cobro idempotente:** una solicitud repetida con el mismo token del cliente devuelve el recibo existente y nunca cobra ni descuenta existencias dos veces ("venta ya cobrada").
7. **Después de la venta:** una venta finalizada, sus líneas y sus movimientos de existencias nunca se editan ni se eliminan (D-38; RN-61). Cualquier error se atiende con una solicitud de anulación (SPEC-016); su efecto en dinero y existencias está abierto (P-07) y esta especificación no implementa ninguno.
8. **Existencias y conciliación:** la lista de existencias muestra medicamento, unidad de venta, fracción, requisito de receta, marca de antibiótico, precio y existencias, solo lectura (UI-K06). `existencia` es igual a la suma de los movimientos del medicamento; una consulta de verificación informa cualquier diferencia. Las existencias nunca bajan de cero; las ventas concurrentes de la última unidad se serializan y exactamente una tiene éxito. No se rastrean caducidades ni lotes (D-38).
9. **Incidencias de venta (D-24):** `incidencia_venta` se conserva solo con datos de prueba y la lee la cola de revisión del administrador; ninguna pantalla del cajero reporta una (CAJ-16). Conservarla o eliminarla es una confirmación del dueño en la fila C-30 del plan; esta especificación no construye un procedimiento de reporte.
10. **Compras de servicios (en pausa, fase 9):** antes de D-94 y D-105–D-111, cobrar las compras de servicios de recepción era una rama del procedimiento de venta bajo D-83. Las lecturas del lienzo CAJ-01, CAJ-02, CAJ-03 y CAJ-05 revierten en parte D-83 y las adoptan D-94 y D-105–D-111 (2026-12-04); se construyen en la fase 9, no aquí. Ese trabajo incluye que el cajero cobre una compra "Pendiente de cobro" (D-94 punto 3; D-109), que cobre un servicio realizado sin pagar como "Pagada después" desde las 07:00 (D-106; D-107) y que agregue un servicio del catálogo o el servicio personalizado directo a una venta (D-94 punto 4; D-108; D-110). Esta especificación no agrega líneas de servicio, y la ruta de medicamentos no debe suponerlas. Pendientes, no son reglas: forzar los servicios sin pagar del comprador como líneas que no se pueden quitar, y el pago después para clientes sin cuenta.
11. **Resumen del día (propuesto, CAJ-17):** conteos por contenido y total bruto por cajero y turno, marcado como propuesta.

## Criterios de aceptación

- CA-01: Dado un cajero en la red del hospital y una receta emitida, cuando busca su folio, entonces solo se devuelven el folio y los nombres de los medicamentos, sin diagnóstico, indicaciones, médico, paciente, peso ni estatura.
- CA-02: Dado un folio que no existe o cuya receta no está emitida, cuando se busca, entonces el resultado es vacío y la pantalla muestra "receta no encontrada".
- CA-03: Dada una venta con un medicamento de fracción I–IV y sin verificación, cuando se cobra, entonces se rechaza, no se crea venta, folio ni movimiento, y las existencias no cambian.
- CA-04: Dada una venta con un antibiótico de fracción IV, cuando a la verificación le falta alguna de las dos revisiones o el destino del documento, entonces se rechaza; con ambas revisiones y un destino se acepta.
- CA-05: Dada una venta solo de medicamentos de fracción V–VI, cuando se cobra, entonces no se exige verificación.
- CA-06: Dada una venta válida de 2 y 1 unidades de dos medicamentos, cuando se cobra, entonces se asigna un folio VTA, el total es la suma de cantidad por precio congelado con dos decimales, las existencias bajan 2 y 1, y existe un movimiento `sale` por línea.
- CA-07: Dada una cantidad mayor que las existencias, cero, negativa o no entera, cuando se cobra la venta, entonces se rechaza con "Existencias insuficientes" o un error de validación y no se escribe nada.
- CA-08: Dados dos cajeros que cobran a la vez la última unidad de un medicamento, cuando ambos envían, entonces exactamente uno tiene éxito, el otro se rechaza y las existencias quedan en 0, nunca negativas.
- CA-09: Dada una solicitud de cobro repetida con el mismo token del cliente, cuando llega, entonces se devuelve el recibo original y no existe una segunda venta ni un segundo descuento de existencias.
- CA-10: Dada una venta sin comprador, con dos referencias de comprador o sin líneas, cuando se cobra, entonces se rechaza.
- CA-11: Dado un precio de medicamento cambiado en el catálogo después de una venta, cuando se muestra el recibo anterior, entonces conserva el precio congelado.
- CA-12: Dada una solicitud desde fuera de la red del hospital, de un rol distinto de cajero o sin sesión válida, cuando se llama a cualquier endpoint del cajero, entonces se rechaza antes de leer o escribir datos.
- CA-13: Dada la identidad de la aplicación, cuando intenta actualizar o eliminar una venta finalizada, una línea o un movimiento de existencias, entonces la base de datos lo rechaza, y la identidad de la aplicación (o el rol del cajero, si la Q-6 del plan divide los roles) tiene solo `EXECUTE` y `SELECT` (D-51).
- CA-14: Dados los datos de prueba y una serie de ventas, cuando se ejecuta la consulta de conciliación, entonces `existencia` es igual a la suma de los movimientos de cada medicamento.
- CA-15: Dada una venta de medicamento para un menor, cuando se cobra, entonces se registra al tutor como comprador (D-70); no se afirma si el tutor se almacena (P-31).
- CA-16: Dada cualquier operación de existencias o venta, cuando se pide para un pago o reembolso de consulta, entonces el sistema no la ofrece (RN-22; D-04). Este criterio trata solo de consultas: una línea de servicio en una venta (D-94 punto 4; D-108) no es un pago de consulta y pertenece a la fase 9, así que esta especificación sigue sin agregar ninguna.

## Plan técnico y tareas

Stack: Node.js, TypeScript, Express y `mssql`; HTML, Tailwind CSS y TypeScript en el navegador (D-85). Existente: `espanol/DB/001`–`007` (tablas `venta`, `linea_venta`, `movimiento_inventario`, `medicamento`, `incidencia_venta`; `fn_total_venta`; secuencia `seq_folio_recibo_venta`; `vw_revision_administrador`) y `app/server` (`requireHospitalNetwork` en `network.ts`, una verificación de rol aún como esqueleto). Todo lo siguiente está planeado, no construido, y va después de la base compartida de la función de folios y el registro de códigos de error.

- Procedimientos (nombres en español): `usp_buscar_receta_caja`, `usp_cobrar_venta` (con el bloque de verificación), `usp_registrar_verificacion_receta` solo si se mantiene separado.
- Vistas y funciones: `vw_existencias_caja`, `vw_busqueda_paciente_caja`, `vw_recibos_caja` (el estado derivado usa las solicitudes de SPEC-016), `vw_resumen_turno_caja` (propuesta), `fn_construir_folio` (base compartida; CHECK de VTA por columna) y una vista de conciliación de `existencia` contra movimientos.
- Cambios de esquema (nueva migración, nunca editar las ya aplicadas): CHECK del folio `VTA-AAAA-NNNNNN` (CAJ-11); una tabla de verificación por venta que reemplaza las columnas de prescriptor por línea de `linea_venta` (CAJ-06, CAJ-07; el nombre se asigna en `mapa-nombres.csv`); (el CHECK `linea_venta.cantidad = 1` para líneas de servicio, CAJ-23, pertenece al trabajo en espera de la fase 9, SPEC-007); protección de solo inserción de `movimiento_inventario` y de `venta`/`linea_venta` finalizadas; alineación del catálogo de medicamentos y de los datos de prueba (CAJ-19, CAJ-20).
- Permisos: la identidad de la aplicación (o un rol de base de datos del cajero, si la Q-6 del plan divide los roles) con `EXECUTE` sobre los procedimientos y `SELECT` solo sobre las vistas del cajero (006); dividir los roles de base de datos es decisión del propietario.
- Endpoints (prefijo por unificar con las demás rutas del personal), todos detrás de `requireHospitalNetwork` y del rol de cajero: búsqueda de receta por folio, búsqueda de pacientes, lista de medicamentos, crear venta, lista y detalle de recibos, resumen del día.
- Interfaz: UI-K01, UI-K03, UI-K04 (solo lista y detalle), UI-K06, con los estados "receta no encontrada", "existencias insuficientes", "venta sin artículos", "venta ya cobrada" y "fuera de la red del hospital".
- Tareas: (1) migración y función de folios; (2) búsqueda y vistas; (3) `usp_cobrar_venta` con bloqueos e idempotencia; (4) rol del cajero y permisos; (5) endpoints y tipos del contrato; (6) pantallas; (7) pruebas de CA-01 a CA-16, incluido un script de concurrencia como `espanol/DB/pruebas/prueba_concurrencia.sh`.

## Verificación y resultado

No ejecutada. Esta especificación es un borrador; nada de lo descrito está construido ni probado. Al construirse, se registrarán los casos ejecutados contra la base de datos real, la evidencia de concurrencia de CA-08 y el resultado de la conciliación de CA-14.

Preguntas abiertas para el dueño:

- P-08: la evidencia que registra el cajero, si el documento se devuelve, se sella o se retiene para medicamentos que no son antibióticos, qué puede ver el cajero para verificar, si se venden fracciones I–III y la retención de los registros de verificación; CAJ-06/CAJ-07 son solo una lectura del lienzo.
- P-02: quién registra entradas, ajustes y existencias iniciales.
- P-07: el efecto en dinero y existencias de una anulación aprobada (SPEC-016).
- P-31: si se registra al tutor en la venta de medicamento de un menor.
- Fila C-30 del plan: conservar `incidencia_venta` solo con datos de prueba o eliminarla.
- CAJ-01, CAJ-02, CAJ-03, CAJ-05 y C-27: las lecturas del cobro de servicios que revierten en parte D-83, adoptadas por D-94 y D-105–D-111 (en pausa, fase 9).
- División de roles de base de datos, prefijo de rutas y registro de folios y códigos de error, compartidos con los demás módulos.
