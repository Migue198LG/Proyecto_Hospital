# Use-case diagrams

Status: v1.0, 2026-12-01. Semantic content of the use-case diagrams of the second assessment (rubric: 10%). UML 2 notation; diagram labels are in Spanish and are kept here as they appear. The brief is [`../briefs/use-case-diagrams.md`](../briefs/use-case-diagrams.md) and the editable draw.io sources are in `espanol/diagramas/casos-de-uso-es/`. These tables prevail over the XML: every drawn element appears here with the same name. The use cases come from the six role canvases (D-86) as reviewed through D-133 and from the requirements; nothing here is implemented except what the second-submission demo already runs (booking an appointment).

## Conventions

| Symbol | Meaning |
| --- | --- |
| Stick figure | Actor: a human role or the system clock (time actor) |
| Oval with identifier `CU-NN` | Use case: an action with a verb that the actor completes in the system |
| Rectangle "Sistema de gestión hospitalaria · Hospital Callejas" | System boundary |
| Folder | Package of use cases per role (overview only) |
| Solid line | Association between an actor and a use case |
| Dashed arrow «include» | The base case always runs the included case |
| Dashed arrow «extend» [condition] | The extending case is added to the base only when the condition holds |
| Arrow with a hollow triangle | Generalization between actors |

## Actors

| Actor | Kind | Description |
| --- | --- | --- |
| Visitante | Primary | Person without a session on the public site; can create a patient account |
| Usuario | Abstract | Abstract actor: any of the five roles with an account; generalizes Paciente, Médico, Recepcionista, Cajero, and Administrador |
| Paciente | Primary | Patient with an account; also acts as the guardian of linked minors (D-34). Any network |
| Médico | Primary | Doctor; every function only on site, through the hospital network (D-41; D-122) |
| Recepcionista | Primary | Registers people and arrivals, books on behalf of patients, approves doctor cancellations; never collects money or sees clinical content (D-35). Hospital network only |
| Cajero | Primary | Sells medications and collects the service purchases reception registers; never consultations (D-04; D-119). Hospital network only |
| Administrador | Primary | Maintains receptionist accounts and the catalogs and reads all hospital data; validates nothing (D-47; D-79; D-119). Hospital network only |
| Reloj del sistema | Secondary (time) | Time actor: starts the automatic rules (payment deadline, no-show at 15 minutes, 24-hour clinical window, end of the service hour) |

Generalization: Paciente, Médico, Recepcionista, Cajero, and Administrador specialize Usuario and inherit CU-02 and CU-03. Every function of Médico, Recepcionista, Cajero, and Administrador includes CU-04: outside the hospital network no data is read (D-41). There is no external payment gateway: online payment is simulated inside the system (D-38).

## Access (Acceso al sistema)

| Id | Use case (diagram label) | Meaning | Primary actor | Secondary actors | Canvas screen | Sources |
| --- | --- | --- | --- | --- | --- | --- |
| CU-01 | Crear cuenta de paciente | Create a patient account | Visitante | — | UI-C02 · Crear cuenta de paciente | RF-02; D-60 |
| CU-02 | Iniciar sesión | Log in | Usuario | — | UI-C01 · Iniciar sesión | RF-01; D-27 |
| CU-03 | Cerrar sesión | Log out | Usuario | — | Cabecera de todas las pantallas | D-65 |
| CU-04 | Verificar acceso desde la red del hospital | Check access from the hospital network | Usuario | — | UI-C03 · Disponible solo desde la red del hospital | D-03; D-09; D-41 |

## Patient portal (Portal del paciente)

