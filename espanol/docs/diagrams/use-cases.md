# Modelo de casos de uso

Estado: v2.0, 2026-12-03. Reconstrucción del modelo de casos de uso del sistema de gestión hospitalaria a partir de las fichas: primero se escribieron y validaron las especificaciones y después se generaron las vistas. Sustituye a la v1.0 del 2026-12-01. Las fichas siguen el formato de especificación de caso de uso del equipo (nombre, actor, descripción, precondición, flujo básico con columnas Actor y Sistema, flujos alternos y postcondición) ampliado con disparador, reglas y evidencia. Las fuentes draw.io editables están en `espanol/diagramas/casos-de-uso-es/casos-de-uso-completo-es.xml` (una página por vista); estas tablas prevalecen sobre el XML. La versión en inglés de este documento queda pendiente.

## 1. Diagnóstico del modelo anterior

| Hallazgo | Estado | Evidencia | Resolución |
| --- | --- | --- | --- |
| Exceso de detalle en una sola figura | Confirmado | El diagrama anterior tenía 65 casos, 8 actores y 12 relaciones en una sola página; las asociaciones de Paciente y Recepcionista cruzaban otras líneas. | Vista general con los objetivos principales y seis vistas por área, más una vista del ciclo de la cita que cruza áreas. Un caso conserva su ID en todas las vistas. |
| Contradicción en CU-04 «Verificar acceso desde la red del hospital» | Confirmado | CU-04 estaba asociado a Usuario, que especializa Paciente. D-41: «Patient-facing functions stay reachable from the Internet»; la restricción es del personal (D-03; D-09; D-122). En el código la verifica el servidor (requireHospitalNetwork) solo en las rutas de personal. | CU-04 deja de ser caso de uso y pasa a la restricción R-RED, documentada como precondición y alternativa *a en cada ficha del personal. Usuario conserva solo Iniciar y Cerrar sesión. |
| Mezcla de objetivos, pantallas y comprobaciones internas | Confirmado | CU-05, CU-28, CU-46 y CU-55 eran pantallas de inicio; CU-39, CU-40, CU-43, CU-47, CU-49, CU-51 y CU-52 eran pasos sin resultado propio; CU-21 y CU-24 partían un objetivo. | Pantallas eliminadas; pasos llevados a los flujos de su caso; casos renombrados con verbo y objeto según su resultado. Se conservan las consultas que entregan información útil (CU-11, CU-14, CU-18, CU-19, CU-41, CU-54, CU-60). |
| «extend» que describían navegación | Confirmado | Pagar (CU-10), cancelar (CU-13) y ver receta (CU-12) se modelaban como «extend» de Consultar mis citas porque su botón está en el detalle. Cada uno tiene disparador, precondición y resultado propios. | Se asocian directo al Paciente. Solo se sostiene una extensión: Pagar la cita en línea extiende Agendar cita en el punto «Comprobante» (paso 7) cuando el paciente decide pagar en ese momento; Agendar cita logra su objetivo sin pagar. Ninguna «include» se sostuvo: eran pasos o variantes del mismo flujo, que ahora están en las fichas. |
| Actor «Reloj del sistema» sin frontera justificada | Confirmado | No hay servicio externo: el propio sistema compara la hora con los plazos. El código de la 2da entrega aplica el vencimiento de pago dentro de usp_agendar_cita (usp_vencer_citas), no con un temporizador; RT-02 a RT-04 aún no están implementadas. | Se elimina el actor; las cuatro reglas quedan como eventos temporales RT-01 a RT-04 con condición y efecto, citadas en las fichas que afectan. |

## 2. Actores

| Actor | Descripción |
| --- | --- |
| Visitante | Persona sin sesión en el sitio público. |
| Usuario | Actor abstracto: toda persona con cuenta (Paciente, Médico, Recepcionista, Cajero, Administrador). Solo participa en Iniciar y Cerrar sesión, que tienen sentido para los cinco roles. |
| Paciente | Paciente con cuenta; también actúa como tutor de sus menores vinculados (D-34; D-67). Desde cualquier red. |
| Médico | Todas sus funciones solo en sitio, desde la red del hospital (D-41; D-122). |
| Recepcionista | Registra personas, llegadas y compras de servicios; nunca cobra ni ve contenido clínico (D-35). Solo desde la red del hospital. |
| Cajero | Vende medicamentos y cobra las compras de servicios que registra recepción; nunca consultas (D-04; D-119). Solo desde la red del hospital. |
| Administrador | Mantiene cuentas de recepción y catálogos y lee los datos del hospital (D-47; D-42). Solo desde la red del hospital. |

El «Reloj del sistema» ya no es actor: el tiempo lo controla el propio sistema y sus efectos son las reglas temporales de la sección 5.

## 3. Restricción de acceso

| ID | Restricción | A quién aplica | Quién la verifica y cómo | Fuente |
| --- | --- | --- | --- | --- |
| R-RED | Acceso solo desde la red del hospital | Todas las funciones de Médico, Recepcionista, Cajero y Administrador, incluido su inicio de sesión. Nunca las del Paciente ni del Visitante, que responden desde Internet con autenticación. | La verifica el servidor de la aplicación antes de leer datos (middleware requireHospitalNetwork en app/server/network.ts, aplicado a todas las rutas de personal en app/server/routes/staff.ts; lista HOSPITAL_NETWORK_CIDRS, cerrada si está vacía). Una VPN remota no cuenta como presencia. | D-03; D-09; D-41; D-122 |

## 4. Catálogo

| ID | Caso de uso | Área | Actor principal | Resultado esperado |
| --- | --- | --- | --- | --- |
| CU-01 | Crear cuenta de paciente | Acceso al sistema | Visitante | El visitante obtiene una cuenta de paciente adulto con la que puede iniciar sesión. |
| CU-02 | Iniciar sesión | Acceso al sistema | Usuario | El usuario obtiene una sesión activa con los permisos de su rol. |
| CU-03 | Cerrar sesión | Acceso al sistema | Usuario | La sesión del usuario termina y ya no puede usarse. |
| CU-06 | Actualizar mis datos | Portal del paciente | Paciente | El paciente deja actualizados su teléfono, género, correo de acceso o contraseña. |
| CU-07 | Agregar o vincular un menor | Portal del paciente | Paciente | El tutor queda vinculado a un menor y puede agendar y consultar por él. |
| CU-08 | Desvincular a un menor | Portal del paciente | Paciente | El tutor deja de administrar al menor. |
| CU-09 | Agendar cita | Portal del paciente | Paciente | El paciente obtiene una cita con folio para sí o para un menor vinculado, con el horario reservado y la línea de captura para pagarla. |
| CU-10 | Pagar la cita en línea | Portal del paciente | Paciente | La cita queda pagada y confirmada. |
| CU-11 | Consultar mis citas | Portal del paciente | Paciente | El paciente sabe el estado, fecha, médico y lugar de sus citas y de las de sus menores. |
| CU-12 | Descargar la receta | Portal del paciente | Paciente | El paciente obtiene el PDF de su receta emitida. |
| CU-13 | Cancelar una cita | Portal del paciente | Paciente | La cita queda cancelada y, si corresponde, se genera el reembolso según la anticipación. |
| CU-14 | Consultar mis reembolsos | Portal del paciente | Paciente | El paciente sabe el monto y el estado de cada reembolso. |
| CU-15 | Elegir seguimiento o reembolso de una consulta incompleta | Portal del paciente | Paciente | El paciente deja registrada su elección: una cita de seguimiento sin costo o el reembolso del 100%. |
| CU-16 | Agendar cita sin costo | Portal del paciente | Paciente | El paciente obtiene la cita de seguimiento sin costo de una consulta incompleta, ya confirmada. |
| CU-17 | Comprar servicios en línea | Portal del paciente | Paciente | El paciente obtiene servicios pagados con fecha y hora en el laboratorio correspondiente. |
| CU-18 | Consultar mis servicios y resultados | Portal del paciente | Paciente | El paciente conoce el estado de sus servicios y descarga los resultados generados. |
| CU-19 | Consultar la agenda | Atención médica | Médico | El médico sabe qué consultas tiene pendientes hoy y en la semana, cuáles tienen llegada y cuáles debe cerrar. |
| CU-20 | Atender la consulta y emitir la receta | Atención médica | Médico | La consulta queda cerrada con una receta definitiva emitida y la cita atendida. |
| CU-22 | Declarar la consulta incompleta | Atención médica | Médico | La consulta que no pudo completarse queda incompleta y el paciente recibe un caso para elegir seguimiento o reembolso. |
| CU-23 | Consultar el expediente del paciente | Atención médica | Médico | El médico conoce los antecedentes, alergias, padecimientos, recetas y resultados del paciente. |
| CU-25 | Consultar recetas emitidas | Atención médica | Médico | El médico revisa las recetas que emitió. |
| CU-26 | Solicitar la cancelación de una cita | Atención médica | Médico | Queda registrada una solicitud de cancelación que recepción resolverá antes del inicio. |
| CU-27 | Actualizar mi perfil | Atención médica | Médico | El médico deja actualizados su correo y teléfono de contacto o su contraseña. |
| CU-29 | Registrar un paciente | Recepción | Recepcionista | La persona queda registrada como paciente (adulto o menor con su tutor). |
| CU-30 | Consultar el expediente administrativo | Recepción | Recepcionista | La recepcionista obtiene los datos administrativos de un paciente, sin contenido clínico. |
| CU-31 | Agendar cita a nombre del paciente | Recepción | Recepcionista | El paciente presente obtiene una cita agendada por recepción, pendiente de pago en línea. |
| CU-32 | Desactivar o reactivar a un paciente | Recepción | Recepcionista | El paciente queda inactivo (sin poder agendar) o vuelve a estar activo. |
| CU-33 | Registrar personal | Recepción | Recepcionista | Queda registrado un médico, recepcionista, cajero o técnico con su identificador institucional. |
| CU-34 | Corregir la ficha y la jornada del médico | Recepción | Recepcionista | Los datos sensibles y la jornada del médico quedan corregidos hacia adelante. |
| CU-35 | Desactivar o reactivar personal | Recepción | Recepcionista | El médico, cajero o técnico queda inactivo o vuelve a estar activo. |
| CU-36 | Resolver una solicitud de cancelación del médico | Recepción | Recepcionista | La solicitud queda aprobada (cita cancelada con reembolso del 100%) o rechazada, antes del inicio. |
| CU-37 | Cancelar una cita a nombre del paciente | Recepción | Recepcionista | La cita del paciente presente queda cancelada con el reembolso que marque la política. |
| CU-38 | Registrar la llegada | Recepción | Recepcionista | La llegada del paciente o cliente queda registrada para que la consulta o el servicio pueda realizarse. |
| CU-41 | Consultar el detalle de una cita o servicio | Recepción | Recepcionista | La recepcionista conoce los datos administrativos y el historial de estados de una cita o servicio. |
| CU-42 | Registrar la compra de servicios | Recepción | Recepcionista | Queda registrada una compra de servicios con fecha y hora, lista para que caja la cobre. |
| CU-44 | Declarar incompleta una consulta en curso | Recepción | Recepcionista | Una consulta en curso que el médico no puede declarar queda incompleta con motivo administrativo. |
| CU-45 | Agendar cita sin costo a nombre del paciente | Recepción | Recepcionista | El paciente presente obtiene su cita de seguimiento sin costo agendada por recepción. |
| CU-48 | Vender medicamentos | Caja | Cajero | El comprador recibe los medicamentos, la venta queda cobrada y las existencias descontadas. |
| CU-50 | Cobrar la compra de servicios | Caja | Cajero | La compra de servicios registrada por recepción queda pagada y el servicio habilitado para realizarse. |
| CU-53 | Consultar y reimprimir tickets | Caja | Cajero | El cajero obtiene la copia de un ticket emitido. |
| CU-54 | Consultar existencias | Caja | Cajero | El cajero sabe cuántas piezas hay de cada medicamento. |
| CU-56 | Administrar cuentas de recepción | Administración | Administrador | Una cuenta de recepcionista queda creada, desactivada o reactivada. |
| CU-57 | Administrar especialidades, precios y consultorios | Administración | Administrador | El catálogo de especialidades y consultorios queda actualizado para las reservas nuevas. |
| CU-58 | Administrar medicamentos y existencias | Administración | Administrador | El catálogo de medicamentos y sus existencias quedan actualizados. |
| CU-59 | Administrar el catálogo de servicios | Administración | Administrador | El catálogo de servicios queda actualizado. |
| CU-60 | Consultar bitácoras | Administración | Administrador | El administrador conoce quién hizo qué y cuándo. |
| CU-61 | Consultar expedientes del hospital | Administración | Administrador | El administrador consulta los datos del hospital, salvo consultas en curso o incompletas. |

