# SPEC-017 — Catálogos del administrador

Estado: **borrador**. Responsable: por asignar. Fecha: 2026-12-01. Módulo M8 de `plans/2026-12-01-post-entrega-plan.md`; nada de esto está implementado, probado ni confirmado por el equipo, y cada elemento marcado como "condicionado" espera la respuesta del dueño sobre P-02 antes de construirse.

## Necesidad y alcance

El administrador mantiene los catálogos que leen el agendamiento y las ventas: las especialidades y su precio de consulta, el catálogo de servicios con el servicio personalizado, la farmacia (medicamentos, entradas y ajustes de existencias), la ocupación de solo lectura de los consultorios, y la revisión de bloques de horario. Los resultados observables son catálogos que cambian solo mediante procedimientos del servidor, cada cambio aceptado o rechazado con un motivo claro y registrado, y citas y ventas que conservan el precio con el que se hicieron.

Dentro del alcance: especialidades (D-62), servicios y el `Servicio personalizado` (D-39; RN-37/RN-38), medicamentos y sus movimientos de existencias (RN-60/RN-61), consultorios (ocupación de solo lectura) y revisión de horarios (UI-A03), y una bitácora de cambios de catálogo (ADM-28, propuesta). Fuera del alcance: las ausencias de doctores (ADM-10) son de SPEC-011, la cola de revisión y las anulaciones de venta (SPEC-016), la lectura de bitácoras y expedientes (SPEC-018), las cuentas de recepción (SPEC-004), la creación y el cambio de bloques de horario por recepción (SPEC-011), la compra de servicios en el hospital (fase 9; SPEC-007) y el indicador "Requiere fecha y hora" (condicionado, véase Preguntas abiertas) y cualquier diagrama o maqueta renderizados.

## Referencias

- Requerimientos: RF-04, RF-13, RF-14, RF-23; RNF-03, RNF-04, RNF-08.
- Reglas: RN-13, RN-17, RN-18, RN-19, RN-21, RN-37, RN-38, RN-60, RN-61. 
- Decisiones: D-32, D-35, D-39, D-41, D-51, D-62, D-73, D-83, D-85, D-86. Preguntas abiertas: P-02, P-03, P-07, P-08, P-12.
- Pantallas: UI-A03, UI-A04, UI-A05, UI-A07 (lienzo Administración, tableros A03 a A07, D-86).
- Elementos de alineación de `plans/2026-11-30-artifact-alignment.md`: ADM-05, ADM-09, ADM-11, ADM-13, ADM-28, C-29. Son lecturas del lienzo, no decisiones.
- Objetos existentes: `espanol/DB/001_tablas.sql` (`especialidad`, `consultorio`, `servicio`, `especialidad_servicio`, `medicamento`, `movimiento_inventario`, `bloque_horario`, `indisponibilidad_doctor`), `006_permisos.sql`, `app/server/routes/staff.ts` y `network.ts`.

## Actores, permisos y datos

- **Administrador (red del hospital, en sitio; RN-21, D-41):** único actor de las operaciones siguientes. Lee todos los datos del hospital y solo cambia los catálogos aquí nombrados; no tiene escritura clínica y nunca actúa sobre una consulta en curso (D-35; RN-58).
- **Recepción:** crea y cambia bloques de horario (SPEC-011); el mantenimiento de consultorios no tiene responsable: abierto en P-02 (ADM-09 los muestra de solo lectura); nunca edita estos catálogos. **Caja y doctor:** solo leen catálogos. **Paciente:** lee los catálogos activos mediante el agendamiento.
- **Entradas:** nombre de la especialidad, código institucional de tres letras (solo al crear), precio de consulta; nombre, descripción, precio, ámbito (`general` o `specialty`), vínculos con especialidades, activación y disponibilidad en línea del servicio; nombre y concentración del medicamento, unidad de venta, precio, fracción del art. 226 de la LGS y marca de antibiótico; cantidad de la entrada; sentido, cantidad y motivo obligatorio del ajuste.
- **Salidas:** la fila actualizada del catálogo, el movimiento de existencias y la entrada de la bitácora de cambios; los rechazos nombran la regla incumplida con un mensaje genérico y no técnico (RNF-11).
- **No se exponen:** contenido clínico, credenciales de otro personal ni detalle de red. Los precios y las unidades se muestran tal como están almacenados.

