// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// TODO: replace with the final Spanish object names once the SQL scripts are ready; this is the only file to change. xd

// Stored procedures (EXECUTE) xd
export const PROC_LIST_SPECIALTIES = 'usp_listar_especialidades'; // @patient_id -> Specialty columns xd
export const PROC_LIST_DOCTORS = 'usp_listar_medicos'; // @specialty_id -> id, name, shift, days ("Lunes,Martes") xd
export const PROC_DOCTOR_SLOTS = 'usp_horarios_medico'; // @doctor_id, @date -> startAt, endAt xd
export const PROC_BOOK_APPOINTMENT = 'usp_agendar_cita'; // @patient_id, @doctor_id, @specialty_id, @start_at xd

// Views (SELECT only) xd
export const VIEW_DEMO_PATIENTS = 'vw_pacientes_demo'; // id, name, birthDate xd
export const VIEW_PATIENT_APPOINTMENTS = 'vw_citas_paciente'; // PatientAppointment columns, filtered by patient id xd
