# Diagramas de contexto y de flujo de datos (niveles 0, 1 y 2)

Estado: borrador v0.2, 2026-10-17 (flujos de orden de servicios y orden de pago pendiente agregados según D-25). Fuentes de los diagramas de contexto de la primera evaluación (S2). Los diagramas usan la notación Yourdon-DeMarco: los procesos son círculos, las entidades externas son rectángulos, los almacenes de datos son dos líneas paralelas y todo flujo es una flecha etiquetada. Las fuentes son bloques Graphviz DOT; `../../scripts/export_diagrams.py` los renderiza en `exports/<lang>/diagrams/`. El sistema descrito es el caso ficticio de `../01-problem-statement.md`; los flujos marcados (D-24) siguen las correcciones de revisión adoptadas, los flujos marcados (propuesto) dependen de pendientes abiertos y nada de esto está implementado.

## Convenciones

| Símbolo | Significado | Numeración |
| --- | --- | --- |
| Círculo | Proceso que transforma datos | `0` para todo el sistema, `1.0`–`7.0` en el nivel 1, `3.1`–`3.6` en el nivel 2 |
| Rectángulo | Entidad externa (persona o sistema fuera del límite) | Solo nombre |
| Dos líneas paralelas | Almacén de datos | `D1`–`D11`, relacionados con tablas más abajo |
| Flecha etiquetada | Flujo de datos; la etiqueta nombra los datos, no la acción | — |

El servicio de pago en línea es una entidad externa según D-04; si la demostración académica usa un proveedor real o un simulador explícitamente etiquetado está abierto en P-01 (IQ-03). El cliente ocasional compra a través del cajero y aparece como entidad externa porque la fuente permite ventas a personas sin registro de paciente (RN-16). Si el diagrama de contexto cuenta como nivel 0 se confirma con la profesora (IQ-01).

## Nivel 0: diagrama de contexto

```dot
// export: dfd-level-0 xd
digraph dfd_level_0 {
  graph [rankdir=LR, fontname="Helvetica", nodesep=0.7, ranksep=1.6, pad=0.4, splines=true];
  node  [fontname="Helvetica", fontsize=11];
  edge  [fontname="Helvetica", fontsize=9, arrowsize=0.7];

  patient  [shape=box, label="Paciente"];
  doctor   [shape=box, label="Doctor"];
  customer [shape=box, label="Cliente ocasional"];
  reception [shape=box, label="Recepcionista"];
  cashier  [shape=box, label="Cajero"];
  admin    [shape=box, label="Administrador"];
  provider [shape=box, label="Servicio de pago en línea\n(proveedor o simulador etiquetado, P-01)"];

  sys [shape=circle, fixedsize=true, width=2.6, label="0\nSistema de gestión\nhospitalaria"];

  patient -> sys [label="datos de registro, solicitud de cita,\ncancelación, consulta de estado de pago"];
  sys -> patient [label="comprobante y línea de captura,\nestado de cita, pago y reembolso,\norden de pago pendiente (D-25)"];
  doctor -> sys [label="registro de consulta, receta,\ncorrección clínica, solicitud de cancelación"];
  sys -> doctor [label="agenda propia, datos clínicos del paciente\ndentro de la ventana de acceso"];
  customer -> sys [label="artículos solicitados y pago\n(a través del cajero)"];
  sys -> customer [label="ticket de venta"];

  reception -> sys [label="altas de pacientes, doctores y recepcionistas,\ncitas y cancelaciones en nombre de, aprobaciones,\nresolución de resultados, cambios de jornada"];
  sys -> reception [label="agenda general, lista de seguimiento,\nentradas de bitácora"];
  cashier -> sys [label="líneas de venta y pago cobrado,\nincidencia de venta"];
  sys -> cashier [label="órdenes de pago pendientes (solo datos de venta),\nprecios, existencias, ticket de venta"];
  admin -> sys [label="catálogos, cuentas y roles,\nentradas de existencias, revisión de incidencias"];
  sys -> admin [label="entradas de bitácora,\nincidencias de venta"];
  provider -> sys [label="notificación de pago (referencia, monto,\nhora de pago del proveedor, id de transacción),\nresultado del reembolso"];
  sys -> provider [label="línea de captura emitida,\nsolicitud de reembolso"];
}
```