## Comportamiento

**Especialidades (D-62; RN-18; RN-19).** El administrador crea una especialidad (nombre, código, precio), edita su nombre y precio, y la desactiva y reactiva; nunca se elimina y su código no cambia después de crearla. Un cambio de precio aplica solo a nuevos agendamientos, porque cada cita conserva su precio congelado. La desactivación se rechaza mientras la especialidad tenga doctores activos, citas futuras en estado agendada o pagada, o si dejaría menos de diez especialidades activas. El lienzo solo muestra "Cambiar costo" (ADM-09); la creación, el cambio de nombre y la (des)activación los decide D-62; el lienzo solo muestra "Cambiar costo" (ADM-09), así que construirlos para la entrega final es decisión del propietario sobre la diferencia entre ADM-09 y D-62 (D-86).

**Servicios y servicio personalizado (RF-23; RN-38; D-39; RN-37).** El administrador crea y edita servicios: nombre, descripción, precio, ámbito, vínculos con especialidades, activación y disponibilidad en línea. Un servicio de especialidad se vincula a las especialidades de la lectura del lienzo ADM-05, que son varias, frente a RN-38 y D-83 que dan una (el dueño debe confirmar); un servicio general no tiene vínculos (C-29). El `Servicio personalizado` existe una sola vez, conserva el precio fijo de MXN 100.00, nunca se agenda en línea y su control de precio sigue en "por definir (P-02)". Un cambio de precio o de indicador aplica solo a nuevos agendamientos y ventas. **Actualizado por D-94 y D-111 (2026-12-04):** la bandera "Se paga antes de realizarse" es un atributo del servicio ya decidido (D-94 punto 2): las reservas en línea siempre se pagan antes, y con la bandera apagada un servicio que registra recepción puede realizarse antes de pagarse, con la incidencia de D-105–D-107 si sigue sin pagar. `Servicio personalizado` la tiene fija en encendida (D-108). El catálogo de prueba la apaga solo para `Vacunación infantil`, `Examen de agudeza visual` y `Antropometría completa` y la enciende para todos los demás servicios (D-111). La regla nocturna misma la resuelve D-94 punto 1 (la caja vende solo medicamentos de noche y los servicios nocturnos son solo en línea); solo si se mantiene como bits editables del turno nocturno en el catálogo de turnos, y la bandera "Requiere fecha y hora", siguen condicionados (Preguntas abiertas).

**Farmacia (RN-60; RN-61; ADM-13).** El administrador agrega un medicamento con su fracción; la marca de receta requerida se deduce de la fracción (I a IV la requieren, V y VI no) y la marca de antibiótico solo se acepta en la fracción IV. El registro de existencias iniciales está abierto (P-08); hasta entonces las existencias son cero hasta registrar una entrada. Las entradas y los ajustes están condicionados (P-02): quién gestiona el inventario está abierto. Una entrada suma una cantidad positiva; un ajuste sube o baja las existencias, exige un motivo y se rechaza si dejaría existencias negativas. Los cambios de existencias existen solo como movimientos y cada uno actualiza las existencias en caché en la misma transacción; el historial de movimientos es de solo lectura. El lienzo no muestra acción de editar precio ni de desactivar.

**Consultorios y revisión de horarios (UI-A03; D-73; RN-13).** Los consultorios y su ocupación por turno se muestran en solo lectura. Al leer el horario de un doctor se ve cada bloque con su consultorio y su vigencia. "Quitar bloque" (ADM-11, propuesta, condicionado) termina un bloque fijando su fecha de fin y conserva su historial; se rechaza mientras una cita agendada o pagada, con inicio futuro, caiga dentro de él. Un bloque nunca se elimina. Los turnos son una referencia fija (D-32).

