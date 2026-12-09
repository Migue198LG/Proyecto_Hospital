// Owner: server/DB team (project owner). Changes through a reviewed PR. xd

// Stored procedures (EXECUTE) xd
export const PROC_LIST_SPECIALTIES = 'usp_listar_especialidades'; // @id_paciente int NULL -> id, code, name, price xd
export const PROC_LIST_DOCTORS = 'usp_listar_doctores'; // @id_especialidad smallint, @id_paciente int NULL -> id, name, shift, days ("Lunes,Martes") xd
export const PROC_DOCTOR_SLOTS = 'usp_horarios_doctor'; // @id_doctor int, @fecha date -> startAt, endAt (datetime2(3), UTC), roomId, room (room code; 041) xd
export const PROC_BOOK_APPOINTMENT = 'usp_agendar_cita'; // @id_cuenta_actor int (session account, mandatory since 015), @id_paciente int, @id_doctor int, @id_especialidad smallint, @fecha_inicio datetimeoffset(3) -> folio, status, paymentReference, paymentDeadline (UTC), price xd

export const PROC_REGISTER_ARRIVAL = 'usp_registrar_llegada'; // @id_cita int, @tipo_documento varchar(10), @documento_otro nvarchar(60) NULL, @id_tutor int NULL, @notas nvarchar(300) NULL, @identificador_recepcion varchar(20) -> folio, patient, doctor, room, arrivedAt (UTC) xd

// Stored procedure parameter names (without the @) xd
export const PARAMS = {
  patientId: 'id_paciente',
  doctorId: 'id_doctor',
  specialtyId: 'id_especialidad',
  date: 'fecha',
  startAt: 'fecha_inicio',
  appointmentId: 'id_cita',
  documentType: 'tipo_documento',
  documentOtherName: 'documento_otro',
  guardianId: 'id_tutor',
  notes: 'notas',
  receptionId: 'identificador_recepcion',
  folio: 'folio',
  refundDelayMinutes: 'retraso_reembolso_minutos',
  refundDelayMinutesList: 'retraso_minutos', // usp_listar_reembolsos_paciente (038): effective state without sweeping or locking xd
  actorAccountId: 'id_cuenta_actor',
  idempotencyKey: 'clave_idempotencia',
} as const;

// Views (SELECT only) xd
export const VIEW_DOCTOR_AGENDA = 'vw_agenda_doctor'; // id_doctor, doctor, especialidad, id_cita, folio, id_paciente, paciente, fecha_local date, hora_inicio_local time, hora_fin_local time, consultorio, id_estado_cita, estado, precio xd
export const VIEW_RECEPTION_FOLLOW_UP = 'vw_seguimiento_recepcion'; // tipo_seguimiento, id_cita, folio, paciente, doctor, consultorio, fecha_local, hora_inicio_local, minutos_transcurridos xd
export const VIEW_DEMO_PATIENTS = 'vw_pacientes_demo'; // not readable by the app since 015 (REVOKE); mock mode only. id, name, birthDate ('YYYY-MM-DD') xd
export const VIEW_PATIENT_APPOINTMENTS = 'vw_citas_paciente'; // not readable by the app since 015 (use usp_listar_citas_paciente). PatientAppointment columns plus id_paciente xd
export const VIEW_PATIENT_APPOINTMENTS_PATIENT_COLUMN = 'id_paciente'; // filter column of the view above xd
export const VIEW_RECEPTION_ARRIVALS = 'vw_llegadas_recepcion'; // appointmentId, folio, patient, isMinor, guardianId, guardianName, doctor, room (code), startAt, endAt (UTC), status, paid, arrivedAt (UTC or NULL), windowOpen xd

// Cancellation and refunds (SPEC-013, D-89) xd
export const PROC_CANCELLATION_PREVIEW = 'usp_vista_previa_cancelacion'; // @id_cuenta_actor int (mandatory since 015), @folio varchar(20), @id_paciente int -> result set 1: folio, status, cancelable, reason, startAt, paidAmount, currentPercent, estimatedRefund; result set 2: percent, fromAt, toAt, isCurrent xd
export const PROC_CANCEL_APPOINTMENT = 'usp_cancelar_cita'; // @id_cuenta_actor int (mandatory since 015), @folio varchar(20), @id_paciente int -> folio, status, refundPercent, refundAmount, refundState xd
export const PROC_CANCEL_APPOINTMENT_RECEPTION = 'usp_cancelar_cita_recepcion'; // @folio varchar(20), @identificador_recepcion varchar(20) -> same row as above xd
export const PROC_RUN_SWEEPS = 'usp_ejecutar_barridos'; // @retraso_reembolso_minutos int (1-1440) -> expiredCount, noShowCount, completedRefunds xd
export const VIEW_PATIENT_REFUNDS = 'vw_reembolsos_paciente'; // not readable by the app since 015 (use usp_listar_reembolsos_paciente). id_paciente, refundId, folio, specialty, doctor, paidAmount, percent, amount, origin, state, requestedAt, executedAt xd
export const VIEW_RECENT_CANCELLATIONS = 'vw_cancelaciones_recientes'; // folio, status, patient, doctor, startAt, canceledAt, canceledBy, refundAmount xd