## Nivel 1: procesos principales y almacenes de datos

```dot
// export: dfd-level-1 xd
digraph dfd_level_1 {
  graph [rankdir=LR, fontname="Helvetica", nodesep=0.5, ranksep=2.6, pad=0.4, splines=true];
  node  [fontname="Helvetica", fontsize=10];
  edge  [fontname="Helvetica", fontsize=8, arrowsize=0.6];

  // Entidades externas xd
  node [shape=box];
  patient [label="Paciente"]; doctor [label="Doctor"]; reception [label="Recepcionista"];
  cashier [label="Cajero"]; customer [label="Cliente ocasional"]; admin [label="Administrador"];
  provider [label="Servicio de pago en línea"];
  { rank=min; patient; doctor; reception; cashier; customer; admin; provider; }

  // Procesos xd
  node [shape=circle, fixedsize=true, width=1.45];
  p1 [label="1.0\nGestionar acceso\ny cuentas"];
  p2 [label="2.0\nMantener catálogos\ny jornadas"];
  p3 [label="3.0\nAgendar citas y\nverificar prepago\nen línea"];
  p4 [label="4.0\nGestionar cancelaciones,\nresultados y\nreembolsos en línea"];
  p5 [label="5.0\nAtender consultas\ny emitir\nrecetas"];
  p6 [label="6.0\nVender medicamentos\ny servicios\n(caja)"];
  p7 [label="7.0\nRegistrar y consultar\nbitácoras"];

  // Almacenes de datos xd
  node [shape=plaintext, fixedsize=false];
  d1  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D1</B> cuentas y empleados</TD></TR></TABLE>>];
  d2  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D2</B> pacientes</TD></TR></TABLE>>];
  d3  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D3</B> catálogos</TD></TR></TABLE>>];
  d4  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D4</B> jornadas</TD></TR></TABLE>>];
  d5  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D5</B> citas</TD></TR></TABLE>>];
  d6  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D6</B> líneas de captura y eventos del proveedor</TD></TR></TABLE>>];
  d7  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D7</B> solicitudes de reembolso</TD></TR></TABLE>>];
  d8  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D8</B> registros clínicos</TD></TR></TABLE>>];
  d9  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D9</B> medicamentos y movimientos de existencias</TD></TR></TABLE>>];
  d10 [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D10</B> ventas</TD></TR></TABLE>>];
  d11 [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D11</B> bitácoras</TD></TR></TABLE>>];
  { rank=max; d1; d2; d3; d4; d5; d6; d7; d8; d9; d10; d11; }

  // 1.0 acceso y cuentas xd
  patient -> p1 [label="datos de registro, credenciales"];
  reception -> p1 [label="altas de pacientes, doctores\ny recepcionistas"];
  admin -> p1 [label="cuentas, roles,\ndesactivaciones"];
  p1 -> d1 [label="datos de cuenta y empleado"];
  d1 -> p1 [label="credenciales y rol"];
  p1 -> d2 [label="paciente registrado"];
  p1 -> patient [label="acceso por rol"];

  // 2.0 catálogos y jornadas xd
  admin -> p2 [label="actualizaciones de catálogo,\nentradas de existencias"];
  reception -> p2 [label="bloques de jornada,\nindisponibilidad"];
  p2 -> d3 [label="especialidades, consultorios,\nservicios, precios"];
  p2 -> d4 [label="bloques de jornada"];
  d5 -> p2 [label="citas futuras\n(validación de cambios)"];
  p2 -> d9 [label="movimientos de existencias"];

  // 3.0 agendamiento y prepago en línea xd
  patient -> p3 [label="solicitud de cita"];
  reception -> p3 [label="cita en nombre de"];
  d2 -> p3 [label="paciente, citas pendientes"];
  d3 -> p3 [label="especialidades, costos, consultorios"];
  d4 -> p3 [label="jornadas"];
  d5 -> p3 [label="espacios ocupados"];
  p3 -> d5 [label="reserva, plazo de pago,\nestado 1/2/3"];
  p3 -> d6 [label="línea de captura,\neventos del proveedor"];
  d6 -> p3 [label="pago conciliado"];
  p3 -> d7 [label="pago verificado no aplicado\npara reembolso (D-24)"];
  p3 -> provider [label="línea de captura emitida"];
  provider -> p3 [label="notificación de pago"];
  p3 -> patient [label="comprobante,\nlínea de captura, estado de pago"];
  p3 -> d11 [label="eventos de estado de cita"];

  // 4.0 cancelaciones, resultados, reembolsos xd
  patient -> p4 [label="cancelación"];
  doctor -> p4 [label="solicitud de cancelación"];
  reception -> p4 [label="aprobación, cancelación en nombre de,\nresolución de resultado"];
  d5 -> p4 [label="cita, inicio congelado,\npago"];
  p4 -> d5 [label="estado 4/5/7,\ndatos de cancelación"];
  p4 -> d7 [label="derecho a reembolso"];
  d7 -> p4 [label="estado del reembolso"];
  p4 -> provider [label="solicitud de reembolso"];
  provider -> p4 [label="resultado del reembolso"];
  p4 -> patient [label="estado de cancelación\ny reembolso"];
  p4 -> reception [label="lista de seguimiento (D-24)"];
  p4 -> d11 [label="eventos de estado de cita"];

  // 5.0 consultas y recetas xd
  doctor -> p5 [label="registro de consulta, receta,\ncorrección clínica"];
  d5 -> p5 [label="cita pagada,\nventana de acceso"];
  d2 -> p5 [label="datos del paciente"];
  d8 -> p5 [label="historial médico"];
  p5 -> d8 [label="consulta, receta,\norden de servicios, versiones clínicas"];
  p5 -> d5 [label="estado 6 atendida"];
  p5 -> doctor [label="agenda, datos clínicos\ndentro de la ventana"];
  p5 -> d11 [label="eventos de historial de consulta"];
  d3 -> p5 [label="catálogo de servicios\n(general y de especialidad)"];
  p5 -> d10 [label="orden de pago pendiente (D-25)"];
  p5 -> patient [label="orden de pago pendiente\n(folio, artículos, total)"];
  d10 -> p6 [label="orden de pago pendiente\n(solo datos de venta)"];

  // 6.0 ventas xd
  customer -> p6 [label="artículos y pago\n(a través del cajero)"];
  cashier -> p6 [label="líneas de venta, pago cobrado,\nreporte de incidencia"];
  d3 -> p6 [label="servicios y precios"];
  d9 -> p6 [label="precio y existencias\ndel medicamento"];
  p6 -> d9 [label="descuento de existencias"];
  d2 -> p6 [label="nombre del paciente registrado"];
  p6 -> d10 [label="venta, ticket, incidencia"];
  p6 -> cashier [label="ticket, precios, existencias"];
  p6 -> customer [label="ticket de venta"];
  p6 -> admin [label="incidencias de venta\npara revisión (D-24)"];

  // 7.0 bitácoras xd
  reception -> p7 [label="consulta de bitácora"];
  admin -> p7 [label="consulta de bitácora"];
  d11 -> p7 [label="entradas de bitácora"];
  p7 -> reception [label="entradas de bitácora\n(solo metadatos)"];
  p7 -> admin [label="entradas de bitácora"];
}
```

