# Plan para el resto del sistema después de la segunda evaluación (2026-12-01)

Estado: propuesto, 2026-12-01, para revisión del propietario. Solo documentación: nada de lo aquí descrito está construido y nada es una decisión. Planifica el servidor, los procedimientos almacenados y la API de las partes del sistema que la segunda evaluación dejó fuera, además del trabajo de seguridad que `docs/09-roadmap.md` aplaza a la entrega final ("Deferred to the final submission"). La fuente de lo que hay que construir son los seis lienzos de rol (D-86) y `plans/2026-11-30-artifact-alignment.md`, y después los documentos propietarios. Toda elección que los documentos dejan abierta sigue abierta aquí y se lista en la sección 6; registrar una decisión nueva (D-87 en adelante) requiere la autorización del propietario. Construido hasta ahora (segunda evaluación): el esquema de 49 tablas con los ajustes de los lienzos, los catálogos, los procedimientos y listados de reserva, las cuatro vistas y funciones de la rúbrica, `app_hospital` con solo `EXECUTE`/`SELECT` (D-51), datos de prueba, la comprobación de red hospitalaria en las rutas del personal (D-41) y el flujo de reserva del paciente (`plans/2026-11-30-db-server-plan.md`).

## 1. Alcance

Siete módulos de producto más una base compartida y el endurecimiento de seguridad:

| Módulo | Qué entrega | Pantallas del lienzo |
| --- | --- | --- |
| M0 Base compartida | Una función que construye cada folio (`CIT`, `RCT`, `SRV`, `VTA`, `ANU`, `INC`, `REV`) con su CHECK; un registro único de códigos de error para los números de `THROW` de SQL desde 51011, compartido por `errors.ts`, `contract.ts`, `mocks.ts` y `espanol/DB/glosario.md`; una jerarquía de bloqueos (agenda, luego cita, luego solicitud de servicio, luego medicamento) y una convención de instante de referencia; un planificador que ejecute los barridos periódicos; un esquema de prefijos de ruta para las API del personal; el modelo de roles de base de datos elegido en la Q-6 en `006_permisos.sql`; un responsable por cada archivo compartido (`006`, `007`, `contract.ts`, `mocks.ts`, `mapa-nombres.csv`, `ajustes-lienzo.csv`, `hospital_completo.sql`); los puntos de esquema de la sección 2 del plan de alineación que ningún módulo posee | ninguna |
| M1 Identidad | Inicio de sesión con un solo campo (correo del paciente o identificador del personal, D-27; ACC-10), sesiones guardadas en la base de datos mediante procedimientos (D-51; `user_session`, sección 6 de `docs/07-data-model.md`), autorización por rol después de la comprobación de red (D-03/D-09/D-41), cierre de sesión (D-65), cambio de correo y de contraseña propios (D-64; MED-10), creación, desactivación y reactivación de cuentas del personal con los actores de D-35/D-47/D-71, manejo de inicios de sesión fallidos (RNF-11); reemplaza el selector de pacientes de la demo (`vw_pacientes_demo`) | Acceso C01, C03; encabezados de rol; Paciente P02 (credenciales); Médico D05 (credenciales); Administración A02 |
| M2 Personas, expedientes y horarios | Registro de pacientes con o sin cuenta y correcciones (D-60, D-64; REC-03, REC-20/21, REC-34), "Active su cuenta" para un antiguo menor (D-68; SPEC-008), perfil del paciente y datos de salud autorreportados (D-46, D-61; PAC-19/20), menores y tutores incluidos desvincular y revincular (D-67; PAC-22..25), registros de personal y de técnicos (D-33, D-84), bloqueos de horario por turno completo (PAC-08/REC-02; D-73) y ausencias (ADM-10), clientes de mostrador (D-45, D-58, D-72), reserva en recepción en nombre de un paciente (REC-03, REC-44) | Acceso C02; Paciente P02, P12; Recepción R03, R04, R07 (registros); Médico D05 (horario propio, solo lectura) |
| M3 Pago y ciclo de vida de la cita | Botón de pago simulado y verificación dentro del plazo de 8 horas (D-38, D-50; PAC-14), vencimiento programado (RN-06; `usp_vencer_citas` ya existe), cancelación del paciente con los tramos de la política (RN-07; D-75), solicitud de cancelación del médico decidida por recepción (RN-08; D-36; MED-18/19), solicitudes de reembolso y sus estados de procesamiento (D-79; PAC-15), el PDF del comprobante de la cita (D-52) | Paciente P04, P05, P06, P08; Médico D06; Recepción R05 |
| M4 Registro de llegada y inasistencias | Registro de llegada de consulta y de servicio con verificación de identidad y del tutor de un menor (D-43, D-55, D-70, D-83), asignación de técnico (D-84), inasistencia automática a la consulta (lectura del lienzo PAC-01/MED-01/REC-13, contraria a D-43; por registrar), inasistencia a un servicio (D-83) | Recepción R06, R08; Médico D02 (estado de llegada) |
| M5 Consulta, receta y seguimiento | Inicio tras el registro de llegada, autoguardado en el servidor con control de revisión, cierre atómico explícito, PDF de la receta final, consulta incompleta y el barrido de 24 horas (D-30, D-55, D-57, D-76, D-77, D-81), modalidades de seguimiento y de reposición (D-42, D-43, D-80, D-82), la elección del paciente entre reembolso y seguimiento (D-79) | Médico D01–D04; Paciente P05 (receta), P13, P03 modo seguimiento; Recepción R08 |
| M6 Servicios | Reserva de servicios en línea con pago en el mismo paso (D-26, D-83), estados de realización y resultados simulados (D-48; MED-16), el historial de servicios | Paciente P10, P11; Médico pestaña de resultados |
| M7 Caja | Ventas de medicamentos con verificación de receta (RN-31, RN-60; D-49), recibo, movimientos de inventario, incidencias de venta y solicitudes de anulación (D-38; RN-62), cobro de las compras de servicios que registra recepción, "Pendiente de cobro" hasta que se cobran (D-94; D-109) | Caja K01, K03, K04, K06, K07 |
| M8 Administración | Catálogos: especialidades (D-62), servicios, medicamentos, consultorios, revisión de horarios; la cola de revisión (D-47: anulaciones, incidencias, servicios personalizados repetidos; ADM-18); lectura de bitácoras y de registros (D-35, D-42); decisiones sobre anulaciones | Administración A01–A09 |
| M9 Endurecimiento de seguridad | HTTPS y validación de certificados, encabezados y límites de tamaño, limitación de frecuencia en inicio de sesión y reservas, cifrado en reposo, política de secretos y rotación de `sa` de desarrollo, un escaneo completo con Claude Security y una auditoría de dependencias (`docs/09-roadmap.md`) | ninguna |