// Doctor cancellation requests (SPEC-014) xd
export const PROC_REQUEST_DOCTOR_CANCELLATION = 'usp_solicitar_cancelacion_doctor'; // @folio varchar(20), @motivo nvarchar(4000), @identificador_doctor varchar(20) -> requestId, folio, state, requestedAt (UTC) xd
export const PROC_DECIDE_CANCELLATION_REQUEST = 'usp_resolver_solicitud_cancelacion'; // @id_solicitud int, @decision varchar(10), @motivo nvarchar(4000) NULL, @identificador_recepcion varchar(20) -> requestId, state, folio, appointmentStatus, refundAmount, refundState xd
export const VIEW_DOCTOR_CANCELLATION_REQUESTS = 'vw_solicitudes_cancelacion_doctor'; // id_doctor, requestId, folio, patient, startAt, reason, state, requestedAt, decidedAt, decidedBy, decidedByIdentifier, rejectionReason, isOpen, identificador_doctor xd
export const VIEW_DOCTOR_CANCELLATION_REQUESTS_DOCTOR_COLUMN = 'identificador_doctor'; // filter column of the view above xd
export const VIEW_RECEPTION_CANCELLATION_REQUESTS = 'vw_solicitudes_cancelacion_recepcion'; // requestId, folio, patient, doctor, startAt, reason, state, requestedAt, decidedAt, decidedBy, rejectionReason, canDecide xd

// Identity and sessions (SPEC-009, M1; 013_identidad_sesiones.sql). The session token never reaches the database: only its SHA-256 (binary(32)) xd
export const PROC_GET_CREDENTIAL = 'usp_obtener_credencial'; // @acceso nvarchar(254) -> 0 or 1 row: accountId, role, passwordHash, isActive xd
export const PROC_RECORD_FAILED_LOGIN = 'usp_registrar_intento_fallido'; // @id_cuenta int NULL, @acceso nvarchar(254), @ip_cliente varchar(45) NULL xd
export const PROC_ACCESS_LOCK_KEY = 'usp_clave_candado_acceso'; // @acceso -> lockKey int: CHECKSUM of the normalized value under the database collation (D-103) xd
export const PROC_ACCESS_LOCK = 'usp_consultar_bloqueo_acceso'; // @acceso, @max_intentos int, @minutos_bloqueo int -> failedCount, lockRemainingMs (D-103) xd
export const PROC_COUNT_FAILED_LOGINS = 'usp_contar_intentos_fallidos'; // @acceso, @ip_cliente, @ventana_minutos int -> failedCount xd
export const PROC_START_SESSION = 'usp_iniciar_sesion'; // @id_cuenta, @hash_verificado, @hash_token, @ip_cliente, @minutos_vida_maxima, @hash_nuevo -> set 1: sessionId, accountId, role, identifier, displayName, patientId, employeeId, doctorId; set 2: patientId, name, birthDate, isOwn, isMinor xd
export const PROC_VALIDATE_SESSION = 'usp_validar_sesion'; // @hash_token, @minutos_inactividad_personal, @minutos_inactividad_paciente, @en_red_hospital -> the same two sets; 51280 for a staff session from outside (D-134) xd
export const PROC_END_SESSION = 'usp_cerrar_sesion'; // @hash_token -> ended xd
export const PROC_GET_SESSION_CREDENTIAL = 'usp_obtener_credencial_sesion'; // @hash_token -> accountId, passwordHash xd
export const PROC_CHANGE_OWN_PASSWORD = 'usp_cambiar_contrasena_propia'; // @hash_token, @hash_actual_verificado, @hash_nuevo, @revocar_otras -> changedAt xd
export const PROC_CHANGE_OWN_LOGIN_EMAIL = 'usp_cambiar_correo_acceso_propio'; // @hash_token, @hash_actual_verificado, @correo_nuevo -> loginEmail, changedAt xd
export const PROC_UPDATE_OWN_STAFF_CONTACT = 'usp_actualizar_contacto_propio_personal'; // @hash_token, @correo_contacto, @telefono -> contactEmail, phone xd
export const PROC_SET_RECEPTIONIST_ACCOUNT_STATE = 'usp_cambiar_estado_cuenta_recepcionista'; // @hash_token, @id_cuenta_objetivo, @activar, @motivo, @ip_cliente -> accountId, isActive, changedAt, revokedSessions xd
export const PROC_SET_STAFF_ACCOUNT_STATE = 'usp_cambiar_estado_cuenta_personal'; // @hash_token, @id_empleado, @activar, @motivo, @ip_cliente -> accountId, employeeId, isActive, changedAt, revokedSessions xd
export const PROC_LIST_PATIENT_APPOINTMENTS = 'usp_listar_citas_paciente'; // @id_cuenta_actor, @id_paciente -> the columns of vw_citas_paciente without id_paciente xd
export const PROC_LIST_PATIENT_REFUNDS = 'usp_listar_reembolsos_paciente'; // @id_cuenta_actor, @id_paciente -> the columns of vw_reembolsos_paciente without id_paciente xd
export const VIEW_ADMIN_RECEPTIONIST_ACCOUNTS = 'vw_cuentas_recepcion_admin'; // accountId, identifier, name, isActive, createdAt, deactivatedAt, reactivatedAt xd