## Nivel 2: descomposición de 3.0 (agendamiento y prepago en línea)

```dot
// export: dfd-level-2-scheduling xd
digraph dfd_level_2_scheduling {
  graph [rankdir=LR, fontname="Helvetica", nodesep=0.55, ranksep=2.2, pad=0.4, splines=true];
  node  [fontname="Helvetica", fontsize=10];
  edge  [fontname="Helvetica", fontsize=8, arrowsize=0.6];

  node [shape=box];
  patient [label="Paciente"]; reception [label="Recepcionista"]; provider [label="Servicio de pago en línea"];
  { rank=min; patient; reception; provider; }

  node [shape=circle, fixedsize=true, width=1.45];
  p31 [label="3.1\nElegir especialidad,\ndoctor, fecha\ny horario"];
  p32 [label="3.2\nValidar reglas\ny reservar espacio"];
  p33 [label="3.3\nEmitir comprobante\ny línea de\ncaptura"];
  p34 [label="3.4\nRecibir y verificar\nnotificación del\nproveedor"];
  p35 [label="3.5\nVencer citas\nno pagadas\n(por tiempo)"];
  p36 [label="3.6\nApartar eventos\ntardíos o sin\ncorrespondencia"];

  node [shape=plaintext, fixedsize=false];
  d2  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D2</B> pacientes</TD></TR></TABLE>>];
  d3  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D3</B> catálogos</TD></TR></TABLE>>];
  d4  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D4</B> jornadas</TD></TR></TABLE>>];
  d5  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D5</B> citas</TD></TR></TABLE>>];
  d6  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D6</B> líneas de captura y eventos del proveedor</TD></TR></TABLE>>];
  d7  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D7</B> solicitudes de reembolso</TD></TR></TABLE>>];
  d11 [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D11</B> bitácoras</TD></TR></TABLE>>];
  { rank=max; d2; d3; d4; d5; d6; d7; d11; }

  // 3.1 selección xd
  patient -> p31 [label="solicitud de cita\n(especialidad, doctor, fecha, horario)"];
  reception -> p31 [label="cita en nombre de"];
  d3 -> p31 [label="especialidades, costos, consultorios"];
  d4 -> p31 [label="jornadas,\nindisponibilidad"];
  d5 -> p31 [label="espacios ocupados"];
  p31 -> patient [label="fechas y horarios disponibles"];
  p31 -> p32 [label="horario elegido"];

  // 3.2 validación y reserva xd
  d2 -> p32 [label="paciente, citas pendientes"];
  d5 -> p32 [label="reservas actuales\n(verificación atómica)"];
  p32 -> d5 [label="reserva: estado 1, datos congelados,\nplazo de pago = created_at + 8 h"];
  p32 -> d11 [label="evento de estado: creada"];
  p32 -> patient [label="motivos de rechazo"];
  p32 -> p33 [label="cita reservada"];

  // 3.3 comprobante y línea de captura xd
  p33 -> d6 [label="línea de captura emitida"];
  p33 -> patient [label="comprobante\ny línea de captura"];
  p33 -> provider [label="línea de captura emitida (P-01)"];

  // 3.4 notificación del proveedor xd
  provider -> p34 [label="notificación de pago"];
  p34 -> d6 [label="evento del proveedor: clave de deduplicación,\nhora de pago del proveedor,\nhora de verificación, resultado de conciliación"];
  d6 -> p34 [label="línea de captura, eventos previos"];
  d5 -> p34 [label="reserva y plazo"];
  p34 -> d5 [label="estado 2 al verificar\nen el plazo o antes (D-24)"];
  p34 -> d11 [label="evento de estado: pagada"];
  p34 -> patient [label="estado de pago"];
  p34 -> p36 [label="evento tardío, duplicado\no sin correspondencia"];

  // 3.5 vencimiento xd
  d5 -> p35 [label="estado 1 con plazo vencido"];
  p35 -> d5 [label="estado 3, espacio liberado\n(now > deadline, D-24)"];
  p35 -> d11 [label="evento de estado: vencida"];

  // 3.6 seguimiento xd
  p36 -> d6 [label="resultado de conciliación, quién resolvió,\nhora de resolución, resultado (D-24)"];
  p36 -> d7 [label="pago verificado no aplicado\npara reembolso en línea"];
}
```

