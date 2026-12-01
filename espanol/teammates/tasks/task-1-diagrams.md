# Tarea 1: diagramas de casos de uso y de secuencia

Esta es la versión en español de `teammates/tasks/task-1-diagrams.md`. Lee esta: es la que sigues.

Todas las rutas de este archivo se escriben desde la carpeta raíz del repositorio (`Proyecto_Hospital/`), y todos los comandos se ejecutan desde esa carpeta.

## 1. Resumen

- Qué haces: los diagramas de casos de uso y los diagramas de secuencia del proyecto, con su brief y sus tablas de texto.
- Peso en la rúbrica: 20 % del segundo corte (casos de uso 10 % + secuencia 10 %). Fecha del segundo corte: 2026-12-01.
- Rama: `tarea-1-diagramas` (ya existe en GitHub, creada desde `main` en el commit `a864adc`).
- No tocas la carpeta `app/`. Tu trabajo no depende de que la base de datos o el front estén listos.
- Dependes de: nadie para empezar. Para el diagrama de secuencia de "Agendar cita" lees el contrato de la API, que ya está escrito.
- Depende de ti: la presentación final (cada persona expone su parte) y el agente del dueño del proyecto, que agrega las fuentes en inglés (`docs/...`) y corre `scripts/trace_check.py` cuando se une tu rama.
- Entrega: antes del ensayo final; el equipo acuerda su fecha y hora por el grupo (sección 2 de `espanol/teammates/tasks/README.md`).
- Repositorio: https://github.com/Migue198LG/Proyecto_Hospital (rama principal `main`).

Contexto mínimo del proyecto: sistema web del Hospital Callejas para el curso de Bases de Datos. Tiene cinco roles: Paciente, Médico, Recepcionista, Cajero y Administrador. Decisiones que ya están tomadas: D-85 (la pila: back end Node.js + TypeScript + Express con el paquete `mssql`; front en HTML + Tailwind CSS v4 + TypeScript; SQL Server) y D-86 (los seis lienzos de Claude Design son LA FUENTE de lo que se construye; si un documento y un lienzo se contradicen, manda el lienzo).

## 2. Qué entregas

Marca cada casilla solo cuando puedas comprobarla.

- [ ] `espanol/docs/briefs/use-case-diagrams.md`: brief del diagrama de casos de uso, escrito desde `espanol/docs/briefs/template.md` con todas sus secciones llenas (cómo llenar "Instrucciones para Claude Design" y "Resultado": paso 7 de la sección 5).
- [ ] `espanol/docs/briefs/sequence-diagrams.md`: brief de los diagramas de secuencia, con el mismo formato.
- [ ] `espanol/docs/diagrams/use-cases.md`: tabla de actores y tabla de casos de uso (id, actor, caso de uso, pantalla del lienzo donde aparece). Los cinco actores están, y cada caso de uso está ligado a una pantalla de un lienzo.
- [ ] `espanol/docs/diagrams/sequence-diagrams.md`: tabla de participantes y tabla de mensajes de cada secuencia (número, de, a, mensaje, retorno), más la tabla de ramas del fragmento `alt` de "Agendar cita".
- [ ] `espanol/diagramas/casos-de-uso-es/use-cases-general-es.xml`: un diagrama general con los 5 actores (obligatorio). Si hay tiempo, uno por rol con el nombre `use-cases-<rol>-es.xml`, por ejemplo `use-cases-paciente-es.xml`.
- [ ] `espanol/diagramas/secuencia-es/sequence-agendar-cita-es.xml`: la secuencia "Agendar cita" (obligatoria), con un fragmento `alt` que tiene una rama para el éxito y una rama por cada uno de los 10 códigos de error del contrato.
- [ ] Una segunda secuencia a elegir: `espanol/diagramas/secuencia-es/sequence-llegada-recepcion-es.xml` (lienzo Recepción) o `espanol/diagramas/secuencia-es/sequence-venta-caja-es.xml` (lienzo Caja).
- [ ] Cada archivo `.xml` abre en https://app.diagrams.net sin errores y es XML sin comprimir (se lee con un editor de texto; ver la sección "Cómo usar draw.io").
- [ ] Todo lo que aparece en un diagrama también aparece en las tablas, con el mismo nombre. Si hay diferencia, mandan las tablas.
- [ ] No hay imágenes (`.png`, `.svg`, `.pdf`) en tus commits.
- [ ] Solo hay cambios en los archivos de la sección 4 y el Pull Request está abierto (sección 7).