// Online payment (SPEC-012, M3; 014_pagos_en_linea.sql). The paying account is always the session's: @id_cuenta_actor is mandatory xd
export const PROC_PAY_APPOINTMENT = 'usp_pagar_cita_simulado'; // @folio varchar(20), @id_paciente int, @id_cuenta_actor int, @clave_idempotencia uniqueidentifier -> folio, outcome, appointmentStatus, paymentState, amount, paidAt (UTC or NULL), transactionId, refundAmount, refundState, replayed xd
export const PROC_PAYMENT_DETAIL = 'usp_detalle_pago_cita'; // @id_cuenta_actor int, @id_paciente int, @folio varchar(20) -> folio, appointmentStatus, paymentState, paymentReference, paymentDeadline (UTC or NULL), amount, currency, paidAt (UTC or NULL), receiptAvailable, isFree xd
export const PROC_RECEIPT_DATA = 'usp_datos_comprobante_cita'; // @id_cuenta_actor int, @id_paciente int, @folio varchar(20) -> receipt data without the PDF (the PDF and its route wait for the owner, PD-7); not used by a route yet xd

// Lists of M4-C (017_listas_llegadas.sql): views with the clock; the route filters by localDate (and, for the doctor, by identificador_doctor) xd
export const VIEW_ARRIVAL_REGISTRY = 'vw_registro_llegadas'; // kind, itemId, folio, patient, isMinor, guardianId, guardianName, doctor, service, place, technician, startAt, endAt (UTC), localDate, shift, statusCode, status, paid, isFree, channel, arrivedAt (UTC or NULL), windowState xd
export const VIEW_DOCTOR_CONSULTATIONS = 'vw_consultas_doctor'; // appointmentId, folio, patient, isMinor, startAt, endAt (UTC), localDate, room (code), statusCode, status, isFree, arrivedAt (UTC or NULL), consultationState, identificador_doctor xd
export const VIEW_DOCTOR_CONSULTATIONS_DOCTOR_COLUMN = 'identificador_doctor'; // filter column of the view above xd
// Registration of people (016_registro_personas.sql; D-116). The hash of the initial password is computed by the server (Argon2id, D-88) xd
export const PROC_REGISTER_STAFF = 'usp_registrar_empleado'; // @hash_token, @codigo_rol, @nombre, @apellido_paterno, @apellido_materno, @curp, @numero_empleado, @fecha_contratacion, @correo_contacto, @telefono, @id_especialidad, @cedula_profesional, @atiende_menores, @hash_contrasena, @ip_cliente -> employeeId, accountId, role, identifier, fullName xd
export const VIEW_RECEPTION_STAFF = 'vw_personal_recepcion'; // employeeId, kind, fullName, employeeNumber, identifier, active, specialtyId, specialty, professionalLicense, attendsMinors, laboratory, ... xd
// Consultation, prescription and incomplete care (M5, 018_consultas.sql). The doctor and the receptionist are the identifier of the session (never a number from the request) xd
export const PROC_START_CONSULTATION = 'usp_iniciar_consulta'; // @folio_cita, @identificador_doctor -> set 1: the consultation (folio, patient, ..., revision, alreadyStarted), set 2: medications, set 3: services xd
export const PROC_GET_CONSULTATION = 'usp_obtener_consulta'; // @folio_cita, @identificador_doctor -> the same three sets xd
export const PROC_SAVE_CONSULTATION = 'usp_guardar_consulta'; // @folio_cita, @identificador_doctor, @revision varchar(18), @peso_kg, @estatura_m, @hallazgos, @diagnostico, @tratamiento, @duracion, @observaciones, @desenlace, @medicamentos (JSON), @servicios (JSON) -> revision, savedAt xd
export const PROC_CLOSE_CONSULTATION = 'usp_cerrar_consulta'; // @folio_cita, @identificador_doctor, @revision, @ip_cliente -> prescriptionFolio, issuedAt, appointmentFolio, appointmentStatus xd
export const PROC_DECLARE_INCOMPLETE = 'usp_declarar_consulta_incompleta'; // @folio_cita, @identificador_doctor, @motivo, @atencion, @ip_cliente -> caseId, appointmentFolio, appointmentStatus xd
export const PROC_DECLARE_INCOMPLETE_RECEPTION = 'usp_declarar_consulta_incompleta_recepcion'; // @folio_cita, @identificador_recepcion, @motivo, @atencion, @ip_cliente -> the same row xd
export const PROC_DOCTOR_PRESCRIPTION = 'usp_obtener_receta_doctor'; // @identificador_doctor, @folio (prescription or appointment folio) -> set 1: the prescription, set 2: medications, set 3: services xd
export const VIEW_RECEPTION_CONSULTATIONS_IN_PROGRESS = 'vw_consultas_en_curso_recepcion'; // folio, patient, doctor, room, startAt, startedAt, windowEndsAt, canDeclare (no clinical content) xd
// Cashier (SPEC-015, M7; 012_ventas_caja.sql, 020_administracion_lecturas.sql), lane L6. The actor is @identificador_cajero = the session's identifier (D-87) xd
export const PROC_CASHIER_FIND_PRESCRIPTION = 'usp_buscar_receta_caja'; // @identificador_cajero, @folio varchar(8000) -> folio, lineNumber (NULL when the prescription has no lines), medicationName; no rows when the folio is not an issued prescription xd
export const PROC_CASHIER_COLLECT_SALE = 'usp_cobrar_venta'; // @identificador_cajero, @token_cobro, @id_paciente, @id_cliente_sin_cuenta, @nombre_cliente, @lineas (JSON [{idMedicamento, cantidad}]), @total_esperado, @origen_receta, @folio_receta, @receta_confirmada, @registro_antibiotico_anotado -> the columns of vw_recibos_caja plus alreadyCollected xd
export const VIEW_CASHIER_STOCK = 'vw_existencias_caja'; // medicationId, name, presentation, saleUnit, fraction, prescriptionRequired, antibiotic, unitPrice, stock xd
export const VIEW_CASHIER_PATIENT_SEARCH = 'vw_busqueda_paciente_caja'; // patientId, fullName, email xd
export const FN_CASHIER_CUSTOMER_SEARCH = 'fn_buscar_cliente_caja'; // (@patron, @digitos) -> customerId, fullName; name or telephone, at most 20 (035, D-119 point 1) xd
export const VIEW_CASHIER_RECEIPTS = 'vw_recibos_caja'; // saleId, folio, soldAt, cashierId, buyer, buyerKind, prescriptionSource, prescriptionFolio, lineCount, total, status xd
export const VIEW_CASHIER_RECEIPT_LINES = 'vw_lineas_recibo_caja'; // saleId, folio, lineNumber, itemKind, itemId, itemName, presentation, saleUnit, quantity, unitPrice, lineTotal xd