## 5. Reglas temporales

Las aplica el propio sistema al cumplirse la condición; no hay actor externo. Cada una se cita en las fichas que afecta.

| ID | Antes | Evento | Condición | Efecto | Evidencia |
| --- | --- | --- | --- | --- | --- |
| RT-01 | CU-62 | Vencimiento del plazo de pago | Pasan 8 horas desde que se agendó una cita en estado 1 sin pago. | La cita pasa a estado 3 «Cancelada por falta de pago», la línea de captura a vencida, el horario se libera y se registra en la bitácora con actor «system». | Documento: RN-06 dice que vence a las 8 horas. Código (2da entrega): usp_vencer_citas no tiene reloj propio; se ejecuta al agendar (usp_agendar_cita) para el médico, paciente y consultorio afectados, así que el efecto se aplica en la siguiente reserva que los toca. Las vistas filtran por fecha_limite_pago, por eso un horario vencido ya no se muestra ocupado. |
| RT-02 | CU-63 | «No acudió» a los 15 minutos | Pasan 15 minutos del inicio de una cita en estado 2 sin llegada registrada ni consulta iniciada (o de un servicio sin llegada). | La cita pasa a estado 7 «No acudió» sin reembolso; el servicio queda «No acudió» sin resultado. | D-83; D-131. No implementado aún en el código. |
| RT-03 | CU-64 | Fin de la ventana clínica de 24 horas | Pasan 24 horas del inicio de una consulta aún en curso y sin declarar. | La receta pasa a incompleta, la cita a estado 8 y se abre el caso de consulta incompleta con el motivo «no se cerró dentro de la ventana». | D-57; D-81. No implementado aún. |
| RT-04 | CU-65 | Fin de la hora del servicio | Termina la hora de un servicio con llegada registrada. | El servicio pasa a «Realizado» y se genera su resultado simulado (reporte y gráfica). | D-48; D-83. No implementado aún. |

## 6. Relaciones entre casos de uso

| Tipo | De | A | Punto de extensión | Condición |
| --- | --- | --- | --- | --- |
| «extend» | CU-10 | CU-09 | Comprobante (paso 7) | el paciente elige pagar ahora |

No hay relaciones «include»: los comportamientos compartidos eran pasos del mismo flujo y están en las fichas. La generalización Usuario ← Paciente, Médico, Recepcionista, Cajero, Administrador solo hereda CU-02 y CU-03.

## 7. Fichas

### Acceso al sistema

#### CU-01 Crear cuenta de paciente

| Campo | Contenido |
| --- | --- |
| Objetivo | El visitante obtiene una cuenta de paciente adulto con la que puede iniciar sesión. |
| Actores | Visitante |
| Disparador | El visitante elige «Crear cuenta» en el sitio público. |
| Precondiciones | El visitante no tiene sesión iniciada. |
| Pantallas | UI-C02 Crear cuenta de paciente |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Elige «Crear cuenta». | Muestra el formulario: CURP, nombre, fecha de nacimiento, género, teléfono, correo, contraseña y datos de salud opcionales. |
| 2 | Captura los datos y envía. | Valida formato, que la CURP y el correo no pertenezcan a otra cuenta y que la persona sea mayor de edad. |
| 3 | — | Crea el paciente, su expediente y la cuenta con la contraseña guardada como hash, y registra el evento de cuenta. |
| 4 | — | Confirma la creación y lleva a Iniciar sesión. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| 2a | La CURP o el correo ya existen | Muestra «Ya existe una cuenta con este correo» o el aviso de CURP registrada | Vuelve al paso 2 |
| 2b | La persona es menor de edad | Indica que un menor lo registra su tutor (CU-07) o recepción (CU-29) | Termina sin cambios |
| 2c | Datos incompletos o con formato inválido | Marca los campos | Vuelve al paso 2 |

Postcondiciones: Existe un paciente adulto activo con expediente y una cuenta de rol Paciente. Queda registrado el evento de creación de cuenta.

Reglas y evidencia: RF-02; D-60 (CURP única); D-64; RNF-06 (hash); D-124 (recepción también registra adultos).

#### CU-02 Iniciar sesión

| Campo | Contenido |
| --- | --- |
| Objetivo | El usuario obtiene una sesión activa con los permisos de su rol. |
| Actores | Usuario |
| Disparador | El usuario elige «Iniciar sesión». |
| Precondiciones | El usuario tiene una cuenta activa. |
| Pantallas | UI-C01 Iniciar sesión |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Captura su identificador (correo del paciente o usuario institucional del personal) y contraseña. | Valida las credenciales contra el hash guardado. |
| 2 | — | Identifica el rol de la cuenta; si es personal, comprueba que la solicitud venga de la red del hospital (R-RED). |
| 3 | — | Crea la sesión, registra el evento y muestra la pantalla inicial del rol. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| 1a | Credenciales incorrectas | Muestra un mensaje genérico sin decir qué dato falló y registra el intento | Vuelve al paso 1 |
| 1b | Cuenta desactivada | Rechaza el acceso con un mensaje genérico | Termina sin sesión |
| 2a | Cuenta de personal fuera de la red del hospital | Rechaza con «Disponible solo desde la red del hospital» | Termina sin sesión |

Postcondiciones: Existe una sesión activa asociada a la cuenta y su rol. Queda registrado el inicio de sesión o el intento fallido.

Reglas y evidencia: RF-01; D-27 (identificadores); D-41 (red); D-65. Los casos de negocio no incluyen este caso: tener sesión es su precondición.

#### CU-03 Cerrar sesión

| Campo | Contenido |
| --- | --- |
| Objetivo | La sesión del usuario termina y ya no puede usarse. |
| Actores | Usuario |
| Disparador | El usuario elige «Cerrar sesión» en la cabecera. |
| Precondiciones | Hay una sesión activa. |
| Pantallas | Cabecera de todas las pantallas |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Elige «Cerrar sesión». | Invalida la sesión en el servidor y registra el evento. |
| 2 | — | Muestra la pantalla de inicio de sesión. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| 1a | La sesión ya había expirado | Muestra la pantalla de inicio de sesión | Termina |

