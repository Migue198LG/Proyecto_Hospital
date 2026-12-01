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
} as const;

// Views (SELECT only) xd
export const VIEW_DOCTOR_AGENDA = 'vw_agenda_doctor'; // id_doctor, doctor, especialidad, id_cita, folio, id_paciente, paciente, fecha_local date, hora_inicio_local time, hora_fin_local time, consultorio, id_estado_cita, estado, precio xd
export const VIEW_RECEPTION_FOLLOW_UP = 'vw_seguimiento_recepcion'; // tipo_seguimiento, id_cita, folio, paciente, doctor, consultorio, fecha_local, hora_inicio_local, minutos_transcurridos xd
export const VIEW_DEMO_PATIENTS = 'vw_pacientes_demo'; // id, name, birthDate ('YYYY-MM-DD') xd
export const VIEW_PATIENT_APPOINTMENTS = 'vw_citas_paciente'; // PatientAppointment columns plus id_paciente xd
export const VIEW_PATIENT_APPOINTMENTS_PATIENT_COLUMN = 'id_paciente'; // filter column of the view above xd
export const VIEW_ADMIN_REVIEW = 'vw_revision_administrador'; // tipo_revision, id_referencia, fecha datetime2, descripcion, ocurrencias, estado xd
export const VIEW_RECEPTION_ARRIVALS = 'vw_llegadas_recepcion'; // appointmentId, folio, patient, isMinor, guardianId, guardianName, doctor, room (code), startAt, endAt (UTC), status, paid, arrivedAt (UTC or NULL), windowOpen xd