// Administrator catalogs (SPEC-017, M8; 011_catalogos_admin.sql). Every procedure takes @identificador_administrador (D-87); an omitted optional field is sent as NULL xd
export const PROC_ADMIN_CREATE_SPECIALTY = 'usp_crear_especialidad'; // @nombre, @codigo, @precio xd
export const PROC_ADMIN_EDIT_SPECIALTY = 'usp_editar_especialidad'; // @id_especialidad, @nombre, @precio; @codigo is NEVER sent (the code never changes) xd
export const PROC_ADMIN_SET_SPECIALTY_STATE = 'usp_cambiar_estado_especialidad'; // @id_especialidad, @activo xd
export const PROC_ADMIN_CREATE_SERVICE = 'usp_crear_servicio'; // @nombre, @descripcion, @precio, @ambito, @ids_especialidad (JSON array), @reservable_en_linea xd
export const PROC_ADMIN_EDIT_SERVICE = 'usp_editar_servicio'; // @id_servicio, @nombre, @descripcion, @precio, @ambito, @ids_especialidad, @reservable_en_linea, @activo xd
export const PROC_ADMIN_CREATE_MEDICATION = 'usp_crear_medicamento'; // @nombre, @presentacion, @unidad_venta, @precio_unitario, @clase_dispensacion, @es_antibiotico xd
export const PROC_ADMIN_EDIT_MEDICATION = 'usp_editar_medicamento'; // @id_medicamento, @precio_unitario, @unidad_venta, @clase_dispensacion, @es_antibiotico xd
export const PROC_ADMIN_SET_MEDICATION_STATE = 'usp_cambiar_estado_medicamento'; // @id_medicamento, @activo xd
export const PROC_ADMIN_STOCK_ENTRY = 'usp_registrar_entrada_inventario'; // @id_medicamento, @cantidad, @motivo -> medicationId, stock xd
export const PROC_ADMIN_STOCK_ADJUSTMENT = 'usp_registrar_ajuste_inventario'; // @id_medicamento, @cantidad, @motivo -> medicationId, stock xd
export const PROC_ADMIN_CREATE_ROOM = 'usp_crear_consultorio'; // @codigo, @nombre, @piso xd
export const PROC_ADMIN_EDIT_ROOM = 'usp_editar_consultorio'; // @id_consultorio, @codigo, @nombre, @piso xd
export const PROC_ADMIN_SET_ROOM_STATE = 'usp_cambiar_estado_consultorio'; // @id_consultorio, @activo xd
export const VIEW_ADMIN_SPECIALTIES = 'vw_admin_especialidades'; // specialtyId, name, code, price, active, activeDoctors xd
export const VIEW_ADMIN_SERVICES = 'vw_admin_servicios'; // serviceId, name, description, price, scope, specialtyIds (JSON text), specialties, onlineBookable, prescriptionRequired, active, ... xd
export const VIEW_ADMIN_MEDICATIONS = 'vw_admin_medicamentos'; // medicationId, name, presentation, saleUnit, unitPrice, stock, fraction, prescriptionRequired, antibiotic, active xd
export const VIEW_ADMIN_STOCK_MOVEMENTS = 'vw_admin_movimientos_inventario'; // movementId, medicationId, medication, type, quantity, reason, creatorType, actor, createdAt xd
export const VIEW_ADMIN_ROOMS = 'vw_admin_consultorios'; // roomId, code, name, floor, active, activeBlocks xd
export const VIEW_ADMIN_ROOM_OCCUPANCY = 'vw_admin_consultorios_ocupacion'; // roomId, roomCode, shift, weekday, blockId, doctorId, doctor, validFrom, validTo xd