Postcondiciones: La sesión queda invalidada en el servidor.

Reglas y evidencia: D-65.

### Portal del paciente

#### CU-06 Actualizar mis datos

| Campo | Contenido |
| --- | --- |
| Objetivo | El paciente deja actualizados su teléfono, género, correo de acceso o contraseña. |
| Actores | Paciente |
| Disparador | El paciente abre «Mis datos». |
| Precondiciones | Sesión de paciente iniciada. |
| Pantallas | UI-P02 Mis datos |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Abre «Mis datos». | Muestra sus datos; nombre, fecha de nacimiento y CURP en solo lectura. |
| 2 | Edita teléfono o género, o en «Correo y contraseña» captura su contraseña actual con el correo nuevo o la contraseña nueva y su confirmación. | Valida los datos y la contraseña actual. |
| 3 | Confirma. | Guarda el cambio mediante procedimiento almacenado y registra el evento de cuenta. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| 2a | Contraseña actual incorrecta | Rechaza el cambio | Vuelve al paso 2 |
| 2b | El correo nuevo ya pertenece a otra cuenta | Muestra «Ya existe una cuenta con este correo» | Vuelve al paso 2 |
| 2c | Quiere corregir nombre, fecha de nacimiento o CURP | Indica que se corrigen en recepción | Termina sin cambios |

Postcondiciones: Los datos editables quedan actualizados; un correo nuevo pasa a ser su identificador de acceso. Queda el evento en la bitácora de cuenta.

Reglas y evidencia: D-63; D-64; RNF-06; D-51.

#### CU-07 Agregar o vincular un menor

| Campo | Contenido |
| --- | --- |
| Objetivo | El tutor queda vinculado a un menor y puede agendar y consultar por él. |
| Actores | Paciente |
| Disparador | El tutor elige «Agregar o vincular menor» en «Mis menores». |
| Precondiciones | Sesión de paciente iniciada. |
| Pantallas | UI-P12 Mis menores |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Captura la CURP del menor. | Busca la CURP entre los pacientes. |
| 2 | Captura nombre, fecha de nacimiento, género, parentesco y datos de salud opcionales. | Valida que la persona sea menor de 18 años. |
| 3 | Confirma. | Crea el paciente menor (si no existía) y el vínculo con el tutor; lo muestra en «Mis menores». |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| 1a | La CURP ya está vinculada a otro tutor | Muestra «Este menor ya está vinculado a otro tutor» | Termina sin cambios |
| 1b | La CURP es de un menor que este tutor desvinculó antes | Vuelve a crear el vínculo sin pedir de nuevo los datos | Continúa en el paso 3 |
| 2a | La persona es mayor de edad | Rechaza el registro | Termina sin cambios |

Postcondiciones: El menor tiene exactamente un tutor activo, que es este paciente.

Reglas y evidencia: D-34; D-60; D-67.

#### CU-08 Desvincular a un menor

| Campo | Contenido |
| --- | --- |
| Objetivo | El tutor deja de administrar al menor. |
| Actores | Paciente |
| Disparador | El tutor elige «Desvincular» en la información del menor. |
| Precondiciones | Sesión de paciente iniciada. El menor está vinculado a este tutor. |
| Pantallas | UI-P12 Información del menor |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Elige «Desvincular». | Pide confirmación explicando que perderá el acceso. |
| 2 | Confirma. | Termina el vínculo y lo registra. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| 1a | El tutor cancela | No cambia nada | Termina |

Postcondiciones: El vínculo queda terminado; el expediente del menor se conserva. Solo este tutor podrá volver a vincularlo (CU-07, 1b).

Reglas y evidencia: D-133 (solo el tutor desvincula); D-67.

#### CU-09 Agendar cita

| Campo | Contenido |
| --- | --- |
| Objetivo | El paciente obtiene una cita con folio para sí o para un menor vinculado, con el horario reservado y la línea de captura para pagarla. |
| Actores | Paciente |
| Disparador | El paciente elige «Agendar cita». |
| Precondiciones | Sesión de paciente iniciada. |
| Pantallas | UI-P03 Persona, médico y horario; UI-P03 Revisión; UI-P04 Comprobante |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Elige para quién es la cita (él o un menor vinculado). | Lista las especialidades permitidas por la edad de esa persona (usp_listar_especialidades). |
| 2 | Elige la especialidad. | Lista los médicos activos de la especialidad que pueden atender a esa persona. |
| 3 | Elige médico y fecha. | Muestra los horarios libres del médico entre 48 horas y 3 meses (usp_horarios_doctor). |
| 4 | Elige un horario. | Muestra la revisión: persona, médico, consultorio, fecha y hora, precio y política de cancelación. |
| 5 | Confirma. | Vuelve a validar todas las reglas dentro de una transacción con candado y reserva el horario (usp_agendar_cita). |
| 6 | — | Crea la cita en estado 1 «Agendada pendiente de pago» con folio, precio congelado, línea de captura y plazo de pago de 8 horas, y registra el estado en la bitácora. |
| 7 | — | Muestra el comprobante con el folio, la línea de captura y el plazo. Punto de extensión «Comprobante»: si el paciente elige pagar ahora, se ejecuta CU-10. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| 1a | El menor cumplió 18 años | Muestra el aviso de crear su propia cuenta | Termina sin cambios |
| 3a | El médico no tiene horarios libres en el periodo | Lo indica y sugiere otra fecha u otro médico | Vuelve al paso 3 |
| 5a | Otro usuario ocupó el horario antes de confirmar (51001) | Muestra «El horario ya está ocupado» y actualiza los horarios | Vuelve al paso 3 |
| 5b | Ya hay una cita pendiente con el mismo médico (51005) | Muestra el folio de esa cita | Termina sin cambios |
| 5c | El horario quedó a menos de 48 horas, a más de 3 meses o en el pasado (51003/51004) | Lo indica | Vuelve al paso 3 |
| 5d | Fuera de la jornada del médico (51002) o regla de edad (51006) | Lo indica | Vuelve al paso 2 |
| 5e | El paciente o el médico quedaron inactivos (51007/51008) | Lo indica | Termina sin cambios |
| 5f | La agenda está bloqueada por otra reserva (51010) | Pide intentar de nuevo | Vuelve al paso 5 |

Postcondiciones: La cita existe en estado 1 y su horario ya no se ofrece a nadie más: se considera agendada desde la confirmación, aunque no esté pagada. Si se paga dentro de 8 horas pasa a estado 2 (CU-10); si no, RT-01 la cancela por falta de pago y libera el horario. En una excepción no se crea nada.

Reglas y evidencia: RF-05; RN-01; RN-06; D-69 (edad); D-74; D-24 (8 h); código: espanol/DB/005_procedimientos.sql (usp_agendar_cita, errores 51001–51010), app/server/routes/appointments.ts.

#### CU-10 Pagar la cita en línea

| Campo | Contenido |
| --- | --- |
| Objetivo | La cita queda pagada y confirmada. |
| Actores | Paciente |
| Disparador | El paciente elige «Pagar» en el comprobante o en el detalle de una cita pendiente de pago. |
| Precondiciones | Sesión de paciente iniciada. La cita está en estado 1 y su plazo de 8 horas no ha vencido. |
| Pantallas | UI-P04 Comprobante y pago; UI-P05 Detalle de cita |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Elige «Pagar». | Muestra el monto y la línea de captura. |
| 2 | Confirma el pago simulado. | Valida que la cita siga en estado 1 y dentro del plazo. |
| 3 | — | Registra el pago en línea, marca la línea de captura como pagada, pasa la cita a estado 2 «Pagada pendiente por atender» y lo registra en la bitácora. |
| 4 | — | Muestra la confirmación con el folio. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| 2a | El plazo venció o la cita ya no está pendiente | Indica que la cita fue cancelada por falta de pago | Termina sin pago |
| 2b | El pago simulado falla | Lo indica; la cita sigue en estado 1 | Vuelve al paso 1 |

Postcondiciones: La cita queda en estado 2 con su pago registrado. En una excepción no se registra pago.

Reglas y evidencia: RN-06; D-04 (solo en línea, nunca en caja); D-38 (simulado). Tiene inicio y resultado propios, por eso se asocia directo al Paciente (para pagar después desde Mis citas); además extiende CU-09 en el punto «Comprobante» (paso 7) cuando el paciente paga en ese momento.

#### CU-11 Consultar mis citas

| Campo | Contenido |
| --- | --- |
| Objetivo | El paciente sabe el estado, fecha, médico y lugar de sus citas y de las de sus menores. |
| Actores | Paciente |
| Disparador | El paciente abre «Mis citas». |
| Precondiciones | Sesión de paciente iniciada. |
| Pantallas | UI-P05 Citas y detalle |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Abre «Mis citas» y filtra por persona o periodo. | Lista las citas con folio, fecha, médico, consultorio y estado (vw_citas_paciente). |
| 2 | Abre una cita. | Muestra su detalle y las acciones que su estado permite. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| 1a | No tiene citas | Muestra el estado vacío con «Agendar cita» | Termina |

Postcondiciones: No cambia nada; el paciente obtuvo la información.