Fuera de alcance: un proveedor de pagos real (P-01), correo electrónico de cualquier tipo (D-76), el diseño de la red de producción (D-09) y cualquier punto del lienzo que el plan de alineación marque para la aprobación del propietario hasta que se firme (sección 6).

## 2. Orden y dependencias

| Fase | Módulos | Por qué este orden |
| --- | --- | --- |
| 1 | M0 | Todo módulo posterior reutiliza la función de folios, el registro de errores, el protocolo de bloqueos, el planificador, los roles y la propiedad de archivos. |
| 2 | M1 | Toda escritura necesita un actor de confianza. Sin él, el pago, la cancelación y las pantallas clínicas tomarían un id de paciente o de cuenta enviado por quien llama. Esto adelanta el inicio de sesión desde el pendiente de la entrega final; si el propietario lo mantiene ahí, la alternativa es un actor de demostración configurado, con cada procedimiento revalidando el rol mediante la cuenta del actor (sección 6, Q-1). |
| 3 | M2 | Crea los pacientes, tutores, técnicos, clientes de mostrador y bloqueos de horario que leen los demás módulos. |
| 4 | M3 | Completa el flujo de reserva ya construido; su auxiliar de reembolso lo reutiliza M5. |
| 5 | M4 | "Iniciar consulta" del médico exige una llegada registrada. |
| 6 | M5 | Necesita el registro de llegada y el auxiliar de reembolso. |
| 7 | M6 | Reutiliza el simulador de pago y el registro de llegada; la parte en línea no tiene puerta del propietario. |
| 8 | M7, luego M8 | Administración lee todo y decide las anulaciones. |
| 9 | Compra y cobro de servicios en el hospital (R07, K03 servicios) | Ya no está en pausa desde el 2026-12-04: las puertas (C-01, C-02, C-27; REC-23/CAJ-03, CAJ-05) las responden D-94 y D-105–D-111. Se construye después de M8 y antes de M9 y debe terminar el 2026-12-05 (instrucción del dueño, 2026-12-04), porque la entrega final es el 2026-12-08. Los puntos que las decisiones dejan abiertos, que nunca se escriben como reglas: pago después para clientes sin cuenta, si recepción puede registrar de noche una compra con inicio diurno, si la venta fuerza los servicios sin pagar del comprador como líneas que no se pueden quitar, el estado final de una compra de pago después que termina en No acudió más allá de no deber nada, el estado de realización de una compra registrada antes del cobro (bandera encendida y apagada), si una compra prepagada sin cobrar pasado el inicio + 15 minutos llega a ponerse alguna vez en No acudió, P-24 y P-07. |
| 10 | M9 | El roadmap lo aplaza a la entrega final; endurece lo construido en las fases 1–9. |