// Log reads (SPEC-018 minimum and the doctor's patient log; 020_administracion_lecturas.sql). Each procedure returns one page and the total in the OUTPUT parameter @total.
// The application never reads the log tables or their views: only these procedures (RN-17, D-51) xd
export const PROC_ADMIN_APPOINTMENT_STATUS_LOG = 'usp_listar_bitacora_estado_cita'; // @identificador_administrador, @desde date, @hasta date, @folio, @pagina, @tamano, @total OUTPUT -> logId, loggedAt (UTC), folio, previousStatus, newStatus, cost, policy, band, refundedAmount, actor, reason xd
export const PROC_ADMIN_CONSULTATION_HISTORY = 'usp_listar_historial_consulta'; // same parameters -> logId, loggedAt (UTC), username, role, ip, folio, doctor, patient, prescriptionFolio, outcome, specialty, room xd
export const PROC_DOCTOR_PATIENT_LOG = 'usp_listar_bitacora_citas_paciente'; // @identificador_doctor, @id_paciente, @nombre_paciente, @pagina, @tamano, @total OUTPUT -> logId, loggedAt, folio, appointmentAt, status, doctor, specialty, cost, patient, diagnosis xd

// In-hospital service purchases (D-94 phase 9; 021_d94_servicios_hospital.sql and 031), lane servicios-c. The actor is the session's identifier (D-87). The sale
// with service lines reuses PROC_CASHIER_COLLECT_SALE (usp_cobrar_venta, extended by 021 without changing its signature or its result) xd
export const PROC_RECEPTION_REGISTER_SERVICE_PURCHASE = 'usp_registrar_compra_servicios'; // @identificador_recepcion, @clave_registro, @id_paciente, @id_cliente_sin_cuenta, @lineas (JSON), @total_esperado -> purchase; requests xd
export const PROC_RECEPTION_RESCHEDULE_SERVICE_REQUEST = 'usp_reprogramar_solicitud_pendiente'; // @identificador_recepcion, @id_solicitud_servicio, @nuevo_inicio datetimeoffset -> the request xd
export const VIEW_RECEPTION_SERVICE_PURCHASE_STATUS = 'vw_estado_compra_servicio'; // folio, registeredAt, patientId, customerId, customer, customerKind, bookedByRole, requestCount, total, status, paidAt xd
export const VIEW_CASHIER_SERVICE_PURCHASES = 'vw_caja_compras_por_cobrar'; // folio, registeredAt, patientId, customerId, customer, customerKind, amount, pendingCount xd
export const VIEW_CASHIER_SERVICE_LINES = 'vw_caja_lineas_por_cobrar'; // folio, requestId, patientId, customerId, customer, serviceId, service, laboratory, startAt, endAt, price, state, stateLabel, collectibleUntil xd
export const VIEW_CASHIER_RECEIPT_SERVICE_LINES = 'vw_lineas_servicio_recibo_caja'; // saleId, folio, lineNumber, requestId, serviceFolio, service, laboratory, startAt, endAt, state, unitPrice xd
// Services, online part (M6; 019_servicios.sql, carril servicios-a). The account of the session is always @id_cuenta_actor, never a value from the client xd
export const VIEW_ONLINE_SERVICES = 'vw_servicios_en_linea'; // serviceId, name, description, price, scope, specialtyId (NULL for general), area, laboratory xd
export const PROC_SERVICE_SLOTS = 'usp_horarios_servicio'; // @fecha date -> startAt, endAt (UTC), shiftId, shift xd
export const PROC_PURCHASE_SERVICES = 'usp_comprar_servicios_en_linea'; // @id_paciente, @id_cuenta_actor, @lineas nvarchar(max) JSON [{idServicio, idEspecialidad, inicio}], @clave_idempotencia uniqueidentifier -> one row per request: outcome, folio, paidAt, total, transactionId, alreadyProcessed, requestId, service, laboratory, startAt, endAt, shift, price xd
export const PROC_PATIENT_SERVICES = 'usp_servicios_paciente'; // @id_paciente, @id_cuenta_actor -> PatientServiceItem columns xd
export const PROC_PATIENT_SERVICE_PURCHASE = 'usp_compra_servicio_paciente'; // @folio, @id_paciente, @id_cuenta_actor -> one row per request with the purchase columns repeated xd
export const PROC_PATIENT_SERVICE_RESULT = 'usp_resultado_servicio_paciente'; // @id_paciente, @id_cuenta_actor, @id_solicitud_servicio -> PatientServiceResult columns xd
// Reception (stage 3): check-in with a technician of the laboratory (D-84), the day's services and the technicians; no result columns (RN-14) xd
export const PROC_SERVICE_CHECK_IN = 'usp_registrar_llegada_servicio'; // @id_solicitud_servicio, @id_tecnico, @tipo_documento, @documento_otro, @id_tutor, @notas, @identificador_recepcion -> requestId, folio, customer, service, laboratory, technician, startAt, endAt, arrivedAt xd
export const VIEW_SERVICE_TECHNICIANS = 'vw_tecnicos_laboratorio'; // technicianId, name, laboratory (active technicians only) xd