Reglas y evidencia: UI-P05; vista vw_citas_paciente. Las acciones del detalle (pagar, cancelar, ver receta) son casos propios: su botón aquí es navegación, no «extend».

#### CU-12 Descargar la receta

| Campo | Contenido |
| --- | --- |
| Objetivo | El paciente obtiene el PDF de su receta emitida. |
| Actores | Paciente |
| Disparador | El paciente elige «Ver receta» en una cita atendida. |
| Precondiciones | Sesión de paciente iniciada. La cita está en estado 6 «Atendida» y su receta fue emitida. |
| Pantallas | UI-P05 Receta emitida |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Elige «Ver receta». | Comprueba que la receta sea del paciente o de un menor vinculado y muestra la receta congelada al cierre. |
| 2 | Elige «Descargar PDF». | Genera el PDF desde la receta emitida. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| 1a | El tutor ya no tiene acceso al menor | Rechaza la consulta | Termina |

Postcondiciones: El paciente tiene la receta en PDF; la receta no cambia.

Reglas y evidencia: D-52; D-76 (sin correo); D-120 (receta definitiva).

#### CU-13 Cancelar una cita

| Campo | Contenido |
| --- | --- |
| Objetivo | La cita queda cancelada y, si corresponde, se genera el reembolso según la anticipación. |
| Actores | Paciente |
| Disparador | El paciente elige «Cancelar» en el detalle de una cita. |
| Precondiciones | Sesión de paciente iniciada. La cita está en estado 1 o 2 y no ha empezado. |
| Pantallas | UI-P06 Confirmar cancelación |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Elige «Cancelar». | Calcula la anticipación t hasta el inicio y el porcentaje: 100% si t ≥ 48 h, 50% si 24 h ≤ t < 48 h, 0% si t < 24 h (fn_porcentaje_reembolso). |
| 2 | Confirma con el porcentaje a la vista. | Pasa la cita a estado 4 «Cancelada por el paciente», libera el horario y registra la bitácora. |
| 3 | — | Si la cita estaba pagada y el porcentaje es mayor que 0, crea la solicitud de reembolso en línea. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| 1a | La cita ya empezó (t ≤ 0) | Rechaza la cancelación | Termina sin cambios |
| 2a | El paciente no confirma | No cambia nada | Termina |
| 3a | La cita estaba en estado 1 (sin pago) | Cancela sin reembolso y anula la línea de captura | Termina |

Postcondiciones: La cita queda en estado 4 y su horario libre. Si aplica, existe un reembolso del porcentaje calculado que el paciente sigue en CU-14.

Reglas y evidencia: RN-07; D-75; D-04 (reembolso en línea, nunca en caja); función fn_porcentaje_reembolso. Caso propio asociado al paciente, no «extend» de Consultar mis citas.

#### CU-14 Consultar mis reembolsos

| Campo | Contenido |
| --- | --- |
| Objetivo | El paciente sabe el monto y el estado de cada reembolso. |
| Actores | Paciente |
| Disparador | El paciente abre «Reembolsos». |
| Precondiciones | Sesión de paciente iniciada. |
| Pantallas | UI-P08 Seguimiento de reembolsos |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Abre «Reembolsos». | Lista sus reembolsos con cita, monto, origen y estado de procesamiento. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| 1a | No tiene reembolsos | Muestra el estado vacío | Termina |

Postcondiciones: No cambia nada.

Reglas y evidencia: UI-P08; D-38; D-79.

#### CU-15 Elegir seguimiento o reembolso de una consulta incompleta

| Campo | Contenido |
| --- | --- |
| Objetivo | El paciente deja registrada su elección: una cita de seguimiento sin costo o el reembolso del 100%. |
| Actores | Paciente |
| Disparador | El paciente abre el caso de consulta incompleta de una cita en estado 8. |
| Precondiciones | Sesión de paciente iniciada. La cita está en estado 8 «Atención incompleta» con su caso abierto. |
| Pantallas | UI-P13 Consulta incompleta |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Abre el caso. | Muestra el motivo registrado y las dos opciones; la de seguimiento solo dentro de 48 horas desde que se abrió el caso. |
| 2 | Elige «Solicitar reembolso». | Crea de inmediato el reembolso del 100% del pago de la cita original y cierra el caso. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| 2a | Elige «Agendar seguimiento» | Continúa en CU-16 con la persona y la especialidad fijas | Termina este caso |
| 1a | Pasaron 48 horas | Deshabilita el seguimiento; solo queda el reembolso, sin plazo | Continúa en el paso 2 |

Postcondiciones: La elección es definitiva: el caso queda cerrado con un reembolso o con una cita de seguimiento.

Reglas y evidencia: D-57; D-79; D-80; D-81; D-82.

#### CU-16 Agendar cita sin costo

| Campo | Contenido |
| --- | --- |
| Objetivo | El paciente obtiene la cita de seguimiento sin costo de una consulta incompleta, ya confirmada. |
| Actores | Paciente |
| Disparador | El paciente elige «Agendar seguimiento» en el caso (CU-15). |
| Precondiciones | Sesión de paciente iniciada. Existe un caso de consulta incompleta abierto hace menos de 48 horas. |
| Pantallas | UI-P13 Consulta incompleta; UI-P03 |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Revisa la persona y la especialidad, fijas, y el médico original preseleccionado. | Muestra los horarios libres con las reglas normales de agenda. |
| 2 | Cambia el médico si quiere (misma especialidad) y elige un horario. | Muestra la revisión sin precio. |
| 3 | Confirma. | Crea la cita directamente en estado 2, sin línea de captura, vinculada a la cita original y al caso, y cierra el caso. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| 3a | Horario ocupado al confirmar | Lo indica | Vuelve al paso 1 |
| 3b | Pasaron las 48 horas | Rechaza; solo queda el reembolso | Termina sin cambios |

Postcondiciones: La cita de seguimiento existe en estado 2 sin cobro; el caso queda cerrado.

Reglas y evidencia: D-80; D-82; RN-01. Variante sin cobro de CU-09; tiene precondición y resultado distintos.

#### CU-17 Comprar servicios en línea

| Campo | Contenido |
| --- | --- |
| Objetivo | El paciente obtiene servicios pagados con fecha y hora en el laboratorio correspondiente. |
| Actores | Paciente |
| Disparador | El paciente elige «Comprar servicios». |
| Precondiciones | Sesión de paciente iniciada. |
| Pantallas | UI-P10 Persona y servicios; Fecha y horario; Revisión y pago; Comprobante |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Elige la persona y los servicios. | Muestra los servicios activos con su precio y laboratorio. |
| 2 | Elige fecha y hora. | Ofrece horarios desde el siguiente espacio de 30 minutos hasta 3 meses. |
| 3 | Revisa y paga en el mismo paso (simulado). | Valida, registra el pago y crea la reserva con sus servicios en «Por realizar». |
| 4 | — | Muestra el comprobante de compra. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| 3a | El pago falla | Lo indica | Termina sin crear nada |
| 1a | El menor cumplió 18 años | Muestra el aviso de crear su cuenta | Termina sin cambios |

Postcondiciones: Existe la reserva pagada; no hay estado pendiente de pago ni vencimiento. Si falla el pago no se crea nada.

Reglas y evidencia: D-83; RF-21; D-78 (no cancelables).

#### CU-18 Consultar mis servicios y resultados

| Campo | Contenido |
| --- | --- |
| Objetivo | El paciente conoce el estado de sus servicios y descarga los resultados generados. |
| Actores | Paciente |
| Disparador | El paciente abre «Servicios». |
| Precondiciones | Sesión de paciente iniciada. |
| Pantallas | UI-P11 Servicios |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Abre «Servicios». | Lista sus servicios con fecha, laboratorio y estado. |
| 2 | Abre un servicio realizado. | Muestra el resultado (reporte y gráfica) y permite descargar el PDF. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| 2a | El servicio no se ha realizado | Muestra solo su estado | Termina |

Postcondiciones: No cambia nada.

Reglas y evidencia: D-48; D-83.

### Atención médica

#### CU-19 Consultar la agenda

| Campo | Contenido |
| --- | --- |
| Objetivo | El médico sabe qué consultas tiene pendientes hoy y en la semana, cuáles tienen llegada y cuáles debe cerrar. |
| Actores | Médico |
| Disparador | El médico abre «Agenda». |
| Precondiciones | Sesión de médico iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. |
| Pantallas | UI-D01 Agenda; UI-D02 Consultas |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Abre «Agenda» (día o semana). | Lista sus consultas pendientes: por llegar, con llegada registrada, en curso y por cerrar, resaltando la siguiente con llegada (vw_agenda_doctor). |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |
| 1a | No tiene consultas | Muestra el estado vacío | Termina |

Postcondiciones: No cambia nada.

Reglas y evidencia: D-122; vista vw_agenda_doctor.

#### CU-20 Atender la consulta y emitir la receta