## 3. Especificaciones

Especificaciones existentes por revisar (el estado sigue siendo `draft`):

| Spec | Revisión |
| --- | --- |
| SPEC-001 | Folio CIT y línea de captura de 20 dígitos (PAC-03/04), ventana de tres meses por fecha (PAC-41), próxima fecha libre y conteos por día (PAC-09), reserva en recepción y el folio en conflicto (REC-03, REC-44), modalidades de seguimiento y reposición, paciente tomado de la sesión, plan técnico bajo D-85 |
| SPEC-002 | Sin adendas (MED-02, pendiente del registro del propietario), MED-03/04/06, MED-21–23, el barrido de la ventana clínica, el contenido del PDF de la receta (MED-09), plan técnico; su nombre de archivo está desactualizado desde D-77 |
| SPEC-003 | Flujo en línea de tres pasos (PAC-29), un folio SRV por compra (C-32), plan técnico |
| SPEC-004 | Un solo campo de inicio de sesión (ACC-10), motivo obligatorio cuando el administrador crea una cuenta (ADM-14), las credenciales propias del personal pasan a SPEC-009, plan técnico; las sesiones pasan a la nueva especificación de sesiones |
| SPEC-005 | Inasistencia del sistema en consultas (PAC-01/MED-01/REC-13), la ventana de servicio bajo D-83, REC-14/15/16/36/38/41/42 |
| SPEC-006 | Folio INC, estados del caso (REC-29, C-35), PAC-15/16, REC-30 |
| SPEC-007 | Reescribir para D-94 y D-105–D-111 (fase 9); las puertas del propietario ya están respondidas |
| SPEC-008 | Vigente; agregar las lecturas ACC-06/07/08 |

Especificaciones nuevas (creadas con `scripts/new_spec.sh` el 2026-12-01; borradores):

| Spec | Slug | Módulo |
| --- | --- | --- |
| SPEC-009 | sessions-and-login | M1 |
| SPEC-010 | patient-registration-profile-and-minors | M2 |
| SPEC-011 | reception-records-staff-and-schedules | M2 |
| SPEC-012 | online-payment-and-expiration | M3 |
| SPEC-013 | patient-cancellation-and-refund-tracking | M3 |
| SPEC-014 | doctor-cancellation-request | M3 |
| SPEC-015 | medication-sale-and-prescription-verification | M7 |
| SPEC-016 | sale-void-request-and-review-queue | M7, M8 |
| SPEC-017 | administrator-catalogs | M8 |
| SPEC-018 | administrator-audit-logs-and-records | M8 |
| SPEC-019 | transport-and-http-hardening | M9 |
| SPEC-020 | data-protection-and-secrets | M9 |
| SPEC-021 | final-security-verification | M9 |

## 4. Responsables

El propietario del proyecto conserva el núcleo del servidor, los scripts SQL, `contract.ts` y los archivos compartidos de M0 (un responsable por archivo, `AGENTS.md`). Los compañeros son responsables de las pantallas de su lienzo y de los archivos de rutas que ya tienen (`teammates/tasks/README.md`); un archivo de rutas nuevo por módulo corresponde al compañero que construye las pantallas de ese módulo, mediante un pull request revisado. División propuesta, para que el equipo la acuerde: identidad y seguridad (propietario), personas y registros (equipo de front de recepción), ciclo de pago y servicios (equipo de front del paciente), llegada y consulta (equipos de médico y recepción), caja y administración (equipo de la API). Cada módulo se construye a partir de su especificación, se revisa con una revisión profunda (y `codex-gate` donde el colaborador lo use), y se integra solo después de que sus pruebas pasen contra SQL Server.

## 5. Cómo se construye cada módulo