// Patient record and catalog change log (030_administracion_revision.sql). Procedures only; the tables are never read directly (D-51) xd
export const PROC_ADMIN_PATIENT_RECORD = 'usp_expediente_paciente'; // @identificador_administrador, @id_paciente [, @conjunto 1-8] -> eight result sets (header, health, appointments, prescriptions, prescription lines, services, payments, sales)
export const PROC_ADMIN_CATALOG_LOG = 'usp_listar_bitacora_catalogo'; // @identificador_administrador, @desde, @hasta, @id_servicio, @pagina, @tamano, @total OUTPUT -> logId, loggedAt, entity, entityId, entityName, operation, field, previousValue, newValue, actor, reason
// Registration of people by reception and self-registration (016_registro_personas.sql) and the patient's health profile (028_perfil_alta_paciente.sql, SPEC-010) xd
export const PROC_REGISTER_TECHNICIAN = 'usp_registrar_tecnico'; // @hash_token, @nombre, @apellido_paterno, @apellido_materno, @curp, @numero_empleado, @fecha_contratacion, @correo_contacto, @telefono, @tipo_laboratorio ('general'|'specialty'), @id_especialidad, @nota_calificacion, @ip_cliente -> employeeId, fullName, employeeNumber, laboratoryId, laboratory, active xd
export const PROC_REGISTER_PATIENT_RECEPTION = 'usp_registrar_paciente_recepcion'; // @hash_token, @nombre, @apellido_paterno, @apellido_materno, @fecha_nacimiento, @curp, @telefono, @genero, @correo_contacto, @correo_acceso, @hash_contrasena, @ip_cliente -> patientId, accountId, hasAccount, fullName xd
export const PROC_REGISTER_PATIENT_SELF = 'usp_registrar_paciente_con_cuenta'; // @nombre, @apellido_paterno, @apellido_materno, @fecha_nacimiento, @curp, @correo, @hash_contrasena, @telefono, @genero, @ip_cliente -> accountId, patientId (never sent to the client) xd
export const PROC_PATIENT_HEALTH = 'usp_obtener_salud_paciente'; // @id_cuenta_actor, @id_paciente -> set 1: profile, set 2: allergies, set 3: measurements, set 4: conditions xd
export const PROC_PATIENT_UPDATE_CONTACT = 'usp_actualizar_contacto_paciente'; // @id_cuenta_actor, @id_paciente, @telefono, @genero, @cambiar_telefono, @cambiar_genero -> phone, gender xd
export const PROC_PATIENT_REPORT_MEASUREMENT = 'usp_registrar_medida_autorreportada'; // @id_cuenta_actor, @id_paciente, @estatura_cm, @peso_kg -> reportedAt xd
export const PROC_LIST_MINORS = 'usp_listar_menores_tutor'; // @id_cuenta_actor -> patientId, names, lastName1, lastName2, birthDate, gender, curp, relationship, linkedAt, age, canBook xd
export const PROC_LINK_MINOR = 'usp_vincular_menor_tutor'; // @id_cuenta_actor, @curp, @nombre, @apellido_paterno, @apellido_materno, @fecha_nacimiento, @genero, @parentesco -> patientId, created, names, lastName1, lastName2, birthDate, relationship xd
export const PROC_UNLINK_MINOR = 'usp_desvincular_menor_tutor'; // @id_cuenta_actor, @id_paciente -> patientId, unlinkedAt xd
export const PROC_PATIENT_ADD_ALLERGY = 'usp_agregar_alergia_autorreportada'; // @id_cuenta_actor, @id_paciente, @descripcion -> allergyId xd
export const PROC_PATIENT_WITHDRAW_ALLERGY = 'usp_retirar_alergia_autorreportada'; // @id_cuenta_actor, @id_paciente, @id_alergia, @motivo -> allergyId, deactivatedAt xd

// Free follow-up and free replacement (SPEC-006; 029_reposicion_gratuita.sql). The patient wrappers take the session account; the reception ones take the signed-in identifier xd
export const PARAM_ORIGINAL_FOLIO = 'folio_original'; // @folio_original varchar(20): the original appointment (status 7 or 8) that gives the right xd
export const PROC_BOOK_FREE_APPOINTMENT = 'usp_agendar_cita_gratuita'; // @id_cuenta_actor int, @folio_original varchar(20), @id_doctor int, @fecha_inicio datetimeoffset(3) -> folio, status, price, originalFolio, reason, startAt (UTC) xd
export const PROC_BOOK_FREE_APPOINTMENT_RECEPTION = 'usp_agendar_cita_gratuita_recepcion'; // @identificador_recepcion varchar(20), @folio_original, @id_doctor, @fecha_inicio -> the same row xd
export const PROC_LIST_FREE_BENEFITS = 'usp_listar_beneficios_gratuitos'; // @id_cuenta_actor, @id_paciente -> folio, reason, patientId, specialtyId, specialty, originalDoctorId, originalDoctor, originalStartAt, openedAt, deadline, state, freeFolio (UTC) xd
export const PROC_LIST_FREE_BENEFITS_RECEPTION = 'usp_listar_beneficios_gratuitos_recepcion'; // @identificador_recepcion, @id_paciente -> the same rows xd