| Id | Use case (diagram label) | Meaning | Primary actor | Secondary actors | Canvas screen | Sources |
| --- | --- | --- | --- | --- | --- | --- |
| CU-05 | Consultar el inicio del paciente | View the patient home | Paciente | — | UI-P01 · Inicio del paciente | UI-P01 |
| CU-06 | Consultar y editar mis datos | View and edit my data (telephone, gender, e-mail, password) | Paciente | — | UI-P02 · Mis datos | D-63; D-64 |
| CU-07 | Agregar o vincular un menor | Add or link a minor | Paciente | — | UI-P12 · Mis menores | D-67 |
| CU-08 | Desvincular a un menor | Unlink a minor | Paciente | — | UI-P12 · Información del menor | D-133 |
| CU-09 | Agendar cita | Book an appointment (for self or a linked minor) | Paciente | — | UI-P03 · Persona, médico y horario; UI-P03 · Revisión | RF-05; RN-01; D-69 |
| CU-10 | Pagar la cita en línea (simulado) | Pay the appointment online (simulated) | Paciente | — | UI-P04 · Comprobante y pago en línea (simulado) | D-38; RN-06 |
| CU-11 | Consultar mis citas | View my appointments and their detail | Paciente | — | UI-P05 · Citas y detalle | UI-P05 |
| CU-12 | Ver y descargar la receta | View and download the prescription | Paciente | — | UI-P05 · Receta emitida | D-52; D-76 |
| CU-13 | Cancelar una cita | Cancel an appointment | Paciente | — | UI-P06 · Confirmar cancelación | RN-07; D-75 |
| CU-14 | Dar seguimiento a mis reembolsos | Track my refunds | Paciente | — | UI-P08 · Seguimiento de reembolsos | UI-P08 |
| CU-15 | Elegir seguimiento o reembolso de una consulta incompleta | Choose a follow-up or a refund for an incomplete consultation | Paciente | — | UI-P13 · Consulta incompleta | D-79; D-82 |
| CU-16 | Agendar cita sin costo | Book a free follow-up or replacement appointment within 48 hours | Paciente | — | UI-P13 · Consulta incompleta; UI-P05 · Citas y detalle | D-80 |
| CU-17 | Comprar servicios en línea | Buy services online (choose, schedule, and pay in one journey) | Paciente | — | UI-P10 · Persona y servicios; UI-P10 · Fecha y horario; UI-P10 · Revisión y pago; UI-P10 · Comprobante de compra | D-83; RF-21 |
| CU-18 | Consultar mis servicios y resultados | View my services and results | Paciente | — | UI-P11 · Servicios | D-48; D-83 |

## Doctor (Médico)

| Id | Use case (diagram label) | Meaning | Primary actor | Secondary actors | Canvas screen | Sources |
| --- | --- | --- | --- | --- | --- | --- |
| CU-19 | Consultar la agenda | View the agenda (today and week) | Médico | — | UI-D01 · Agenda | D-122 |
| CU-20 | Atender la consulta | Attend the consultation (autosaved prescription in progress) | Médico | — | UI-D02 · Consulta | D-30; D-55 |
| CU-21 | Cerrar la consulta y emitir la receta | Close the consultation and issue the prescription | Médico | — | UI-D02 · Consulta; UI-D04 · Receta | D-30; RN-45; D-120 |
| CU-22 | Declarar la consulta incompleta | Declare the consultation incomplete | Médico | — | UI-D02 · Consulta | D-57; D-81 |
| CU-23 | Consultar el expediente del paciente | View the patient medical record | Médico | — | UI-D03 · Expediente | D-24; D-120 |
| CU-24 | Consultar mis consultas | View my consultations | Médico | — | UI-D02 · Consultas | D-122 |
| CU-25 | Consultar recetas emitidas | View issued prescriptions | Médico | — | UI-D04 · Recetas; UI-D04 · Receta | D-120; D-122 |
| CU-26 | Solicitar la cancelación de una cita | Request the cancellation of an appointment | Médico | Recepcionista | UI-D06 · Solicitudes de cancelación; UI-D06 · Solicitud de cancelación | RN-08; D-36; D-122 |
| CU-27 | Consultar mi perfil y cambiar contacto y contraseña | View my profile and change contact data and password | Médico | — | UI-D05 · Mi perfil | D-121 |

## Reception (Recepción)