| Campo | Contenido |
| --- | --- |
| Objetivo | La consulta queda cerrada con una receta definitiva emitida y la cita atendida. |
| Actores | Médico |
| Disparador | El médico elige «Iniciar consulta» en una cita con llegada registrada. |
| Precondiciones | Sesión de médico iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. La cita está en estado 2, con llegada registrada, y es del médico. |
| Pantallas | UI-D02 Consulta; UI-D04 Receta |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Elige «Iniciar consulta». | Crea la receta en curso y muestra el expediente del paciente y los resultados pertinentes. |
| 2 | Captura mediciones, hallazgos, diagnóstico, tratamiento, medicamentos y servicios indicados. | Autoguarda en el servidor con control de revisión y muestra guardando, guardado o error. |
| 3 | Elige «Cerrar consulta». | Comprueba que no haya guardados pendientes ni fallidos y valida los campos obligatorios. |
| 4 | Confirma. | En una transacción emite la receta con folio y datos congelados, pasa la cita a estado 6 «Atendida» y registra la bitácora. |
| 5 | — | Muestra la receta emitida. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |
| 2a | Otra pestaña guardó una versión más nueva | Avisa el conflicto de revisión sin sobrescribir | Vuelve al paso 2 |
| 2b | El médico sale sin cerrar | La consulta queda en curso en «Por cerrar» hasta 24 horas después del inicio (RT-03) | Termina; se reanuda en el paso 2 |
| 3a | Hay un guardado pendiente o fallido, o faltan campos | Bloquea el cierre y lo indica | Vuelve al paso 2 |
| 2c | La consulta no puede completarse | Continúa en CU-22 | Termina este caso |

Postcondiciones: La receta queda emitida y es definitiva; la cita en estado 6. Mientras no se cierre, nada se emite ni se muestra al paciente.

Reglas y evidencia: D-30; D-55; RN-45; D-120; D-57. El expediente se muestra en el paso 1 como parte del flujo; consultarlo por separado es CU-23.

#### CU-22 Declarar la consulta incompleta

| Campo | Contenido |
| --- | --- |
| Objetivo | La consulta que no pudo completarse queda incompleta y el paciente recibe un caso para elegir seguimiento o reembolso. |
| Actores | Médico |
| Disparador | El médico elige «Declarar incompleta» en una consulta en curso. |
| Precondiciones | Sesión de médico iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. La consulta está en curso y dentro de la ventana de 24 horas. |
| Pantallas | UI-D02 Consulta |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Elige «Declarar incompleta» y escribe el motivo. | Pide confirmación. |
| 2 | Confirma. | Pasa la receta a incompleta sin emitirla, la cita a estado 8 «Atención incompleta» y abre el caso de consulta incompleta con quién lo declaró y el motivo. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |
| 1a | Sin motivo | Lo exige | Vuelve al paso 1 |

Postcondiciones: Cita en estado 8, receta incompleta y caso abierto que el paciente resuelve en CU-15.

Reglas y evidencia: D-57; D-81; D-82.

#### CU-23 Consultar el expediente del paciente

| Campo | Contenido |
| --- | --- |
| Objetivo | El médico conoce los antecedentes, alergias, padecimientos, recetas y resultados del paciente. |
| Actores | Médico |
| Disparador | El médico abre el expediente de un paciente de su agenda. |
| Precondiciones | Sesión de médico iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. El paciente tiene o tuvo una cita con este médico. |
| Pantallas | UI-D03 Expediente |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Abre el expediente. | Muestra datos de salud, alergias, padecimientos, recetas emitidas y resultados de servicios. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |

Postcondiciones: No cambia nada.

Reglas y evidencia: D-24; D-120; D-33.

#### CU-25 Consultar recetas emitidas

| Campo | Contenido |
| --- | --- |
| Objetivo | El médico revisa las recetas que emitió. |
| Actores | Médico |
| Disparador | El médico abre «Recetas». |
| Precondiciones | Sesión de médico iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. |
| Pantallas | UI-D04 Recetas; Receta |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Abre «Recetas» y busca por paciente, folio o fecha. | Lista sus recetas emitidas. |
| 2 | Abre una. | Muestra la receta en solo lectura. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |

Postcondiciones: No cambia nada; la receta es definitiva.

Reglas y evidencia: D-120; D-122.

#### CU-26 Solicitar la cancelación de una cita

| Campo | Contenido |
| --- | --- |
| Objetivo | Queda registrada una solicitud de cancelación que recepción resolverá antes del inicio. |
| Actores | Médico (secundarios: Recepcionista) |
| Disparador | El médico elige «Solicitar cancelación» en una cita futura. |
| Precondiciones | Sesión de médico iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. La cita es del médico, está en estado 1 o 2 y no ha empezado. |
| Pantallas | UI-D06 Solicitudes de cancelación |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Elige la cita y escribe el motivo obligatorio. | Valida que la cita no haya empezado y no tenga otra solicitud. |
| 2 | Envía. | Registra la solicitud en estado «Pendiente» y la muestra a recepción (CU-36). |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |
| 1a | Sin motivo | Lo exige | Vuelve al paso 1 |
| 1b | Ya existe una solicitud para la cita | Lo indica | Termina |

Postcondiciones: Existe una solicitud pendiente; la cita no cambia hasta que recepción decida. El médico no puede retirarla.

Reglas y evidencia: RN-08; D-36; D-122; D-132 (ausencias).

#### CU-27 Actualizar mi perfil

| Campo | Contenido |
| --- | --- |
| Objetivo | El médico deja actualizados su correo y teléfono de contacto o su contraseña. |
| Actores | Médico |
| Disparador | El médico abre «Mi perfil». |
| Precondiciones | Sesión de médico iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. |
| Pantallas | UI-D05 Mi perfil |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Abre «Mi perfil». | Muestra sus datos; los sensibles en solo lectura. |
| 2 | Edita correo o teléfono, o cambia la contraseña con la actual, la nueva y su confirmación. | Valida y guarda mediante procedimiento almacenado; registra el evento. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |
| 2a | Contraseña actual incorrecta | Rechaza | Vuelve al paso 2 |

Postcondiciones: Contacto o contraseña actualizados; datos sensibles sin cambio.

Reglas y evidencia: D-121; D-64; RNF-06.

### Recepción

#### CU-29 Registrar un paciente

| Campo | Contenido |
| --- | --- |
| Objetivo | La persona queda registrada como paciente (adulto o menor con su tutor). |
| Actores | Recepcionista |
| Disparador | La recepcionista elige «Registrar paciente». |
| Precondiciones | Sesión de recepcionista iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. |
| Pantallas | UI-R03 Registrar paciente |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Captura la CURP. | Comprueba que no exista. |
| 2 | Captura los datos personales; para un menor, los del tutor y el parentesco. | Valida los datos. |
| 3 | Confirma. | Crea el paciente y su expediente (y el vínculo con el tutor si es menor). |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |
| 1a | La CURP ya existe | Muestra el registro existente | Termina sin cambios |

Postcondiciones: Existe el paciente activo con expediente.

Reglas y evidencia: D-35; D-67; D-124; D-60.

#### CU-30 Consultar el expediente administrativo

| Campo | Contenido |
| --- | --- |
| Objetivo | La recepcionista obtiene los datos administrativos de un paciente, sin contenido clínico. |
| Actores | Recepcionista |
| Disparador | La recepcionista busca a un paciente. |
| Precondiciones | Sesión de recepcionista iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. |
| Pantallas | UI-R03 Pacientes; Expediente administrativo |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Busca por nombre, CURP o folio. | Lista coincidencias. |
| 2 | Abre un paciente. | Muestra datos personales, tutor, citas y servicios; nunca recetas ni resultados. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |
| 1a | Sin coincidencias | Lo indica | Termina |

Postcondiciones: No cambia nada.

Reglas y evidencia: D-35; RN-14.

#### CU-31 Agendar cita a nombre del paciente

| Campo | Contenido |
| --- | --- |
| Objetivo | El paciente presente obtiene una cita agendada por recepción, pendiente de pago en línea. |
| Actores | Recepcionista |
| Disparador | La recepcionista elige «Agendar cita» en el expediente administrativo. |
| Precondiciones | Sesión de recepcionista iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. El paciente está registrado y activo. |
| Pantallas | UI-R03 Agendar cita |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Elige especialidad, médico, fecha y horario con el paciente. | Aplica las mismas validaciones que CU-09 pasos 1–5. |
| 2 | Confirma. | Crea la cita en estado 1 con línea de captura y plazo de 8 horas; la bitácora registra que la agendó recepción. |
| 3 | — | Muestra el comprobante para que el paciente pague en línea (CU-10). |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |
| 2a | Cualquier excepción de CU-09 (5a–5f) | Igual que en CU-09 | Igual que en CU-09 |

Postcondiciones: Igual que CU-09; recepción nunca cobra la cita.

Reglas y evidencia: D-124; RN-01; D-04; código: usp_agendar_cita con cuenta de recepción.

#### CU-32 Desactivar o reactivar a un paciente

| Campo | Contenido |
| --- | --- |
| Objetivo | El paciente queda inactivo (sin poder agendar) o vuelve a estar activo. |
| Actores | Recepcionista |
| Disparador | La recepcionista elige «Desactivar» o «Reactivar» en el expediente. |
| Precondiciones | Sesión de recepcionista iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. |
| Pantallas | UI-R03 Expediente administrativo |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Elige la acción y confirma. | Comprueba los candados: sin citas pendientes (1 o 2), sin servicios pendientes y sin ser tutor activo. |
| 2 | — | Cambia el estado y lo registra. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |
| 1a | Hay pendientes o es tutor activo | Rechaza con el motivo | Termina sin cambios |

Postcondiciones: El paciente queda inactivo o activo.