## 3. Mapa de recursos

```text
Proyecto_Hospital/
├── app/
│   ├── shared/contract.ts                             LEES (rutas, cuerpos y códigos de error de la API)
│   └── server/errors.ts                               LEES (número SQL y estado HTTP de cada código de error)
└── espanol/
    ├── teammates/tasks/README.md                      LEES (sección 4: Git y Pull Requests paso a paso)
    ├── plans/2026-11-30-artifact-alignment.md         LEES (diferencias entre documentos y lienzos)
    ├── docs/
    │   ├── briefs/
    │   │   ├── template.md                            LEES (plantilla del brief)
    │   │   ├── context-dfd.md                         LEES (ejemplo de brief ya lleno)
    │   │   ├── use-case-diagrams.md                   CREAS
    │   │   └── sequence-diagrams.md                   CREAS
    │   └── diagrams/
    │       ├── context-dfd.md                         LEES (ejemplo de tablas de texto de un diagrama)
    │       ├── use-cases.md                           CREAS
    │       └── sequence-diagrams.md                   CREAS
    └── diagramas/
        ├── dfd-context-es.xml                         LEES (ejemplo de draw.io XML sin comprimir)
        ├── casos-de-uso-es/                           CREAS la carpeta (todavía no existe)
        │   ├── use-cases-general-es.xml               CREAS
        │   └── use-cases-<rol>-es.xml                 CREAS (opcional, uno por rol)
        └── secuencia-es/                              CREAS la carpeta (todavía no existe)
            ├── sequence-agendar-cita-es.xml           CREAS
            └── sequence-llegada-recepcion-es.xml      CREAS (o sequence-venta-caja-es.xml)
```

Lienzos de Claude Design (cualquiera con el enlace puede abrirlos):

- Acceso al sistema: https://claude.ai/artifact/5DzMRsfDjJ6bsXF8iJKbFs
- Paciente: https://claude.ai/artifact/DFqbpBbSnn6oLRH2TwskfW
- Médico: https://claude.ai/artifact/SD2PN1P8pCoCyiKAjTuNaK
- Recepción: https://claude.ai/artifact/TpS1Z9a4JkWbKbaWudBia1
- Caja: https://claude.ai/artifact/KF6iydpHsD476EmiScq8eu
- Administración: https://claude.ai/artifact/EG3eq7m97wTZwZd4n4pmAL

Pantallas de cada lienzo. Cada pantalla muestra arriba un título como "UI-P03 · Persona, médico y horario"; esta tabla copia esos títulos tal cual. La lista de páginas del lienzo usa a veces un nombre más corto, entre paréntesis abajo cuando cambia (por ejemplo "Agendar · 1 · Persona, médico y horario"). En tus tablas cita el título de la pantalla.

| Lienzo (rol) | Títulos de las pantallas |
| --- | --- |
| Acceso al sistema | Inicio público del hospital (vista propuesta, sin identificador UI); UI-C01 · Iniciar sesión; UI-C02 · Crear cuenta de paciente; UI-C03 · Disponible solo desde la red del hospital (página "Solo red del hospital") |
| Paciente | UI-P01 · Inicio del paciente; UI-P02 · Mis datos; UI-P12 · Mis menores; UI-P12 · Información del menor; UI-P03 · Persona, médico y horario; UI-P03 · Revisión; UI-P04 · Comprobante y pago en línea (simulado); UI-P05 · Citas y detalle; UI-P05 · Receta emitida; UI-P06 · Confirmar cancelación; UI-P08 · Seguimiento de reembolsos; UI-P13 · Consulta incompleta; UI-P10 · Persona y servicios; UI-P10 · Fecha y horario; UI-P10 · Revisión y pago; UI-P10 · Comprobante de compra; UI-P11 · Servicios; Sistema de diseño «Clínica blanca» v0.1 |
| Médico | UI-D01 · Agenda; UI-D02 · Consultas; UI-D02 · Consulta; UI-D03 · Expediente; UI-D04 · Recetas; UI-D04 · Receta; UI-D05 · Mi perfil; UI-D06 · Solicitudes de cancelación; UI-D06 · Solicitud de cancelación |
| Recepción | UI-R01 · Inicio de recepción; UI-R03 · Pacientes; UI-R03 · Registrar paciente; UI-R03 · Expediente administrativo; UI-R03 · Agendar cita; UI-R04 · Personal; UI-R04 · Registrar personal; UI-R04 · Ficha del personal; UI-R05 · Cancelaciones; UI-R06 · Registro de llegada; UI-R06 · Registrar llegada y asignar técnico (página "Registrar llegada y técnico"); UI-R06 · Detalle de cita o servicio; UI-R07 · Compra de servicios; UI-R08 · Inasistencias y citas de reposición; UI-R08 · Crear cita sin costo (página "Cita sin costo") |
| Caja | UI-K01 · Inicio de caja; UI-K03 · Venta; UI-K04 · Tickets; UI-K06 · Existencias; UI-K07 · Solicitudes de anulación de venta |
| Administración | UI-A01 · Inicio del administrador; UI-A02 · Usuarios y empleados; UI-A03 · Catálogos; UI-A04 · Farmacia; UI-A05 · Servicios; UI-A06 · Bitácoras; UI-A07 · Catálogo de servicios: editar servicio (página "Editar servicio"); UI-A07 · Incidencias y servicio personalizado repetido (página "Incidencias de servicios"); UI-A08 · Sección de revisión; UI-A08 · Solicitud de anulación de venta (página "Anulación de venta"); UI-A09 · Expedientes del hospital |