**Bitácora de cambios de catálogo (ADM-28, propuesta).** Cada cambio aceptado en especialidades, servicios o cierres de bloque escribe una entrada de solo inserción con la entidad, el campo, el valor anterior y el nuevo, el actor y la hora, en la misma transacción; nadie actualiza ni elimina entradas (RN-17; RNF-08).

## Criterios de aceptación

- CA-01: Dado un administrador en la red del hospital, cuando crea una especialidad con un nombre nuevo y un código de tres letras sin uso, entonces la fila queda activa, el cambio se registra (si se acepta ADM-28) y el agendamiento la lista.
- CA-02: Dado un código existente, cuando el administrador crea otra especialidad con él o intenta cambiar el código, entonces se rechaza y no se escribe nada.
- CA-03: Dada una especialidad con un doctor activo, cuando el administrador la desactiva, entonces se rechaza; lo mismo si tiene una cita futura agendada o pagada.
- CA-04: Dadas diez especialidades activas, cuando el administrador desactiva una, entonces se rechaza (RN-18); con once se acepta.
- CA-05: Dada una cita agendada al precio anterior, cuando el administrador cambia el precio, entonces la cita conserva el precio anterior y un nuevo agendamiento usa el nuevo.
- CA-06: Dada una solicitud que no es de una cuenta de administrador, o que llega desde fuera de la red del hospital, cuando se invoca cualquier operación de esta especificación, entonces se rechaza antes de leer o cambiar datos (RN-21; RNF-03/RNF-04) y ninguna fila cambia, incluso al invocar el procedimiento directamente con la identidad de la aplicación.
- CA-07: Dado el `Servicio personalizado`, cuando el administrador intenta cambiar su precio, hacerlo agendable en línea o crear un segundo, entonces se rechaza.
- CA-08: Dado un servicio con nombre duplicado, ámbito desconocido, precio no positivo o ámbito general con vínculos a especialidades, cuando se guarda, entonces se rechaza sin escribir vínculos parciales.
- CA-09: Dado un medicamento de fracción V, cuando se crea con la marca de antibiótico, entonces se rechaza; con la fracción IV se acepta y requiere receta.
- CA-10: Dadas existencias de 5, cuando se envía un ajuste a la baja de 6, o un ajuste sin motivo, entonces se rechaza y las existencias y los movimientos no cambian.
- CA-11: Dados dos ajustes simultáneos a la baja de 3 sobre existencias de 5, cuando ambos se ejecutan, entonces exactamente uno tiene éxito y las existencias nunca bajan de cero.
- CA-12: Dado ADM-28 aceptada y un cambio aceptado, cuando se lee la bitácora, entonces una entrada contiene el valor anterior y el nuevo, el actor y la hora, y cualquier actualización o eliminación de esa entrada falla.
- CA-13: Dado un bloque con una cita futura agendada dentro de él, cuando el administrador lo termina (condicionado), entonces se rechaza y el bloque sigue abierto; sin citas, se fija la fecha de fin y la fila permanece.
- CA-14: Dado un consultorio ya usado por otro doctor en el mismo turno, cuando se lee la ocupación del consultorio, entonces muestra a ese doctor y ninguna segunda asignación; esta especificación nunca crea un traslape de consultorio (D-73).

## Plan técnico y tareas

Pila de la versión académica (D-85): Node.js, TypeScript, Express y `mssql`; la identidad de la aplicación solo tiene `EXECUTE` y `SELECT` (D-51). Planeado, no construido:

- **Procedimientos (nombres en español, `espanol/DB/`, nueva migración posterior a `007`):** `usp_crear_especialidad`, `usp_editar_especialidad`, `usp_cambiar_estado_especialidad`, `usp_crear_servicio`, `usp_editar_servicio`, `usp_crear_medicamento`, `usp_registrar_entrada_inventario`, `usp_registrar_ajuste_inventario` y, condicionado, `usp_quitar_bloque_horario`. Cada uno recibe la cuenta actora, vuelve a comprobar que su rol es administrador, usa `SET XACT_ABORT ON`, bloquea la fila del medicamento en los cambios de existencias, escribe la bitácora de cambios en la misma transacción y usa números del registro de errores compartido de M0.
- **Vistas:** `vw_admin_especialidades`, `vw_admin_servicios`, `vw_admin_medicamentos`, `vw_admin_movimientos_inventario`, `vw_admin_consultorios_ocupacion`, `vw_admin_horarios_doctor`.
- **Cambios de esquema (propuestos):** `bitacora_cambio_catalogo` (solo inserción, `DENY UPDATE, DELETE`); columnas de `bloque_horario` para quién y cuándo se terminó un bloque; `medicamento` conciliado con los campos del lienzo (el diccionario tiene una presentación separada y el lienzo no: ADM-13); el vínculo servicio-especialidad se relaja solo si se confirma la lectura de varias especialidades. Los cambios al diccionario siguen `sql-conventions` y regeneran las exportaciones.
- **Rutas:** un nuevo `adminRouter` bajo el prefijo de rutas de personal que elija M0 (planeadas `/api/admin/catalogs/*`, `/api/admin/pharmacy/*`, `/api/admin/services/*`), detrás de `requireHospitalNetwork` y luego la verificación del rol de administrador, como `routes/staff.ts`.
- **Permisos (`006_permisos.sql`):** `EXECUTE` sobre los nuevos procedimientos y `SELECT` sobre las vistas; ningún permiso sobre tablas; un rol de base de datos separado es decisión del dueño (plan Q-6).
- **Tareas:** (1) especialidades y bitácora; (2) servicios y bloqueo del servicio personalizado; (3) farmacia (entradas y ajustes condicionados, P-02); (4) vistas de lectura de consultorios y horarios; (5) cierre de bloques condicionado, cuando se responda P-02; (6) pruebas por regla en `espanol/DB/pruebas/`, una prueba de concurrencia de existencias y una ejecución con la identidad de la aplicación. Los responsables de archivos siguen la sección 4 del plan; los archivos compartidos tienen un solo responsable.

## Verificación y resultado

No ejecutada. Pendiente: los casos anteriores contra SQL Server con la identidad de la aplicación, incluidos los casos de rechazo, de rol y red, y de concurrencia. Los datos de prueba de `007` difieren del lienzo (consultorios, servicios, medicamentos) y se realinean en una tarea aparte; no se marca ningún criterio como verificado hasta que corra contra una implementación real.

### Preguntas abiertas (propietario)

- P-02 (abierta en parte): qué acciones de catálogo tiene el administrador más allá de D-62 y RN-38, a saber, el precio del servicio personalizado, consultorios, bloques y toda la farmacia; el lienzo marca varias como propuestas.
- P-03: cómo se representan los descansos y cómo se alinean los turnos con los horarios; si "Quitar bloque" corresponde al administrador o solo a recepción.
- P-08: registro de existencias iniciales y si se venden las fracciones I a III; el catálogo del lienzo solo tiene las fracciones IV a VI.
- Los vínculos con varias especialidades de ADM-05 frente a RN-38/D-83 (una especialidad); y la bandera del lienzo "Requiere fecha y hora" y la representación de la regla nocturna como bits editables del turno nocturno (la regla misma la resuelve D-94 punto 1), que siguen condicionados (la bandera "Se paga antes de realizarse", C-01, C-02 y la pregunta Q-9 del plan los responden D-94 y D-111).
- ADM-28 (bitácora de cambios) es una lectura del lienzo que necesita la aceptación del dueño.
- P-12: si se registran las lecturas de catálogo del administrador. Si una descripción repetida del servicio personalizado abre una revisión corresponde a SPEC-016.