Reglas y evidencia: D-35; D-125; D-71.

#### CU-33 Registrar personal

| Campo | Contenido |
| --- | --- |
| Objetivo | Queda registrado un médico, recepcionista, cajero o técnico con su identificador institucional. |
| Actores | Recepcionista |
| Disparador | La recepcionista elige «Registrar personal». |
| Precondiciones | Sesión de recepcionista iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. |
| Pantallas | UI-R04 Personal; Registrar personal |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Elige el tipo y captura los datos (para médico: cédula, especialidad, «Atiende a menores» y jornada; para técnico: laboratorio). | Valida los datos. |
| 2 | Confirma. | Crea el registro; para roles con cuenta genera el usuario institucional inmutable y la contraseña inicial. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |
| 1a | Datos duplicados (CURP, cédula) | Lo indica | Vuelve al paso 1 |

Postcondiciones: El personal queda registrado; el técnico es registro de personal, no cuenta.

Reglas y evidencia: D-27; D-33; D-35; D-84; D-127.

#### CU-34 Corregir la ficha y la jornada del médico

| Campo | Contenido |
| --- | --- |
| Objetivo | Los datos sensibles y la jornada del médico quedan corregidos hacia adelante. |
| Actores | Recepcionista |
| Disparador | La recepcionista abre la ficha de un médico. |
| Precondiciones | Sesión de recepcionista iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. |
| Pantallas | UI-R04 Ficha del personal |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Corrige datos sensibles, «Atiende a menores» (solo de no a sí) o la jornada y consultorios. | Valida que la jornada no deje fuera citas ya agendadas. |
| 2 | Confirma. | Guarda los cambios y los audita. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |
| 1a | Intenta quitar «Atiende a menores» | Rechaza y registra el intento | Vuelve al paso 1 |
| 1b | La jornada nueva choca con citas existentes | Lo indica | Vuelve al paso 1 |

Postcondiciones: Ficha y jornada corregidas; las citas existentes no cambian.

Reglas y evidencia: D-121; D-69; D-127; D-132.

#### CU-35 Desactivar o reactivar personal

| Campo | Contenido |
| --- | --- |
| Objetivo | El médico, cajero o técnico queda inactivo o vuelve a estar activo. |
| Actores | Recepcionista |
| Disparador | La recepcionista elige la acción en la ficha del personal. |
| Precondiciones | Sesión de recepcionista iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. |
| Pantallas | UI-R04 Ficha del personal |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Elige la acción y confirma. | Comprueba los candados: médico sin citas futuras, consultas por cerrar ni solicitudes pendientes; técnico sin servicio en curso. |
| 2 | — | Cambia el estado y lo registra. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |
| 1a | Hay pendientes | Rechaza con el motivo | Termina sin cambios |
| 1b | Es una cuenta de recepcionista o administrador | No ofrece la acción | Termina |

Postcondiciones: El personal queda inactivo o activo; su identificador se conserva.

Reglas y evidencia: D-35; D-47; D-126; D-27.

#### CU-36 Resolver una solicitud de cancelación del médico

| Campo | Contenido |
| --- | --- |
| Objetivo | La solicitud queda aprobada (cita cancelada con reembolso del 100%) o rechazada, antes del inicio. |
| Actores | Recepcionista (secundarios: Médico) |
| Disparador | La recepcionista abre una solicitud pendiente. |
| Precondiciones | Sesión de recepcionista iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. Existe una solicitud «Pendiente» de una cita que no ha empezado. |
| Pantallas | UI-R05 Cancelaciones |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Lee el motivo y elige «Aprobar». | Pasa la cita a estado 5 «Cancelada por el doctor», libera el horario y crea el reembolso del 100% si estaba pagada. |
| 2 | — | Marca la solicitud «Aprobada» y lo registra; el médico ve la decisión. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |
| 1a | Elige «Rechazar» con nota | Marca «Rechazada»; la cita sigue igual | Termina |

Postcondiciones: No queda ninguna solicitud pendiente al inicio de la cita.

Reglas y evidencia: RN-08; D-36; D-122.

#### CU-37 Cancelar una cita a nombre del paciente

| Campo | Contenido |
| --- | --- |
| Objetivo | La cita del paciente presente queda cancelada con el reembolso que marque la política. |
| Actores | Recepcionista |
| Disparador | La recepcionista elige «Cancelar» en una cita del paciente. |
| Precondiciones | Sesión de recepcionista iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. La cita está en estado 1 o 2 y no ha empezado. |
| Pantallas | UI-R05 Cancelaciones |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Elige «Cancelar» con el paciente. | Aplica el mismo cálculo y efecto que CU-13. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |
| 1a | La cita ya empezó | Rechaza | Termina |

Postcondiciones: Igual que CU-13; el reembolso es en línea, recepción nunca entrega dinero.

Reglas y evidencia: RN-07; D-75; D-35.

#### CU-38 Registrar la llegada

| Campo | Contenido |
| --- | --- |
| Objetivo | La llegada del paciente o cliente queda registrada para que la consulta o el servicio pueda realizarse. |
| Actores | Recepcionista |
| Disparador | La persona se presenta en recepción. |
| Precondiciones | Sesión de recepcionista iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. Existe una cita en estado 2 o un servicio «Por realizar» dentro de su ventana (15 minutos antes a 15 después del inicio). |
| Pantallas | UI-R06 Registro de llegada; Registrar llegada y asignar técnico |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Busca la cita o el servicio en «Registro de llegada». | Muestra los que están dentro de su ventana. |
| 2 | Verifica en persona la identificación oficial y registra su tipo (INE, pasaporte u otra). | Valida la ventana. |
| 3 | Confirma. | Registra la llegada con el tipo de documento; es definitiva. |
| 4 | — | Para una consulta, la muestra al médico como «Llegada registrada». |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |
| 2a | Sin identificación oficial (o menor sin tutor con identificación) | No registra la llegada | Termina; puede volver dentro de la ventana |
| 2b | Fuera de la ventana | Rechaza; al pasar aplica RT-02 | Termina |
| 3a | Es un servicio | Pide asignar un técnico disponible del laboratorio del servicio y lo registra como quien lo realiza | Continúa en el paso 3 |

Postcondiciones: La llegada queda registrada y no se corrige ni anula. Para un servicio, queda el técnico asignado.

Reglas y evidencia: D-33; D-43; D-55; D-84; D-128; D-131; columna llegada.tipo_documento_identidad.

#### CU-41 Consultar el detalle de una cita o servicio

| Campo | Contenido |
| --- | --- |
| Objetivo | La recepcionista conoce los datos administrativos y el historial de estados de una cita o servicio. |
| Actores | Recepcionista |
| Disparador | La recepcionista abre una fila de «Registro de llegada». |
| Precondiciones | Sesión de recepcionista iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. |
| Pantallas | UI-R06 Detalle de cita o servicio |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Abre la cita o el servicio. | Muestra persona, fecha, médico o laboratorio, estado e historial de estados; nunca contenido clínico. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |

Postcondiciones: No cambia nada.

Reglas y evidencia: D-130; D-120; RN-14.

#### CU-42 Registrar la compra de servicios

| Campo | Contenido |
| --- | --- |
| Objetivo | Queda registrada una compra de servicios con fecha y hora, lista para que caja la cobre. |
| Actores | Recepcionista (secundarios: Cajero) |
| Disparador | Un paciente o cliente sin cuenta pide un servicio en recepción. |
| Precondiciones | Sesión de recepcionista iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. |
| Pantallas | UI-R07 Compra de servicios |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Identifica al paciente registrado o al cliente sin cuenta. | Busca coincidencias por nombre, teléfono y correo. |
| 2 | Elige servicios, fecha y hora. | Ofrece horarios desde el siguiente espacio de 30 minutos. |
| 3 | Confirma. | Registra la compra por cobrar y la envía a caja (CU-50). |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |
| 1a | Es un cliente sin cuenta nuevo o que regresa | Sugiere registros existentes; la recepcionista elige uno (se reutiliza y actualiza) o captura uno nuevo | Continúa en el paso 2 |

Postcondiciones: Existe una compra por cobrar; el servicio solo se realiza después de pagarse.

Reglas y evidencia: D-45; D-58; D-72; D-83; RF-32.

#### CU-44 Declarar incompleta una consulta en curso

| Campo | Contenido |
| --- | --- |
| Objetivo | Una consulta en curso que el médico no puede declarar queda incompleta con motivo administrativo. |
| Actores | Recepcionista |
| Disparador | La recepcionista elige «Declarar incompleta» en una consulta en curso. |
| Precondiciones | Sesión de recepcionista iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. La consulta está en curso dentro de la ventana de 24 horas. |
| Pantallas | UI-R08 Inasistencias y citas de reposición |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Escribe el motivo administrativo y confirma. | Aplica el mismo efecto que CU-22, registrando a recepción como quien declaró. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |

Postcondiciones: Igual que CU-22.

Reglas y evidencia: D-57; D-81.

#### CU-45 Agendar cita sin costo a nombre del paciente

| Campo | Contenido |
| --- | --- |
| Objetivo | El paciente presente obtiene su cita de seguimiento sin costo agendada por recepción. |
| Actores | Recepcionista |
| Disparador | La recepcionista elige «Crear cita sin costo» en un caso abierto. |
| Precondiciones | Sesión de recepcionista iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. Existe un caso de consulta incompleta abierto hace menos de 48 horas. |
| Pantallas | UI-R08 Crear cita sin costo |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Elige médico y horario con el paciente. | Aplica el flujo y efecto de CU-16. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |

Postcondiciones: Igual que CU-16.

Reglas y evidencia: D-80; D-82.

### Caja

#### CU-48 Vender medicamentos

| Campo | Contenido |
| --- | --- |
| Objetivo | El comprador recibe los medicamentos, la venta queda cobrada y las existencias descontadas. |
| Actores | Cajero |
| Disparador | Un comprador pide medicamentos en caja. |
| Precondiciones | Sesión de cajero iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. |
| Pantallas | UI-K03 Venta |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Inicia una venta e identifica al comprador (paciente registrado o solo nombre). | Abre la venta. |
| 2 | Agrega medicamentos y cantidades. | Valida existencias y calcula el total (fn_total_venta). |
| 3 | Revisa la venta con el comprador y cobra. | Registra la venta como final, descuenta existencias y emite el ticket. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |
| 1a | Trae receta del hospital | El cajero busca por folio; el sistema muestra solo folio y nombres de medicamentos | Continúa en el paso 2 |
| 2a | Medicamento de fracción I–IV | Exige verificar la receta (del hospital o externa con prescriptor y cédula) antes de agregarlo | Continúa en el paso 2 |
| 2b | Existencias insuficientes | Rechaza la cantidad | Vuelve al paso 2 |

Postcondiciones: Venta final con ticket; no hay anulaciones. Comprar es opcional y puede ser parcial.

Reglas y evidencia: RF-14; D-49; D-56; D-119; RN-31.

#### CU-50 Cobrar la compra de servicios

| Campo | Contenido |
| --- | --- |
| Objetivo | La compra de servicios registrada por recepción queda pagada y el servicio habilitado para realizarse. |
| Actores | Cajero |
| Disparador | El paciente o cliente llega a caja con una compra por cobrar. |
| Precondiciones | Sesión de cajero iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. Recepción registró la compra (CU-42). |
| Pantallas | UI-K01 Inicio de caja; UI-K03 Venta |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Busca al paciente o al cliente sin cuenta por nombre o teléfono. | Muestra sus compras por cobrar. |
| 2 | Elige la compra, la revisa y cobra. | Registra el pago, pasa los servicios a «Por realizar» y emite el ticket. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |
| 1a | No tiene compras por cobrar | Lo indica | Termina |

Postcondiciones: Compra pagada con ticket; el cajero nunca agrega servicios del catálogo.

Reglas y evidencia: D-83; D-119.

#### CU-53 Consultar y reimprimir tickets

| Campo | Contenido |
| --- | --- |
| Objetivo | El cajero obtiene la copia de un ticket emitido. |
| Actores | Cajero |
| Disparador | El cajero abre «Tickets». |
| Precondiciones | Sesión de cajero iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. |
| Pantallas | UI-K04 Tickets |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Busca por folio o fecha. | Lista los tickets. |
| 2 | Elige «Reimprimir». | Genera la copia marcada como reimpresión. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |

Postcondiciones: La venta no cambia.

Reglas y evidencia: UI-K04; D-119.

#### CU-54 Consultar existencias

| Campo | Contenido |
| --- | --- |
| Objetivo | El cajero sabe cuántas piezas hay de cada medicamento. |
| Actores | Cajero |
| Disparador | El cajero abre «Existencias». |
| Precondiciones | Sesión de cajero iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. |
| Pantallas | UI-K06 Existencias |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Busca un medicamento. | Muestra existencias y si requiere receta. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |

Postcondiciones: No cambia nada.

Reglas y evidencia: D-119. Distinto de la validación automática de existencias en CU-48.

### Administración

#### CU-56 Administrar cuentas de recepción

| Campo | Contenido |
| --- | --- |
| Objetivo | Una cuenta de recepcionista queda creada, desactivada o reactivada. |
| Actores | Administrador |
| Disparador | El administrador abre «Usuarios y empleados». |
| Precondiciones | Sesión de administrador iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. |
| Pantallas | UI-A02 Usuarios y empleados |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Elige crear, desactivar o reactivar una cuenta de recepcionista. | Muestra el formulario o la confirmación. |
| 2 | Confirma. | Aplica el cambio, genera el usuario institucional si es nueva y lo registra. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |

Postcondiciones: La cuenta queda en el estado elegido; ningún cambio altera roles.

Reglas y evidencia: D-35; D-47; D-27.

#### CU-57 Administrar especialidades, precios y consultorios

| Campo | Contenido |
| --- | --- |
| Objetivo | El catálogo de especialidades y consultorios queda actualizado para las reservas nuevas. |
| Actores | Administrador |
| Disparador | El administrador abre «Catálogos». |
| Precondiciones | Sesión de administrador iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. |
| Pantallas | UI-A03 Catálogos |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Crea o edita una especialidad (nombre, código, precio) o un consultorio, o la desactiva. | Valida reglas del catálogo. |
| 2 | Confirma. | Guarda; un precio nuevo aplica solo a reservas nuevas. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |
| 1a | Desactivar con médicos activos, citas futuras o dejando menos de 10 activas | Rechaza | Termina sin cambios |

Postcondiciones: Catálogo actualizado; las citas existentes conservan su precio.

Reglas y evidencia: D-62; RN-18.

#### CU-58 Administrar medicamentos y existencias

| Campo | Contenido |
| --- | --- |
| Objetivo | El catálogo de medicamentos y sus existencias quedan actualizados. |
| Actores | Administrador |
| Disparador | El administrador abre «Farmacia». |
| Precondiciones | Sesión de administrador iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. |
| Pantallas | UI-A04 Farmacia |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Crea o edita un medicamento (fracción, precio) o registra una entrada o ajuste de existencias. | Valida y guarda; registra el movimiento de inventario. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |

Postcondiciones: Catálogo y existencias actualizados con su movimiento.

Reglas y evidencia: D-49; D-119.

#### CU-59 Administrar el catálogo de servicios

| Campo | Contenido |
| --- | --- |
| Objetivo | El catálogo de servicios queda actualizado. |
| Actores | Administrador |
| Disparador | El administrador abre «Servicios». |
| Precondiciones | Sesión de administrador iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. |
| Pantallas | UI-A05 Servicios; UI-A07 |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Crea, edita, desactiva o reactiva un servicio y su laboratorio. | Valida y guarda. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |

Postcondiciones: Catálogo actualizado; no hay servicio personalizado.

Reglas y evidencia: D-83; D-123.

#### CU-60 Consultar bitácoras

| Campo | Contenido |
| --- | --- |
| Objetivo | El administrador conoce quién hizo qué y cuándo. |
| Actores | Administrador |
| Disparador | El administrador abre «Bitácoras». |
| Precondiciones | Sesión de administrador iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. |
| Pantallas | UI-A06 Bitácoras |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Elige la bitácora y filtra. | Muestra los eventos en solo lectura. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |

Postcondiciones: No cambia nada; las bitácoras no se editan ni borran.

Reglas y evidencia: D-35; D-120.

#### CU-61 Consultar expedientes del hospital

| Campo | Contenido |
| --- | --- |
| Objetivo | El administrador consulta los datos del hospital, salvo consultas en curso o incompletas. |
| Actores | Administrador |
| Disparador | El administrador abre «Expedientes del hospital». |
| Precondiciones | Sesión de administrador iniciada. La solicitud llega desde la red del hospital (R-RED); el servidor lo comprueba antes de leer datos. |
| Pantallas | UI-A09 Expedientes del hospital |

Flujo básico

| Paso | Actor | Sistema |
| --- | --- | --- |
| 1 | Busca un paciente. | Muestra su expediente, recetas emitidas y resultados. |

Alternativas y excepciones

| Ref. | Condición | Respuesta del sistema | Continúa |
| --- | --- | --- | --- |
| *a | La solicitud llega desde fuera de la red del hospital | El servidor la rechaza con «Disponible solo desde la red del hospital» sin leer ni mostrar datos | Termina sin cambios |

Postcondiciones: No cambia nada.

Reglas y evidencia: D-35; D-42.

## 8. Vistas

| Vista | Casos |
| --- | --- |
| Vista general | CU-01, CU-02, CU-09, CU-11, CU-13, CU-17, CU-20, CU-26, CU-29, CU-38, CU-42, CU-48, CU-50, CU-57, CU-60 |
| Acceso al sistema | CU-01, CU-02, CU-03 |
| Portal del paciente | CU-06, CU-07, CU-08, CU-09, CU-10, CU-11, CU-12, CU-13, CU-14, CU-15, CU-16, CU-17, CU-18 |
| Atención médica | CU-19, CU-20, CU-22, CU-23, CU-25, CU-26, CU-27 |
| Recepción | CU-29, CU-30, CU-31, CU-32, CU-33, CU-34, CU-35, CU-36, CU-37, CU-38, CU-41, CU-42, CU-44, CU-45 |
| Caja | CU-48, CU-50, CU-53, CU-54 |
| Administración | CU-56, CU-57, CU-58, CU-59, CU-60, CU-61 |
| Ciclo de la cita (cruza áreas) | CU-09, CU-31, CU-10, CU-13, CU-26, CU-36, CU-38, CU-20, CU-22, CU-15 |