Documentos de referencia (identificadores, en `espanol/docs/00-context.md`): D-85 y D-86 (pila y lienzos), D-69 (regla de edad y especialidad), D-51 (la aplicación solo ejecuta procedimientos y lee vistas y funciones), D-54 a D-56 (agendas separadas, consulta registrada en la receta, sin orden de pago en el hospital).

## 4. Archivos que puedes tocar y los que NO

Puedes crear o editar SOLO:

- `espanol/docs/briefs/use-case-diagrams.md`
- `espanol/docs/briefs/sequence-diagrams.md`
- `espanol/docs/diagrams/use-cases.md`
- `espanol/docs/diagrams/sequence-diagrams.md`
- `espanol/diagramas/casos-de-uso-es/*.xml`
- `espanol/diagramas/secuencia-es/*.xml`

NO tocas:

- Nada en `app/` (ni el servidor ni el front).
- Los archivos en inglés (`docs/...`): los agrega el agente del dueño al unir tu rama.
- Otros archivos de `espanol/diagramas/` (los DFD y el ER son de otra entrega).
- `espanol/docs/00-context.md`, `espanol/docs/02-requirements.md`, `espanol/docs/03-business-rules.md`, sus versiones en inglés y el resto de documentos propietarios. Si encuentras un error ahí, avisa al dueño.
- Los PDF de `contexto/`.
- `.env`, `node_modules`, `dist`.

Regla de oro: las reglas del negocio vienen del lienzo y de esta guía. No inventes casos de uso, actores ni reglas. Si dudas, pregunta al dueño.

## 5. Paso a paso

