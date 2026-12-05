// Owner: server/DB team (project owner). Changes through a reviewed PR. xd

// Stored procedures (EXECUTE) xd
export const PROC_LIST_SPECIALTIES = 'usp_listar_especialidades'; // @id_paciente int NULL -> id, code, name, price xd
export const PROC_LIST_DOCTORS = 'usp_listar_doctores'; // @id_especialidad smallint, @id_paciente int NULL -> id, name, shift, days ("Lunes,Martes") xd
export const PROC_DOCTOR_SLOTS = 'usp_horarios_doctor'; // @id_doctor int, @fecha date -> startAt, endAt (datetime2(3), UTC) xd
export const PROC_BOOK_APPOINTMENT = 'usp_agendar_cita'; // @id_paciente int, @id_doctor int, @id_especialidad smallint, @fecha_inicio datetimeoffset(3) -> folio, status, paymentReference, paymentDeadline (UTC), price xd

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
  actorAccountId: 'id_cuenta_actor',
  idempotencyKey: 'clave_idempotencia',
} as const;

// Views (SELECT only) xd
export const VIEW_DOCTOR_AGENDA = 'vw_agenda_doctor'; // id_doctor, doctor, especialidad, id_cita, folio, id_paciente, paciente, fecha_local date, hora_inicio_local time, hora_fin_local time, consultorio, id_estado_cita, estado, precio xd
export const VIEW_RECEPTION_FOLLOW_UP = 'vw_seguimiento_recepcion'; // tipo_seguimiento, id_cita, folio, paciente, doctor, consultorio, fecha_local, hora_inicio_local, minutos_transcurridos xd
export const VIEW_DEMO_PATIENTS = 'vw_pacientes_demo'; // id, name, birthDate ('YYYY-MM-DD') xd
export const VIEW_PATIENT_APPOINTMENTS = 'vw_citas_paciente'; // PatientAppointment columns plus id_paciente xd
export const VIEW_PATIENT_APPOINTMENTS_PATIENT_COLUMN = 'id_paciente'; // filter column of the view above xd
export const VIEW_ADMIN_REVIEW = 'vw_revision_administrador'; // tipo_revision, id_referencia, fecha datetime2, descripcion, ocurrencias, estado xd
export const VIEW_RECEPTION_ARRIVALS = 'vw_llegadas_recepcion'; // appointmentId, folio, patient, isMinor, guardianId, guardianName, doctor, room (code), startAt, endAt (UTC), status, paid, arrivedAt (UTC or NULL), windowOpen xd

// Cancellation and refunds (SPEC-013, D-89) xd
export const PROC_CANCELLATION_PREVIEW = 'usp_vista_previa_cancelacion'; // @folio varchar(20), @id_paciente int -> result set 1: folio, status, cancelable, reason, startAt, paidAmount, currentPercent, estimatedRefund; result set 2: percent, fromAt, toAt, isCurrent xd
export const PROC_CANCEL_APPOINTMENT = 'usp_cancelar_cita'; // @folio varchar(20), @id_paciente int -> folio, status, refundPercent, refundAmount, refundState xd
export const PROC_CANCEL_APPOINTMENT_RECEPTION = 'usp_cancelar_cita_recepcion'; // @folio varchar(20), @identificador_recepcion varchar(20) -> same row as above xd
export const PROC_RUN_SWEEPS = 'usp_ejecutar_barridos'; // @retraso_reembolso_minutos int (1-1440) -> expiredCount, noShowCount, completedRefunds xd
export const VIEW_PATIENT_REFUNDS = 'vw_reembolsos_paciente'; // id_paciente, refundId, folio, specialty, doctor, paidAmount, percent, amount, origin, state, requestedAt, executedAt xd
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
export const PROC_VALIDATE_SESSION = 'usp_validar_sesion'; // @hash_token, @minutos_inactividad -> the same two sets xd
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

// Cashier (SPEC-015, M7; 012_ventas_caja.sql, 020_administracion_lecturas.sql), lane L6. The actor is @identificador_cajero = the session's identifier (D-87) xd
export const PROC_CASHIER_FIND_PRESCRIPTION = 'usp_buscar_receta_caja'; // @identificador_cajero, @folio varchar(8000) -> folio, lineNumber (NULL when the prescription has no lines), medicationName; no rows when the folio is not an issued prescription xd
export const PROC_CASHIER_COLLECT_SALE = 'usp_cobrar_venta'; // @identificador_cajero, @token_cobro, @id_paciente, @id_cliente_sin_cuenta, @nombre_cliente, @lineas (JSON [{idMedicamento, cantidad}]), @total_esperado, @origen_receta, @folio_receta, @receta_confirmada, @registro_antibiotico_anotado, @vigencia_y_saldo_confirmados, @accion_documento -> the columns of vw_recibos_caja plus alreadyCollected xd
export const VIEW_CASHIER_STOCK = 'vw_existencias_caja'; // medicationId, name, presentation, saleUnit, fraction, prescriptionRequired, antibiotic, unitPrice, stock xd
export const VIEW_CASHIER_PATIENT_SEARCH = 'vw_busqueda_paciente_caja'; // patientId, fullName, email xd
export const VIEW_CASHIER_CUSTOMER_SEARCH = 'vw_busqueda_cliente_caja'; // customerId, fullName (020) xd
export const VIEW_CASHIER_RECEIPTS = 'vw_recibos_caja'; // saleId, folio, soldAt, cashierId, buyer, buyerKind, prescriptionSource, prescriptionFolio, documentAction, lineCount, total, status xd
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
export const VIEW_ADMIN_SERVICES = 'vw_admin_servicios'; // serviceId, name, description, price, scope, specialtyIds (JSON text), specialties, onlineBookable, prescriptionRequired, isCustom, active, ... xd
export const VIEW_ADMIN_MEDICATIONS = 'vw_admin_medicamentos'; // medicationId, name, presentation, saleUnit, unitPrice, stock, fraction, prescriptionRequired, antibiotic, active xd
export const VIEW_ADMIN_STOCK_MOVEMENTS = 'vw_admin_movimientos_inventario'; // movementId, medicationId, medication, type, quantity, reason, creatorType, actor, createdAt xd
export const VIEW_ADMIN_ROOMS = 'vw_admin_consultorios'; // roomId, code, name, floor, active, activeBlocks xd

// Log reads (SPEC-018 minimum and the doctor's patient log; 020_administracion_lecturas.sql). Each procedure returns one page and the total in the OUTPUT parameter @total.
// The application never reads the log tables or their views: only these procedures (RN-17, D-51) xd
export const PROC_ADMIN_APPOINTMENT_STATUS_LOG = 'usp_listar_bitacora_estado_cita'; // @identificador_administrador, @desde date, @hasta date, @folio, @pagina, @tamano, @total OUTPUT -> logId, loggedAt (UTC), folio, previousStatus, newStatus, cost, policy, band, refundedAmount, actor, reason xd
export const PROC_ADMIN_CONSULTATION_HISTORY = 'usp_listar_historial_consulta'; // same parameters -> logId, loggedAt (UTC), username, role, ip, folio, doctor, patient, prescriptionFolio, outcome, specialty, room xd
export const PROC_DOCTOR_PATIENT_LOG = 'usp_listar_bitacora_citas_paciente'; // @identificador_doctor, @id_paciente, @nombre_paciente, @pagina, @tamano, @total OUTPUT -> logId, loggedAt, folio, appointmentAt, status, doctor, specialty, cost, patient, diagnosis xd