## Balanceo entre niveles

Todo flujo que toca el proceso 3.0 en el nivel 1 aparece en el nivel 2 con la misma etiqueta o dividido en partes con nombre; el nivel 2 no introduce ninguna entidad externa nueva. Los flujos internos entre procesos 3.x no aparecen en el nivel 1.

| Flujo del nivel 1 en 3.0 | Flujos del nivel 2 |
| --- | --- |
| Paciente → solicitud de cita | Paciente → 3.1 solicitud de cita; 3.1 → 3.2 horario elegido |
| Recepcionista → cita en nombre de | Recepcionista → 3.1 cita en nombre de |
| D2 → paciente, citas pendientes | D2 → 3.2 |
| D3 → especialidades, costos, consultorios | D3 → 3.1 |
| D4 → jornadas | D4 → 3.1 |
| D5 → espacios ocupados | D5 → 3.1 espacios ocupados; D5 → 3.2 reservas actuales; D5 → 3.4 reserva y plazo; D5 → 3.5 estado 1 con plazo vencido |
| 3.0 → D5 reserva, plazo de pago, estado 1/2/3 | 3.2 → D5 estado 1; 3.4 → D5 estado 2; 3.5 → D5 estado 3 |
| 3.0 → D6 línea de captura, eventos del proveedor | 3.3 → D6 línea de captura; 3.4 → D6 evento del proveedor; 3.6 → D6 resultado de conciliación y resolución |
| D6 → pago conciliado | D6 → 3.4 línea de captura, eventos previos |
| 3.0 → D7 pago verificado no aplicado para reembolso | 3.6 → D7 |
| 3.0 → Servicio de pago en línea: línea de captura emitida | 3.3 → proveedor |
| Servicio de pago en línea → notificación de pago | proveedor → 3.4 |
| 3.0 → Paciente: comprobante, línea de captura, estado de pago | 3.1 → fechas y horarios disponibles; 3.2 → motivos de rechazo; 3.3 → comprobante y línea de captura; 3.4 → estado de pago |
| 3.0 → D11 eventos de estado de cita | 3.2, 3.4, 3.5 → D11 |