- Primero la especificación (`new-spec`), luego el SQL en `espanol/DB/` como migraciones numeradas nuevas después de `007`, luego las rutas y el contrato, y al final las pantallas.
- Toda operación crítica es un procedimiento almacenado con `SET XACT_ABORT ON`, la jerarquía de bloqueos compartida, la inserción de auditoría en la misma transacción y un número de `THROW` del registro compartido (D-51; `sql-conventions`). La identidad de la aplicación conserva solo `EXECUTE`/`SELECT`.
- Toda ruta del personal queda detrás de la comprobación de red hospitalaria y después de la comprobación de rol; las rutas del paciente, solo detrás de la autenticación (D-41).
- Pruebas por módulo: un caso que pasa y uno que falla por cada regla en `espanol/DB/pruebas/`, un caso de concurrencia donde dos escritores coinciden y una ejecución de extremo a extremo con la identidad de la aplicación.

## 6. Preguntas abiertas para el propietario

Respondidas por el propietario el 2026-12-01 y registradas en `docs/00-context.md`: Q-1 (D-87, actores de demostración hasta el inicio de sesión), Q-3 (D-88, Argon2id), Q-4 (D-90, librería de PDF en el servidor), Q-5 (D-89, temporizador de Node.js más aplicación al leer). Las demás preguntas siguen abiertas.

| ID | Pregunta | Base |
| --- | --- | --- |
| Q-1 | ¿Adelantar la identidad (M1) a la fase 2, o mantenerla en el pendiente de la entrega final y construir los demás módulos detrás de un actor de demostración configurado? | `docs/09-roadmap.md`; crítica del 2026-12-01 |
| Q-2 | Detalles de sesión: expiración por inactividad, configuración de cookies, comportamiento cuando un dispositivo sale de la red hospitalaria, limitación de inicios de sesión fallidos. **La limitación y la duración máxima de la sesión quedan fijadas de forma provisional por D-103 (2026-12-03);** lo demás sigue abierto. **Inactividad D-135; inicio de sesión desde fuera D-134 (2026-12-06).** | P-10; D-65; RNF-11 |
| Q-3 | Algoritmo de hash de contraseñas y dónde se verifica (aplicación o base de datos) | P-10; RNF-06 |
| Q-4 | La biblioteca de PDF para el comprobante, la receta y el resultado de servicio (una sola elección para los tres) | D-52; D-85 no nombra ninguna |
| Q-5 | El planificador de los barridos (vencimiento, inasistencia automática, ventana clínica de 24 horas, realización de servicios): un temporizador de la aplicación, SQL Server Agent (no está en Express) o aplicación perezosa en las lecturas | D-24; D-57; D-83 |
| Q-6 | Dividir `rol_portal_paciente` en un rol de base de datos por perfil | D-51 |
| Q-7 | Registrar D-87 en adelante para las lecturas de lienzo que la construcción ya sigue: la inasistencia automática a la consulta (PAC-01, contraria a D-43) y la ausencia de adendas en la receta (MED-02). **Respondida por D-91 y D-93 (2026-12-02):** se adopta la inasistencia automática; las notas agregadas se quedan | D-86 |
| Q-8 | Una consulta pagada con llegada registrada que el médico nunca inicia: en qué estado termina y quién lo establece | D-43; D-57; REC-30 |
| Q-9 | Las lecturas de compra de servicios en el hospital que revierten D-83 en parte (pago posterior, ventas nocturnas, compras pendientes de cobro): C-01, C-02, C-27, REC-23/CAJ-03, CAJ-05. **Respondida por D-94 (2026-12-02):** se adoptan todas; **precisada por D-105–D-111 (2026-12-04)** | plan de alineación, sección 4 |
| Q-10 | El CHECK de la CURP acepta `[HMX]` en la posición 11 mientras la lectura del lienzo ACC-05 dice `[HM]` | ACC-05 |
| Q-11 | La primera contraseña de una cuenta nueva del personal y cómo llega a la persona, dado que el sistema no envía correo. **Respondida por D-136 (2026-12-06):** el servidor la genera y se muestra una sola vez | D-76; SPEC-004 |
| Q-12 | Siguen abiertas desde los documentos: P-02, P-03, P-05, P-07, P-08, P-12, P-28, P-30, P-31 (resto), P-33, P-35 | `docs/00-context.md` |

## 7. Verificación de este plan

Elaborado a partir de una pasada de investigación del 2026-12-01 sobre los seis lienzos, el plan de alineación, los documentos propietarios, las especificaciones 001–008 y lo que construyó la segunda evaluación, con un lector por módulo, seguida de una crítica de completitud que encontró pantallas sin responsable (ahora en M2 y M5), responsabilidad duplicada entre módulos (ahora un responsable por cada uno, sección 1), citas erróneas y el hueco del ciclo de vida de Q-8. Las especificaciones nuevas son borradores generados a partir de esa investigación y necesitan la revisión del equipo.