1. Prepara tu rama (sección 7). Abre la carpeta `Proyecto_Hospital` en tu editor.
2. Lee `espanol/docs/briefs/template.md`, `espanol/docs/briefs/context-dfd.md` y `espanol/docs/diagrams/context-dfd.md` (ejemplos de brief y de tablas).
3. Pregunta a la profesora o al profesor qué notación usan. Por defecto, UML 2: actores como muñecos, casos de uso como óvalos dentro de un rectángulo con el nombre del sistema, `include` y `extend` como flechas punteadas, y en secuencia el fragmento `alt` como un marco. Escribe la respuesta en la sección "Estilo y notación" de cada brief.
4. Abre los seis lienzos y recorre las pantallas de la tabla de la sección 3. Apunta, por rol, las acciones que el usuario puede hacer en cada pantalla.
5. Escribe `espanol/docs/diagrams/use-cases.md` con la tabla de actores y la de casos de uso (modelo abajo). Un caso de uso es una acción con verbo: "Agendar cita", no "Citas".
6. Escribe `espanol/docs/diagrams/sequence-diagrams.md` con los participantes, los mensajes y las ramas `alt` (modelo de "Agendar cita" abajo), y la tabla de tu segunda secuencia.
7. Escribe los dos briefs desde la plantilla, una sección por encabezado:
   - "Instrucciones para Claude Design": escribe qué tendría que dibujar alguien que solo lee tus tablas (archivo de tablas, notación, texto en español). En esta tarea no usas Claude Design; esta sección queda lista por si el dueño lo encarga.
   - "Resultado": escribe "pendiente" mientras no exista ningún `.xml`. Cuando exista, escribe la fecha, la herramienta que realmente usaste (draw.io en https://app.diagrams.net), la ruta de cada `.xml` y quién lo revisó. Nunca escribas que usaste Claude Design.
8. Crea los `.xml` en https://app.diagrams.net (sección "Cómo usar draw.io"). Dibuja SOLO lo que está en las tablas, con los mismos nombres.
9. Revisa que cada elemento del diagrama esté en la tabla y al revés. Corrige hasta que coincidan.
10. Haz commits pequeños, sube la rama y abre el Pull Request (sección 7).

### Modelo: actores (empieza con esta tabla y complétala)

| Actor | Quién es | Notas |
| --- | --- | --- |
| Paciente | Persona atendida; puede tener menores a su cargo | Usa la aplicación desde cualquier red |
| Médico | Atiende consultas y emite recetas | Sus funciones de consulta solo funcionan dentro de la red del hospital |
| Recepcionista | Registra llegadas, pacientes y personal; aprueba o rechaza las cancelaciones que piden los médicos | Solo red del hospital; no cobra, no reembolsa y no ve recetas |
| Cajero | Cobra medicamentos y servicios adicionales | Solo red del hospital; no cobra consultas (se pagan en línea) |
| Administrador | Revisa todo el hospital y administra catálogos | Solo red del hospital; crea las cuentas de recepcionista |

### Modelo: casos de uso de ejemplo por rol (toma de 3 a 5 por rol y agrega los que veas)

| Id | Actor | Caso de uso | Pantalla del lienzo |
| --- | --- | --- | --- |
| CU-01 | Paciente | Agendar cita | UI-P03 · Persona, médico y horario; UI-P03 · Revisión; UI-P04 · Comprobante y pago en línea (simulado) |
| CU-02 | Paciente | Consultar mis citas | UI-P05 · Citas y detalle |
| CU-03 | Paciente | Cancelar una cita | UI-P06 · Confirmar cancelación |
| CU-04 | Paciente | Dar seguimiento a un reembolso | UI-P08 · Seguimiento de reembolsos |
| CU-05 | Paciente | Registrar y administrar a un menor | UI-P12 · Mis menores; UI-P12 · Información del menor |
| CU-06 | Médico | Consultar mi agenda | UI-D01 · Agenda |
| CU-07 | Médico | Atender una consulta y emitir la receta | UI-D02 · Consulta; UI-D04 · Receta |
| CU-08 | Médico | Solicitar la cancelación de una cita | UI-D06 · Solicitudes de cancelación; UI-D06 · Solicitud de cancelación |
| CU-09 | Recepcionista | Registrar la llegada del paciente | UI-R06 · Registro de llegada; UI-R06 · Registrar llegada y asignar técnico |
| CU-10 | Recepcionista | Registrar a un paciente | UI-R03 · Registrar paciente |
| CU-11 | Recepcionista | Aprobar o rechazar la cancelación que pide un médico | UI-R05 · Cancelaciones |
| CU-12 | Cajero | Vender medicamentos o servicios | UI-K03 · Venta |
| CU-13 | Cajero | Consultar tickets y existencias | UI-K04 · Tickets; UI-K06 · Existencias |
| CU-14 | Cajero | Solicitar la anulación de una venta | UI-K07 · Solicitudes de anulación de venta |
| CU-15 | Administrador | Revisar solicitudes de anulación de venta | UI-A08 · Sección de revisión; UI-A08 · Solicitud de anulación de venta |
| CU-16 | Administrador | Administrar usuarios y catálogos | UI-A02 · Usuarios y empleados; UI-A03 · Catálogos |
| CU-17 | Administrador | Consultar bitácoras | UI-A06 · Bitácoras |

Estos son ejemplos de partida. Confirma cada uno contra el lienzo antes de dejarlo. Los casos de uso comunes (iniciar sesión, crear cuenta de paciente) vienen del lienzo Acceso al sistema (UI-C01 y UI-C02). Dibuja `include` o `extend` solo si el lienzo lo respalda.

### Modelo: participantes y mensajes de "Agendar cita"

Participantes: Paciente; Navegador (`index.html`, `agendar.html`, `comprobante.html`); API Express (rutas `/api/...`); SQL Server (procedimiento `usp_agendar_cita`).

Ten abiertos `app/shared/contract.ts` y `app/server/errors.ts` mientras llenas la tabla.

| N.º | De | A | Mensaje | Retorno |
| --- | --- | --- | --- | --- |
| 1 | Paciente | Navegador | Abre el inicio (`index.html`) | |
| 2 | Navegador | API Express | `GET /api/demo/patients` | Pacientes de prueba `[{id, name, birthDate}]` |
| 3 | Paciente | Navegador | Elige un paciente de prueba (no hay inicio de sesión) y entra a `agendar.html` | |
| 4 | Navegador | API Express | `GET /api/specialties?patientId=<id>` | Especialidades ya filtradas por la edad del paciente `[{id, code, name, price}]` |
| 5 | Paciente | Navegador | Elige la especialidad | |
| 6 | Navegador | API Express | `GET /api/doctors?specialtyId=<id>` | Médicos `[{id, name, shift, days}]` |
| 7 | Paciente | Navegador | Elige el médico y el día | |
| 8 | Navegador | API Express | `GET /api/doctors/<id>/slots?date=YYYY-MM-DD` | Bloques libres de 2 horas `[{startAt, endAt}]` |
| 9 | Paciente | Navegador | Elige el horario y pulsa "Continuar a revisión" | |
| 10 | Navegador | Paciente | Muestra el paso 2 (pantalla "UI-P03 · Revisión") | |
| 11 | Paciente | Navegador | Pulsa "Confirmar cita" | |
| 12 | Navegador | API Express | `POST /api/appointments` con `{patientId, doctorId, specialtyId, startAt}` | |
| 13 | API Express | API Express | Revisa que el cuerpo esté completo y que `startAt` tenga el formato correcto | |
| 14 | API Express | SQL Server | `EXEC usp_agendar_cita` con los mismos datos | |
| 15 | SQL Server | SQL Server | Valida las reglas de reserva y, si todas pasan, inserta la cita | |
| 16 | SQL Server | API Express | Devuelve la cita creada | Folio, estado, referencia de pago, fecha límite de pago, precio |
| 17 | API Express | Navegador | `201` con `{folio, status, paymentReference, paymentDeadline, price}` | |
| 18 | Navegador | Paciente | Guarda la reserva y abre `comprobante.html` | |

La API también lee de SQL Server los datos de los mensajes 2, 4, 6 y 8. La tabla no dibuja esas lecturas para que el diagrama se entienda. Si decides dibujarlas, escríbelas en palabras ("Consulta las especialidades") y no inventes nombres de vistas ni de funciones. Mientras el equipo trabaja con datos falsos (`USE_MOCKS=true`), la API no llama a SQL Server; el diagrama muestra el flujo real, con la base de datos.

Fragmento `alt`: un marco `alt` que empieza en el mensaje 13 y termina en el 18. La primera rama, `[datos válidos y reglas cumplidas]`, contiene los mensajes 14 a 18. Después agrega una rama por cada fila de esta tabla. El procedimiento lanza `THROW 51001` a `51009` y la API lo convierte en `{code, message}`; la columna "Lo detecta" dice dónde nace cada error.

| Rama | Código | HTTP | Número SQL | Lo detecta | Cuándo |
| --- | --- | --- | --- | --- | --- |
| 1 | `SLOT_TAKEN` | 409 | 51001 | SQL Server | El horario ya está ocupado |
| 2 | `OUTSIDE_DOCTOR_SCHEDULE` | 422 | 51002 | SQL Server | Fuera de la agenda del médico |
| 3 | `TOO_SOON_48H` | 422 | 51003 | SQL Server | Menos de 48 horas de anticipación |
| 4 | `TOO_FAR_3_MONTHS` | 422 | 51004 | SQL Server | Más de 3 meses de anticipación |
| 5 | `PENDING_WITH_SAME_DOCTOR` | 409 | 51005 | SQL Server | Ya hay una cita pendiente con ese médico |
| 6 | `AGE_SPECIALTY_MISMATCH` | 422 | 51006 | SQL Server | La especialidad no corresponde a la edad (D-69) |
| 7 | `PATIENT_INACTIVE` | 403 | 51007 | SQL Server | El paciente no está activo |
| 8 | `DOCTOR_OR_SPECIALTY_INACTIVE` | 422 | 51008 | SQL Server | Médico o especialidad inactivos |
| 9 | `VALIDATION_ERROR` | 400 | 51009 | API Express (mensaje 13) o SQL Server | Faltan datos o no son válidos |
| 10 | `INTERNAL_ERROR` | 500 | (ninguno) | API Express | Falla inesperada |

Dentro de cada rama de error dibuja dos mensajes: API Express → Navegador con el estado HTTP y `{code, message}` (el `message` viene en español y se puede mostrar tal cual), y Navegador → Paciente "Muestra el mensaje en el paso 2 sin cambiar de página; no se crea ninguna cita". Si el error nace en SQL Server, dibuja antes el mensaje 14 y un retorno SQL Server → API Express con el número del `THROW`. Reglas de reserva que valida el procedimiento: al menos 48 horas de anticipación, máximo 3 meses, una cita pendiente por paciente y médico, horario libre y dentro de la agenda del médico, paciente, médico y especialidad activos, y la regla de edad (D-69).

Segunda secuencia (elige una y escribe su tabla de mensajes con el mismo formato):

- Llegada a recepción: parte de las pantallas "UI-R06 · Registro de llegada" y "UI-R06 · Registrar llegada y asignar técnico" del lienzo Recepción. Participantes: Recepcionista, Navegador, API Express, SQL Server.
- Venta en caja: parte de las pantallas "UI-K03 · Venta" y "UI-K04 · Tickets" del lienzo Caja. Participantes: Cajero, Navegador, API Express, SQL Server.

Ninguna de las dos tiene todavía rutas ni procedimientos en el contrato. No inventes nombres: escribe cada mensaje en palabras ("Registra la llegada") y márcalo "(pendiente de definir)".

### Cómo usar draw.io

1. Entra a https://app.diagrams.net. Si pregunta dónde guardar, elige "Device" (tu computadora); no necesitas cuenta. Elige "Create New Diagram" y luego "Blank Diagram".
2. Activa la biblioteca UML: abajo a la izquierda pulsa "+ More Shapes", marca "UML" y pulsa "Apply". En casos de uso usa las figuras "Actor" y "Use Case". En secuencia usa "Lifeline" para cada participante y flechas para los mensajes; para el `alt` usa la figura "Frame" de UML, escribe `alt` en su esquina, separa las ramas con líneas punteadas y pon la condición de cada rama entre corchetes, por ejemplo `[SLOT_TAKEN]`.
3. Para guardar sin comprimir: menú "File" > "Export as" > "XML...", desmarca "Compressed", pulsa "Export", elige "Device" y escribe el nombre exacto del archivo (ejemplo: `sequence-agendar-cita-es.xml`). Si tu versión no tiene "XML..." en "Export as": menú "File" > "Properties", desmarca "Compressed", pulsa "Apply" y guarda con "File" > "Save as" y un nombre que termine en `.xml`.
4. El navegador deja el archivo en tu carpeta de Descargas. Muévelo a `espanol/diagramas/casos-de-uso-es/` (casos de uso) o a `espanol/diagramas/secuencia-es/` (secuencias). Si la carpeta no existe, créala con ese nombre exacto.
5. Nombres: minúsculas, guiones, terminación `-es` y extensión `.xml`. Usa exactamente los de la sección 2.
6. Comprueba que no está comprimido: ábrelo en un editor de texto. Debes ver `<mxfile`, `<mxGraphModel>` y muchas líneas `<mxCell ...>` con los textos de tu diagrama. Si dentro de `<diagram ...>` solo hay un bloque largo de letras y números, está comprimido: repite el paso 3. Compáralo con `espanol/diagramas/dfd-context-es.xml`, que es un archivo ya aceptado.
7. Para seguir editando después: "File" > "Open from" > "Device", elige tu `.xml`, haz los cambios y vuelve a exportarlo como en el paso 3 con el mismo nombre, reemplazando el anterior.
8. NO exportes imágenes al repositorio. Si quieres ver una vista previa, hazla solo en tu computadora y no la subas.

## 6. Cómo probar

No hay servidor que probar en esta tarea. Comprueba esto desde la carpeta raíz del repositorio:

1. Cada `.xml` abre sin error en https://app.diagrams.net ("File" > "Open from" > "Device").
2. Cada `.xml` pasa la revisión del paso 6 de "Cómo usar draw.io" (se ven `<mxGraphModel>` y líneas `<mxCell`).
3. Revisa la lista de la sección 2 casilla por casilla.
4. Compara cada actor, caso de uso, participante y mensaje del diagrama con su tabla. Deben tener el mismo nombre.
5. Comprueba que los 10 códigos de error de tu tabla existen en el contrato. El comando debe mostrar las 10 líneas de `ErrorCode`.

macOS, Linux o Git Bash en Windows:

```bash
grep -n -E "SLOT_TAKEN|PENDING_WITH_SAME_DOCTOR|OUTSIDE_DOCTOR_SCHEDULE|TOO_SOON_48H|TOO_FAR_3_MONTHS|AGE_SPECIALTY_MISMATCH|DOCTOR_OR_SPECIALTY_INACTIVE|PATIENT_INACTIVE|VALIDATION_ERROR|INTERNAL_ERROR" app/shared/contract.ts
```

Windows PowerShell:

```powershell
Select-String -Path app/shared/contract.ts -Pattern "SLOT_TAKEN|PENDING_WITH_SAME_DOCTOR|OUTSIDE_DOCTOR_SCHEDULE|TOO_SOON_48H|TOO_FAR_3_MONTHS|AGE_SPECIALTY_MISMATCH|DOCTOR_OR_SPECIALTY_INACTIVE|PATIENT_INACTIVE|VALIDATION_ERROR|INTERNAL_ERROR"
```

6. Compara los números SQL y los estados HTTP de tu tabla con `app/server/errors.ts` (cada línea de `ERROR_TABLE` tiene `sqlNumber` y `status`).
7. Confirma que solo cambiaste tus archivos y que no hay imágenes: ejecuta `git status`. No debe aparecer ningún `.png`, `.svg` ni `.pdf`, ni nada fuera de la sección 4.

`npm run typecheck` y `npm run build` no aplican a tu rama porque no tocas `app/`.

## 7. Git para tu rama

Reglas generales y explicación paso a paso: sección 4 de `espanol/teammates/tasks/README.md`. Resumen: nunca hagas commit en `main`, trabaja solo en tu rama, no uses `rebase` ni `--force`, y si algo se rompe pregunta al dueño.

Primera vez:

```bash
git clone https://github.com/Migue198LG/Proyecto_Hospital.git
cd Proyecto_Hospital
git switch tarea-1-diagramas
```

Cada vez que empieces a trabajar (dentro de la carpeta `Proyecto_Hospital`):

```bash
git switch tarea-1-diagramas
git pull
```

Para traer cambios de `main` a tu rama:

```bash
git fetch origin
git merge origin/main
```

Si Git abre un editor pidiendo un mensaje para la fusión, deja el mensaje propuesto, guarda y cierra (en Vim: escribe `:wq` y pulsa Enter).

Guardar tu trabajo (commits pequeños, mensaje en español). Agrega con `git add` solo los archivos de la sección 4 que ya existen; si nombras uno que todavía no creaste, Git da un error y no agrega nada de esa línea. Ejemplo para el primer commit:

```bash
git add espanol/docs/diagrams/use-cases.md
git add espanol/docs/briefs/use-case-diagrams.md
git add espanol/diagramas/casos-de-uso-es/use-cases-general-es.xml
git status
git commit -m "Agregar diagrama general de casos de uso y sus tablas"
git push
```

Para los demás archivos usa la misma forma, un `git add` por archivo: `espanol/docs/diagrams/sequence-diagrams.md`, `espanol/docs/briefs/sequence-diagrams.md` y cada `.xml` de `espanol/diagramas/secuencia-es/`.

Antes del commit mira `git status`: si aparece algo que no está en la sección 4, no lo agregues. Nunca uses `git add -A` ni `git add .`, y nunca subas `.env`, `node_modules` o `dist`.

Pull Request: en https://github.com/Migue198LG/Proyecto_Hospital pulsa "Compare & pull request" en el aviso de tu rama (o "Pull requests" > "New pull request" y elige `tarea-1-diagramas`), con base `main`. Usa la plantilla de descripción de la sección 4 de `espanol/teammates/tasks/README.md`: qué entregas, cómo lo comprobaste (la lista de la sección 2) y qué pantallas de qué lienzo usaste. Pide que lo revise al menos otra persona; se une solo cuando esa revisión lo aprueba. Si tu PR toca un archivo que es de otro equipo, pregunta primero a ese equipo. Si hay un conflicto, conserva los dos cambios y vuelve a revisar. Si algo se rompe, no fuerces nada: pregunta al dueño.

## 8. Si usas IA

Si usas un chatbot: pégale el prompt de abajo, dale los archivos que debe leer, y nunca aceptes cambios en archivos fuera de tu lista ni librerías nuevas. Prueba todo tú en draw.io. No dejes que la IA invente reglas de negocio: las reglas vienen del lienzo y de esta guía. Una IA gratuita casi siempre dibuja mal en XML; es normal pedirle solo las tablas y armar el diagrama tú en draw.io.

Prompt para pegar:

```text
Trabajo en el proyecto Proyecto_Hospital (sistema web de un hospital, curso de Bases de Datos). Mi tarea es la Tarea 1: diagramas de casos de uso y de secuencia.

Lee primero, en este orden:
1. espanol/teammates/tasks/task-1-diagrams.md
2. app/shared/contract.ts y app/server/errors.ts
3. espanol/docs/briefs/template.md
4. espanol/docs/briefs/context-dfd.md y espanol/docs/diagrams/context-dfd.md (como ejemplo de formato)
5. espanol/diagramas/dfd-context-es.xml (como ejemplo de draw.io XML sin comprimir)

Solo puedes crear o modificar estos archivos:
- espanol/docs/briefs/use-case-diagrams.md
- espanol/docs/briefs/sequence-diagrams.md
- espanol/docs/diagrams/use-cases.md
- espanol/docs/diagrams/sequence-diagrams.md
- espanol/diagramas/casos-de-uso-es/*.xml
- espanol/diagramas/secuencia-es/*.xml

Prohibido: tocar app/, los archivos en inglés (docs/...), otros documentos, o agregar librerías o dependencias. No exportes imágenes (png, svg, pdf). No inventes actores, casos de uso, reglas, rutas, procedimientos ni códigos de error: todo sale de la guía y de app/shared/contract.ts. Todo el texto de los diagramas va en español; los nombres de rutas, códigos y procedimientos van tal como están. Las tablas mandan sobre el XML. Nunca escribas en un brief que se usó Claude Design.

Cuando termines, lista exactamente qué archivos creaste o cambiaste y qué preguntas quedan abiertas. Si cambiaste algo dentro de app/, deshazlo: esta tarea no toca app/.
```

Herramientas de Claude Code (solo si usas Claude Code con un plan de pago; pueden no estar en tu plan):

- Advisor (https://code.claude.com/docs/en/advisor): `/advisor opus` hace que Claude consulte un modelo más fuerte antes de elegir un enfoque, cuando se atora y antes de decir que terminó. Es experimental y cuenta contra los límites de tu plan.
- Pull requests con Claude Ship (https://claude.com/resources/articles/introducing-claude-ship): `/ship` sube la rama, abre el PR, lo revisa y trabaja los comentarios. Se anunció para Team y Enterprise en GitHub y puede no estar en tu plan; si no está, abre el PR a mano como en la sección 7. `/code-review` revisa tu diff actual antes del PR.
- Escaneo del código con Claude Security (https://code.claude.com/docs/en/claude-security): instala con `/plugin install claude-security@claude-plugins-official` y luego corre `/claude-security scan my branch` antes de abrir el PR. Necesita un plan de pago, gasta muchos tokens y nunca aplica parches automáticamente. En esta tarea no hay código ejecutable, así que normalmente no hace falta.

## 9. Errores comunes

- Dibujar primero y escribir las tablas después: se pierde la correspondencia. Las tablas van primero y mandan.
- Guardar el `.xml` comprimido: se ve como un bloque ilegible. Desmarca "Compressed" al exportar.
- Dejar el `.xml` en Descargas en vez de moverlo a su carpeta del repositorio.
- Subir imágenes (`.png`, `.svg`, `.pdf`) o exportaciones al repositorio: no se permite.
- Nombrar un caso de uso con un sustantivo ("Citas") en lugar de una acción ("Consultar mis citas"), o mezclar actores: el Cajero no cobra consultas y el Recepcionista no ve recetas.
- Olvidar una rama `alt` de la secuencia "Agendar cita" o inventar un código que no está en el contrato. Son 10, listados en la sección 5.
- Poner en la secuencia al Paciente hablando directo con la base de datos: el camino siempre es Navegador, API Express, SQL Server (la aplicación solo ejecuta procedimientos y lee vistas y funciones, D-51).
- Escribir en el brief que se usó Claude Design: en esta tarea se usa draw.io, y "Resultado" dice "pendiente" hasta que exista un `.xml`.
- Copiar el mismo caso de uso en dos roles sin que aparezca en los dos lienzos, o llamar `Inicio` a todo. Cita el título exacto de la pantalla en la tabla.
- Editar archivos fuera de la sección 4 o usar `git add -A`.