## 9. Correspondencia con el modelo anterior

| CU original | Decisión | CU o regla resultante | Vista o ficha | Motivo |
| --- | --- | --- | --- | --- |
| CU-01 | Se conserva | CU-01 | Acceso | — |
| CU-02 | Se conserva | CU-02 | Acceso | Produce una sesión activa; los demás casos la tienen como precondición, sin «include». |
| CU-03 | Se conserva | CU-03 | Acceso | — |
| CU-04 | Pasa a restricción | R-RED | Fichas de Médico, Recepción, Caja y Administración (precondición y alternativa *a) | Era una comprobación del servidor, no un objetivo del actor; asociada a Usuario la heredaba el Paciente, al que D-41 no la aplica. |
| CU-05 | Se elimina | — | — | Es una pantalla (inicio); su contenido son accesos a CU-09, CU-11 y CU-18. |
| CU-06 | Se renombra | CU-06 Actualizar mis datos | Portal del paciente | El nombre expresa el resultado. |
| CU-07 | Se conserva | CU-07 | Portal del paciente | — |
| CU-08 | Se conserva | CU-08 | Portal del paciente | — |
| CU-09 | Se conserva | CU-09 | Portal del paciente; vista Ciclo de la cita | Consultar disponibilidad, elegir horario y confirmar son pasos de su flujo. |
| CU-10 | Cambia la relación | CU-10 asociado al Paciente y «extend» de CU-09 | Portal del paciente; Ciclo de la cita | Tiene inicio y resultado propios; ya no extiende CU-11 (navegación), sí CU-09 en el paso 7. |
| CU-11 | Se conserva | CU-11 | Portal del paciente | Entrega información útil (estado de las citas). |
| CU-12 | Cambia la relación | CU-12 Descargar la receta | Portal del paciente | Resultado propio (PDF); ya no es «extend». |
| CU-13 | Cambia la relación | CU-13 asociado al Paciente | Portal del paciente; Ciclo de la cita | Resultado propio (cita cancelada y reembolso); ya no es «extend». |
| CU-14 | Se renombra | CU-14 Consultar mis reembolsos | Portal del paciente | — |
| CU-15 | Se conserva | CU-15 | Portal del paciente; Ciclo de la cita | — |
| CU-16 | Se conserva | CU-16 | Portal del paciente | — |
| CU-17 | Se conserva | CU-17 | Portal del paciente | — |
| CU-18 | Se conserva | CU-18 | Portal del paciente | — |
| CU-19 | Se fusiona | CU-19 (absorbe CU-24) | Atención médica | La agenda ya muestra las consultas por cerrar (D-122). |
| CU-20 | Se fusiona | CU-20 Atender la consulta y emitir la receta | Atención médica; Ciclo de la cita | Atender sin cerrar no da resultado al actor; el autoguardado es parte del flujo. |
| CU-21 | Se fusiona | CU-20 pasos 3–5 | Ficha CU-20 | Cerrar es el final de la atención. |
| CU-22 | Se conserva | CU-22 | Atención médica; Ciclo de la cita | — |
| CU-23 | Se conserva sin «include» | CU-23 | Atención médica | Mostrar el expediente es el paso 1 de CU-20; consultarlo solo es otro objetivo. |
| CU-24 | Se fusiona | CU-19 | Ficha CU-19 | Misma información que la agenda. |
| CU-25 | Se conserva | CU-25 | Atención médica | — |
| CU-26 | Se conserva | CU-26 | Atención médica; Ciclo de la cita | — |
| CU-27 | Se renombra | CU-27 Actualizar mi perfil | Atención médica | — |
| CU-28 | Se elimina | — | — | Es una pantalla; su contenido lleva a CU-38, CU-36 y CU-41. |
| CU-29 | Se conserva | CU-29 | Recepción | — |
| CU-30 | Se renombra | CU-30 Consultar el expediente administrativo | Recepción | Buscar es el paso 1. |
| CU-31 | Se conserva | CU-31 | Recepción; Ciclo de la cita | — |
| CU-32 | Se conserva | CU-32 | Recepción | — |
| CU-33 | Se conserva | CU-33 | Recepción | — |
| CU-34 | Se conserva | CU-34 | Recepción | — |
| CU-35 | Se conserva | CU-35 | Recepción | — |
| CU-36 | Se renombra | CU-36 Resolver una solicitud de cancelación del médico | Recepción; Ciclo de la cita | — |
| CU-37 | Se conserva | CU-37 | Recepción | — |
| CU-38 | Se conserva | CU-38 (absorbe CU-39 y CU-40) | Recepción; Ciclo de la cita | — |
| CU-39 | Pasa a paso | CU-38 paso 2 | Ficha CU-38 | Registrar el tipo de documento no tiene resultado propio. |
| CU-40 | Pasa a alternativa | CU-38 alternativa 3a | Ficha CU-38 | Siempre ocurre al registrar la llegada a un servicio. |
| CU-41 | Se conserva | CU-41 | Recepción | Entrega el historial de estados. |
| CU-42 | Se conserva | CU-42 (absorbe CU-43) | Recepción; Caja | — |
| CU-43 | Pasa a alternativa | CU-42 alternativa 1a | Ficha CU-42 | Identificar al cliente es parte de registrar la compra. |
| CU-44 | Se conserva | CU-44 | Recepción | — |
| CU-45 | Se renombra | CU-45 Agendar cita sin costo a nombre del paciente | Recepción | — |
| CU-46 | Se elimina | — | — | Es una pantalla. |
| CU-47 | Pasa a alternativa | CU-48 alternativa 1a | Ficha CU-48 | Buscar el folio es un paso de vender. |
| CU-48 | Se conserva | CU-48 (absorbe CU-47, CU-49, CU-52) | Caja | — |
| CU-49 | Pasa a alternativa | CU-48 alternativa 2a | Ficha CU-48 | Validación durante la venta. |
| CU-50 | Se conserva | CU-50 (absorbe CU-51, CU-52) | Caja | — |
| CU-51 | Pasa a paso | CU-50 paso 1 | Ficha CU-50 | — |
| CU-52 | Pasa a paso | CU-48 paso 3; CU-50 paso 2 | Fichas CU-48 y CU-50 | Emitir el ticket es el final de cobrar. |
| CU-53 | Se conserva | CU-53 | Caja | — |
| CU-54 | Se conserva | CU-54 | Caja | — |
| CU-55 | Se elimina | — | — | Es una pantalla. |
| CU-56 | Se renombra | CU-56 Administrar cuentas de recepción | Administración | — |
| CU-57 | Se conserva | CU-57 | Administración | — |
| CU-58 | Se conserva | CU-58 | Administración | — |
| CU-59 | Se conserva | CU-59 | Administración | — |
| CU-60 | Se conserva | CU-60 | Administración | — |
| CU-61 | Se conserva | CU-61 | Administración | — |
| CU-62 | Pasa a regla temporal | RT-01 | Tabla de reglas temporales; CU-09 y CU-10 | Lo dispara el tiempo dentro del propio sistema; no hay servicio externo. |
| CU-63 | Pasa a regla temporal | RT-02 | Tabla de reglas temporales; CU-38 | — |
| CU-64 | Pasa a regla temporal | RT-03 | Tabla de reglas temporales; CU-20 | — |
| CU-65 | Pasa a regla temporal | RT-04 | Tabla de reglas temporales; CU-18 | — |
| Reloj del sistema | Se elimina el actor | RT-01–RT-04 | Tabla de reglas temporales | No es externo al sistema. |
| extend CU-13/CU-10/CU-12 → CU-11 | Se eliminan | Asociaciones directas | Portal del paciente | Solo describían navegación. |
| include CU-20 → CU-23 | Se elimina | CU-20 paso 1 | Ficha CU-20 | — |
| include CU-38 → CU-39; extend CU-40 → CU-38 | Se eliminan | Pasos de CU-38 | Ficha CU-38 | — |
| extend CU-43 → CU-42 | Se elimina | CU-42 alternativa 1a | Ficha CU-42 | — |
| extend CU-47/CU-49 → CU-48; include CU-48/CU-50 → CU-52; extend CU-51 → CU-50 | Se eliminan | Pasos y alternativas de CU-48 y CU-50 | Fichas CU-48 y CU-50 | — |

## 10. Decisiones pendientes

| Tema | Detalle |
| --- | --- |
| Mecanismo de las reglas temporales | SQL Server Express no incluye el Agente SQL. Falta decidir si RT-01 a RT-04 se ejecutan con un temporizador del servidor Node.js, con evaluación perezosa en cada consulta o con ambos. Hasta entonces el documento manda (RN-06; D-83; D-131; D-57). |
| Inicio de sesión del personal fuera de la red | D-41 restringe el acceso del personal a la red del hospital; la ficha CU-02 aplica la restricción desde el inicio de sesión. Confirmar que también el login se rechaza fuera de la red. |
| Código de la 2da entrega frente a decisiones posteriores | La base aún tiene indisponibilidad_doctor, adenda_receta, solicitud_anulacion_venta, incidencia_venta y servicio personalizado, retirados por D-119, D-120, D-123 y D-132. Las fichas siguen las decisiones; la base se ajusta en la 3ra entrega. |
| Ocho estados de cita | S1 enumera siete; el estado 8 «Atención incompleta» (D-81) está por validar con la profesora (IQ-15). |