| Id | Use case (diagram label) | Meaning | Primary actor | Secondary actors | Canvas screen | Sources |
| --- | --- | --- | --- | --- | --- | --- |
| CU-28 | Consultar el inicio de recepción | View the reception home | Recepcionista | — | UI-R01 · Inicio de recepción | D-130 |
| CU-29 | Registrar un paciente | Register a patient (adult or minor) | Recepcionista | — | UI-R03 · Registrar paciente | D-35; D-67; D-124 |
| CU-30 | Buscar paciente y consultar su expediente administrativo | Search a patient and view the administrative record | Recepcionista | — | UI-R03 · Pacientes; UI-R03 · Expediente administrativo | UI-R03 |
| CU-31 | Agendar cita a nombre del paciente | Book an appointment on the patient's behalf | Recepcionista | — | UI-R03 · Agendar cita | D-124; RN-01 |
| CU-32 | Desactivar o reactivar a un paciente | Deactivate or reactivate a patient | Recepcionista | — | UI-R03 · Expediente administrativo | D-35; D-125 |
| CU-33 | Registrar personal | Register staff (doctor, receptionist, cashier, technician) | Recepcionista | — | UI-R04 · Personal; UI-R04 · Registrar personal | D-33; D-35; D-84 |
| CU-34 | Corregir la ficha y el horario del médico | Correct a doctor's record and working schedule | Recepcionista | — | UI-R04 · Ficha del personal | D-121; D-127 |
| CU-35 | Desactivar o reactivar personal | Deactivate or reactivate staff | Recepcionista | — | UI-R04 · Ficha del personal | D-35; D-126 |
| CU-36 | Aprobar o rechazar la cancelación de un médico | Approve or reject a doctor's cancellation request | Recepcionista | Médico | UI-R05 · Cancelaciones | RN-08; D-36 |
| CU-37 | Cancelar una cita a nombre del paciente | Cancel an appointment on the patient's behalf | Recepcionista | — | UI-R05 · Cancelaciones | RN-07 |
| CU-38 | Registrar la llegada | Register the arrival (consultation or service) | Recepcionista | — | UI-R06 · Registro de llegada; UI-R06 · Registrar llegada y asignar técnico | D-43; D-55; D-128 |
| CU-39 | Registrar el documento de identidad presentado | Record the type of identity document shown (INE, passport, other); reception checks it in person, the system stores the type in the arrival | Recepcionista | — | UI-R06 · Registrar llegada y asignar técnico | D-55; D-70; D-128; llegada.tipo_documento_identidad |
| CU-40 | Asignar técnico | Assign a technician (services) | Recepcionista | — | UI-R06 · Registrar llegada y asignar técnico | D-33; D-84 |
| CU-41 | Consultar el detalle de una cita o servicio | View an appointment or service detail | Recepcionista | — | UI-R06 · Detalle de cita o servicio | D-130 |
| CU-42 | Registrar la compra de servicios | Register a service purchase | Recepcionista | — | UI-R07 · Compra de servicios | D-83; RF-32 |
| CU-43 | Registrar o reutilizar un cliente sin cuenta | Record or reuse a walk-in customer | Recepcionista | — | UI-R07 · Compra de servicios | D-45; D-58; D-72 |
| CU-44 | Declarar incompleta una consulta en curso | Declare a consultation in progress incomplete | Recepcionista | — | UI-R08 · Inasistencias y citas de reposición | D-57; RF-28 |
| CU-45 | Crear cita sin costo a nombre del paciente | Create a free follow-up or replacement appointment on the patient's behalf | Recepcionista | — | UI-R08 · Crear cita sin costo | D-80 |

## Cashier (Caja)

| Id | Use case (diagram label) | Meaning | Primary actor | Secondary actors | Canvas screen | Sources |
| --- | --- | --- | --- | --- | --- | --- |
| CU-46 | Consultar el inicio de caja | View the cashier home | Cajero | — | UI-K01 · Inicio de caja | UI-K01 |
| CU-47 | Buscar receta por folio | Find a prescription by folio | Cajero | — | UI-K01 · Inicio de caja; UI-K03 · Venta | D-56; RN-31 |
| CU-48 | Vender medicamentos | Sell medications to a registered patient or to a customer who only gives a name; buying prescribed medications is optional and may be partial; the system checks stock | Cajero | — | UI-K03 · Venta | RF-14; D-119 |
| CU-49 | Verificar la receta | Verify the prescription (fraction IV) | Cajero | — | UI-K03 · Venta | D-49; D-119 |
| CU-50 | Cobrar la compra de servicios | Collect a service purchase | Cajero | — | UI-K01 · Inicio de caja; UI-K03 · Venta | D-83; D-119 |
| CU-51 | Buscar cliente sin cuenta | Find a walk-in customer by name or telephone | Cajero | — | UI-K03 · Venta | D-58; D-119 |
| CU-52 | Emitir el ticket | Issue the receipt | Cajero | — | UI-K03 · Venta | RF-14 |
| CU-53 | Consultar y reimprimir tickets | View and reprint receipts | Cajero | — | UI-K04 · Tickets | UI-K04 |
| CU-54 | Consultar existencias | View stock directly (UI-K06); different from the automatic stock check during a sale | Cajero | — | UI-K06 · Existencias | D-119 |

## Administration (Administración)

| Id | Use case (diagram label) | Meaning | Primary actor | Secondary actors | Canvas screen | Sources |
| --- | --- | --- | --- | --- | --- | --- |
| CU-55 | Consultar el inicio del administrador | View the administrator home | Administrador | — | UI-A01 · Inicio del administrador | D-119 |
| CU-56 | Crear, desactivar o reactivar cuentas de recepción | Create, deactivate, or reactivate receptionist accounts | Administrador | — | UI-A02 · Usuarios y empleados | D-35; D-47 |
| CU-57 | Administrar especialidades, costos y consultorios | Maintain specialties, costs, and rooms | Administrador | — | UI-A03 · Catálogos | D-62 |
| CU-58 | Administrar medicamentos y existencias | Maintain medications and stock | Administrador | — | UI-A04 · Farmacia | D-49; D-119 |
| CU-59 | Administrar el catálogo de servicios | Maintain the service catalog | Administrador | — | UI-A05 · Servicios; UI-A07 · Catálogo de servicios: editar servicio | D-83; D-123 |
| CU-60 | Consultar bitácoras | View audit logs | Administrador | — | UI-A06 · Bitácoras | D-35; D-120 |
| CU-61 | Consultar expedientes del hospital | View hospital records | Administrador | — | UI-A09 · Expedientes del hospital | D-35; D-42 |