// Doctor schedules by blocks (027_personal_horarios.sql; reception only, D-51: wrappers and views; no absences, D-132)
export const PROC_CHANGE_DOCTOR_SCHEDULE = 'usp_cambiar_horario_doctor'; // @hash_token, @id_doctor, @fecha_vigencia_inicio, @bloques (JSON), @motivo, @ip_cliente -> 2 result sets: summary, blocks xd
export const VIEW_DOCTOR_SCHEDULE = 'vw_horario_doctor'; // doctorId, blockId, weekday, weekdayName, shift, startTime, endTime, roomId, roomCode, validFrom, validTo, isCurrent, isFuture (text times and dates) xd
export const VIEW_RECEPTION_ROOMS = 'vw_consultorios_recepcion'; // roomId, code, name, floor (active rooms) xd

// Rubric 3P block (038_rubrica_3p.sql). The doctor and the staff member are the institutional identifier of the session, never a value of the request (D-87) xd
export const PROC_DOCTOR_PRESCRIPTION_LIST = 'usp_listar_recetas_doctor'; // @identificador_doctor varchar(20), @desde date NULL, @hasta date NULL, @texto nvarchar(200) NULL, @pagina int, @tamano int, @total int OUTPUT -> prescriptionFolio, issuedAt (UTC), appointmentFolio, patientId, patient, patientAgeYears, doctor, doctorLicense, diagnosis, treatment, treatmentDuration, observations, medications (JSON text or NULL) xd
export const PROC_ISSUE_PATIENT_TICKET = 'usp_emitir_ticket_paciente'; // @identificador_personal varchar(20) (reception or administrator), @id_paciente int -> set 1: patientId, patientName, total; set 2: kind, reference, itemName, quantity, unitPrice, lineTotal, createdAt xd

// Temporary password (040_contrasena_temporal.sql; D-136, D-149): the actor is the session token, never a value of the request xd
export const PROC_ISSUE_TEMPORARY_PASSWORD = 'usp_emitir_contrasena_temporal'; // @hash_token, @tipo_objetivo varchar(10) account|employee|patient, @id_objetivo int, @hash_contrasena, @ip_cliente -> accountId, role, identifier, issuedAt, revokedSessions xd

// Doctor, patient and public routes (041_medico_paciente_publico.sql; block 4). Wrappers only: the *_con_referencia cores are never granted. Doctor actors are the institutional identifier of the session xd
export const PROC_DOCTOR_PROFILE = 'usp_perfil_doctor'; // @identificador_doctor -> set 1: identifier, fullName, specialty, license, curp, employeeNumber, hiredOn, seesMinors, email, phone, specialtyId; set 2: the current and future schedule blocks (weekday, weekdayName, shift, startTime, endTime, roomCode, validFrom, validTo, isCurrent, blockId, roomId, isFuture) xd
export const PROC_DOCTOR_PATIENT_RECORD = 'usp_expediente_doctor'; // @identificador_doctor, @folio_cita, @fecha date NULL -> 4 sets: header, health (allergy|condition|measurement), consultations, results; 51310 not this doctor's appointment, 51311 outside its D-24 window xd
export const PROC_DOCTOR_SERVICE_RESULT = 'usp_resultado_servicio_doctor'; // @identificador_doctor, @id_paciente, @id_solicitud -> the columns of usp_resultado_servicio_paciente; 51301 outside the window, 51302 xd
export const PROC_DOCTOR_INCOMPLETE_CASE = 'usp_caso_incompleto_doctor'; // @identificador_doctor, @folio_cita -> folio, declaredBy, declaredByName, declaredAt, reason, careProvided, caseState xd
export const PROC_CHOOSE_INCOMPLETE_REFUND = 'usp_elegir_reembolso_consulta_incompleta'; // @id_cuenta_actor, @folio_cita -> folio, caseState, choice, choiceAt, refundAmount, refundState, replayed xd
export const PROC_OWN_PATIENT_ACCOUNT = 'usp_cuenta_propia_paciente'; // @id_cuenta_actor -> accountId, patientId, fullName, birthDate, curp, loginEmail, contactEmail, phone xd
export const PROC_PUBLIC_PAYMENT_LOOKUP = 'usp_consultar_pago_publico'; // @folio, @codigo_referencia char(20) -> amount, currency, paymentDeadline (UTC), status; 51307 for every failed pair xd
export const PROC_PUBLIC_PAYMENT_PAY = 'usp_pagar_cita_publico'; // @folio, @codigo_referencia, @clave_idempotencia -> the 10 columns of usp_pagar_cita_simulado; the server sends only outcome, status, amount and paidAt xd
export const PROC_FORMER_MINOR_LOOKUP = 'usp_consultar_exmenor'; // @curp -> outcome, fullName, birthDate xd
export const PROC_FORMER_MINOR_ACTIVATE = 'usp_activar_cuenta_exmenor'; // @curp, @correo, @hash_contrasena, @telefono, @genero, @ip_cliente -> accountId, patientId (never sent to the client) xd
export const PROC_ENABLE_PATIENT_PORTAL = 'usp_habilitar_portal_paciente'; // @hash_token, @id_paciente, @correo_acceso, @hash_contrasena, @ip_cliente -> patientId, accountId (never sent), fullName xd