El reembolso en sí (solicitud al proveedor, resultado, estado para el paciente) pertenece a 4.0 y no se repite en el nivel 2; 3.6 solo registra el derecho a reembolsar un pago no aplicado.

## Almacenes de datos y tablas del modelo

Los almacenes agrupan las tablas de `../07-data-model.md`. `medication` aparece en D3 por sus datos de catálogo y en D9 por su saldo de existencias.

| Almacén | Tablas |
| --- | --- |
| D1 cuentas y empleados | `role`, `user_account`, `employee`, `doctor` |
| D2 pacientes | `patient` |
| D3 catálogos | `specialty`, `consultation_room`, `service`, `specialty_service`, `medication` (datos de catálogo), `cancellation_policy`, `appointment_status` |
| D4 jornadas | `schedule_block`, `doctor_unavailability` |
| D5 citas | `appointment`, `cancellation_request` |
| D6 líneas de captura y eventos del proveedor | `payment_reference`, `payment_provider_event`, `consultation_payment`, `guardian_access_grant` |
| D7 solicitudes de reembolso | `refund_request` |
| D8 registros clínicos | `medical_record`, `patient_allergy`, `patient_condition`, `consultation`, `consultation_addendum`, `prescription`, `prescription_item`, `service_order`, `service_order_item` |
| D9 medicamentos y movimientos de existencias | `medication` (saldo de existencias), `stock_movement` |
| D10 ventas | `payment_order`, `payment_order_item` (D-25; el cajero lee solo estas de la consulta), `sale`, `sale_line`, `sale_incident` |
| D11 bitácoras | `appointment_status_log`, `consultation_history_log` |