## Automatic processes (Procesos automáticos)

| Id | Use case (diagram label) | Meaning | Primary actor | Secondary actors | Canvas screen | Sources |
| --- | --- | --- | --- | --- | --- | --- |
| CU-62 | Cancelar citas por falta de pago | Cancel unpaid appointments after 8 hours | Reloj del sistema | — | UI-P05 · Citas y detalle (estado) | RN-06 |
| CU-63 | Marcar «No acudió» | Set No-show 15 minutes after the start without a check-in | Reloj del sistema | — | UI-R08 · Inasistencias y citas de reposición | D-83; D-131 |
| CU-64 | Cerrar la ventana clínica de 24 horas | Make a consultation still in progress incomplete when its 24-hour window ends | Reloj del sistema | — | UI-D02 · Consultas | D-57 |
| CU-65 | Marcar el servicio «Realizado» y generar su resultado | Set a service to Realizado and generate its result | Reloj del sistema | — | UI-P11 · Servicios | D-48; D-83; D-122 |

## Relationships between use cases

| Kind | From | To | Condition |
| --- | --- | --- | --- |
| «extend» | CU-13 Cancelar una cita | CU-11 Consultar mis citas | cita pagada que no ha empezado |
| «extend» | CU-10 Pagar la cita en línea (simulado) | CU-11 Consultar mis citas | cita pendiente de pago |
| «extend» | CU-12 Ver y descargar la receta | CU-11 Consultar mis citas | consulta atendida |
| «include» | CU-20 Atender la consulta | CU-23 Consultar el expediente del paciente | — |
| «include» | CU-38 Registrar la llegada | CU-39 Registrar el documento de identidad presentado | — |
| «extend» | CU-40 Asignar técnico | CU-38 Registrar la llegada | es un servicio |
| «extend» | CU-43 Registrar o reutilizar un cliente sin cuenta | CU-42 Registrar la compra de servicios | cliente sin cuenta |
| «extend» | CU-47 Buscar receta por folio | CU-48 Vender medicamentos | trae receta del hospital |
| «extend» | CU-49 Verificar la receta | CU-48 Vender medicamentos | medicamento de fracción IV |
| «include» | CU-48 Vender medicamentos | CU-52 Emitir el ticket | — |
| «include» | CU-50 Cobrar la compra de servicios | CU-52 Emitir el ticket | — |
| «extend» | CU-51 Buscar cliente sin cuenta | CU-50 Cobrar la compra de servicios | cliente sin cuenta |

## Preconditions (neither «include» nor «extend»)

| Use case | Precondition |
| --- | --- |
| CU-09 Agendar cita | a session started (CU-02) |
| CU-08 Desvincular a un menor | a linked minor exists |
| CU-16 Agendar cita sin costo | an incomplete-consultation case or a No-show of less than 48 hours exists |
| CU-21 Cerrar la consulta y emitir la receta | the consultation is in progress, within the 24-hour window |
| CU-22 Declarar la consulta incompleta | the consultation is in progress, within the 24-hour window |
| CU-50 Cobrar la compra de servicios | reception registered the service purchase first (CU-42) |

The instructor noted that booking and cancelling are not related by «include» or «extend»: cancelling only needs the appointment to exist. Cancelling, paying online, and viewing the prescription therefore extend Consultar mis citas, because the canvas runs them from the detail of an existing appointment (UI-P05 → UI-P06), and they are not connected to Agendar; the other cases stay independent with their precondition. «include» is used only when the base case always runs the other one, and «extend» when the other one is added inside the same flow under a condition. "Consultar existencias" (CU-54) is the cashier's direct stock lookup; the stock check at collection is done by the system and appears in the "Venta en caja" sequence, not as a cashier use case. The identity document type is stored in `llegada.tipo_documento_identidad` (ine, passport, other).

## Diagram

One file, one page: `espanol/diagramas/casos-de-uso-es/casos-de-uso-completo-es.xml`, with all actors, use cases CU-01 to CU-65 grouped by role inside the system boundary, one association line per actor and use case, the relationships of the table above, and the generalization to Usuario.

The earlier task-1 model (seven pages, one per home screen, 56 cases) was replaced: it came only from the six home screens and included sale voids, the custom service, performed-but-unpaid services, and an external payment gateway, which the current decisions withdraw (D-83; D-119; D-123). It remains in the Git history.