// Reception: patients, technicians, minors, details and replacements (042_recepcion_pacientes_registro_bajas.sql; block 5). Wrappers only: the *_con_referencia cores are never granted. These
// procedures resolve the actor by @hash_token (the older reception ones use @identificador_*; see glosario.md). VIEW_RECEPTION_SERVICES is no longer read: GET /services/today reads the service rows of vw_registro_llegadas xd
export const PROC_SET_PATIENT_STATE = 'usp_cambiar_estado_paciente'; // @hash_token, @id_paciente, @activar bit, @motivo nvarchar(4000), @ip_cliente -> patientId, isActive, changedAt, revokedSessions; 51340 (folios), 51341, 51080, 51242 xd
export const PROC_SET_TECHNICIAN_STATE = 'usp_cambiar_estado_tecnico'; // @hash_token, @id_tecnico, @activar bit, @motivo, @ip_cliente -> technicianId, isActive, changedAt; 51342 (folios), 51343, 51080 xd
export const PROC_SEARCH_PATIENTS_RECEPTION = 'usp_buscar_pacientes_recepcion'; // @hash_token, @texto nvarchar(100) -> patientId, fullName, birthDate, isMinor, curp, phone, contactEmail, hasAccount, isActive, guardianId, guardianName (TOP 50) xd
export const PROC_PATIENT_RECORD_RECEPTION = 'usp_ficha_paciente_recepcion'; // @hash_token, @id_paciente -> 4 sets: header (+ gender, createdAt), links (relation guardian|minor), appointments, services; 51242 xd
export const PROC_BOOK_APPOINTMENT_RECEPTION = 'usp_agendar_cita_recepcion'; // @hash_token, @id_paciente, @id_doctor, @id_especialidad, @fecha_inicio datetimeoffset(3) -> the columns of usp_agendar_cita xd
export const PROC_REGISTER_MINOR_RECEPTION = 'usp_registrar_menor_recepcion'; // @hash_token, @id_paciente_tutor, @curp, @nombre, @apellido_paterno, @apellido_materno, @fecha_nacimiento, @genero, @parentesco, @ip_cliente -> patientId, fullName, guardianId, guardianName xd
export const PROC_APPOINTMENT_DETAIL_RECEPTION = 'usp_detalle_cita_recepcion'; // @hash_token, @folio_cita -> 3 sets: header, status history (fromStatus, toStatus, changedAt, actor; no reason), doctor cancellation requests; 51019 xd
export const PROC_SERVICE_DETAIL_RECEPTION = 'usp_detalle_servicio_recepcion'; // @hash_token, @id_solicitud_servicio -> one row; 51125 xd
export const PROC_FREE_REPLACEMENTS_RECEPTION = 'usp_listar_reposiciones_recepcion'; // @hash_token -> the columns of usp_listar_beneficios_gratuitos_recepcion plus patient, isMinor, guardianName xd
// Block 6 (043_administracion_bitacoras_busqueda.sql): account-event log, person search, guardian links and walk-in record of the administrator. Procedures only (D-51) xd
export const PROC_ADMIN_ACCOUNT_EVENT_LOG = 'usp_listar_bitacora_eventos_cuenta'; // @identificador_administrador, @desde, @hasta, @tipo_evento, @cuenta, @pagina, @tamano, @total OUTPUT -> logId, loggedAt (UTC), eventType, subjectAccount, subjectRole, subjectName, previousValue, newValue, actorType, actor, ip, reason xd
export const PROC_ADMIN_PERSON_SEARCH = 'usp_buscar_personas_admin'; // @identificador_administrador, @texto -> set 1 patients (patientId, fullName, birthDate, age, curp, email, phone, hasAccount, active, isMinor), set 2 walk-ins (customerId, fullName, birthDate, age, phone, email, guardianName, registeredAt) xd
export const PROC_ADMIN_GUARDIAN_LINKS = 'usp_vinculos_tutor_admin'; // @identificador_administrador, @id_paciente -> linkId, direction, minorPatientId, minorName, guardianName, guardianPatientId, relationship, active, linkedAt, endedAt, endReason xd
export const PROC_ADMIN_WALK_IN_RECORD = 'usp_registro_cliente_sin_cuenta_admin'; // @identificador_administrador, @id_cliente_sin_cuenta -> 3 sets: header, services (reservationFolio ... resultSummary), finalized sales xd
