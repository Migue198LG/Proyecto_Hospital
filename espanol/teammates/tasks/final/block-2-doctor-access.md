# Entrega final, bloque 2: front del médico y pantallas de acceso

Lee este archivo completo antes de empezar. Si algo no está aquí, no lo inventes: pregúntale al responsable del proyecto.

> **Obligatorio: antes de escribir código, lee [front-quality.md](../front-quality.md).** El HTML es solo un cascarón y toda la interfaz se construye en módulos TypeScript tipados. Un PR que rompa esa guía no se fusiona.

## 1) Resumen

- Qué construyes: todas las páginas del lienzo "Médico" y todas las páginas del lienzo "Acceso al sistema", en su versión final.
- Rama: `final-2-medico-acceso`. La crea el responsable a partir de `main`; hasta que el responsable la anuncie, no existe en GitHub. No la crees tú.
- De qué dependes:
  - De los módulos de API del responsable. Para cada módulo, el responsable publica primero el contrato (tipos en `app/shared/contract.ts` y rutas) con datos simulados (`USE_MOCKS=true`), así nunca esperas a la base de datos. Después las mismas rutas responden con datos reales.
  - M1 Identidad (inicio de sesión y sesiones, SPEC-009 y SPEC-004): las pantallas de acceso, el encabezado del médico y `Cerrar sesión`, y en "Mi perfil" los cambios de contacto y de contraseña.
  - M2 Personas, expedientes y horarios: el registro del paciente y "Active su cuenta" (SPEC-010, SPEC-008), y los datos y el horario semanal del médico en "Mi perfil" (SPEC-011).
  - M3 Pago y ciclo de vida de la cita: las solicitudes de cancelación del médico (SPEC-014).
  - M4 Llegada y no-shows: el estado de llegada en la agenda y en "Consultas" (SPEC-005).
  - M5 Consulta, receta y seguimiento: agenda, consultas, consulta con autoguardado y cierre, expediente, recetas, consulta incompleta (SPEC-002, SPEC-006; D-30, RN-45).
  - M6 Servicios: los resultados de servicios que se muestran de solo lectura en la consulta y el expediente.
  - La base de la segunda entrega: el front de demostración, la página `medico.html` existente (agenda provisional) y la etiqueta de etapa.
- Quién depende de ti:
  - El bloque 1 (paciente) usa tus pantallas de inicio de sesión y "Crear cuenta" para su flujo de ingreso.
  - El bloque 3 (recepción y caja) usa tu pantalla "Disponible solo desde la red del hospital" como modelo de su propio estado de solo red.
  - El bloque 4 (administración y documentación) documenta lo que construyes.
- Fecha de entrega: la anuncia el responsable. Abre tu PR pronto (borrador) y termina pantalla por pantalla.

## 2) Qué entregas

Reglas para todas las pantallas:

- [ ] La pantalla sigue la página de su lienzo: mismas secciones, mismos textos en español, mismos estados. Cada tablero del lienzo tiene un botón "Tweaks" con una lista "Estado de ejemplo"; cada valor que se lista abajo para una página es un estado que tu pantalla debe poder mostrar.
- [ ] Los textos con un número en el lienzo son ejemplos de una cantidad o una hora: `Tiene 1 consulta por cerrar` o `Revise 7 datos antes de continuar` muestran el número real; `Guardado a las 10:41 a. m.` muestra la hora real.
- [ ] Cuando la pantalla está terminada y revisada, pides al responsable en la descripción del PR que agregue su ruta a `FINAL_PAGES` en `app/web/src/ui/layout.ts`, para que su etiqueta junto al nombre del hospital pase de `Provisional` a `Final`. Tú nunca editas `layout.ts`.
- [ ] Funciona a 320 px, solo con teclado, con etiqueta en cada campo y con foco visible.
- [ ] El HTML es un cascarón vacío, no hay `innerHTML`, ni `any`, ni `fetch` fuera de `api.ts` ([front-quality.md](../front-quality.md)).

Cada página del lienzo tiene un nombre en la lista de páginas del lienzo y un título de tablero. Abajo se citan los dos como "nombre de la página" / tablero "título del tablero".

### 2.1 Lienzo "Médico" (todas las páginas)

Toda página del médico: el encabezado con el nombre y el identificador del médico, el menú `Agenda`, `Consultas`, `Recetas`, `Solicitudes de cancelación`, `Mi perfil` y `Cerrar sesión`. El encabezado es del responsable (`renderHeader` en `layout.ts`, M1); tú no lo construyes, lo pides al responsable en tu PR. Toda página del médico tiene también el estado de solo red (estado de ejemplo `fuera de la red del hospital`): cuando el servidor responde `OUTSIDE_HOSPITAL_NETWORK`, la página muestra el título `Disponible solo desde la red del hospital`, los dos párrafos del lienzo e `Intentar de nuevo`, sin contenido de pacientes ni clínico.

- [ ] **UI-D01 · Agenda** (página "Agenda y consulta · 1 · Agenda" / tablero "UI-D01 · Agenda"), archivo existente `medico.html`. API: M5 (agenda), M4 (estado de llegada).
  - Selector `Hoy` y `Semana`; la semana tiene `Esta semana` y `Semana siguiente`.
  - Solo se lista lo que falta por atender, en orden de hora; cada fila muestra hora, paciente, folio de la cita, la marca `Sin costo` en citas de seguimiento o reposición, el estado de llegada o de consulta, y su enlace (`Ir a consultas`, o `Ver solicitud` cuando la cita tiene una solicitud de cancelación).
  - La siguiente consulta lista para iniciar va marcada `Siguiente: lista para iniciar` (en "Consultas" va marcada igual).
  - El aviso `Tiene 1 consulta por cerrar` (con el paciente, la fecha y el límite) aparece cuando una consulta pasó sus dos horas; su enlace `Ir a consultas` abre "Consultas".
  - La sección "Qué significa cada estado" lista los estados (`Pendiente de llegada`, `Llegada registrada`, `Siguiente`, `Sin costo`, `En curso`, `Por cerrar`).
  - Estados de ejemplo: `normal`, `hoy sin consultas pendientes` (estado vacío `No tiene consultas pendientes hoy`), `fuera de la red del hospital`.
  - El médico nunca registra llegadas ni inasistencias aquí.
- [ ] **UI-D02 · Consultas** (página "Agenda y consulta · 2 · Consultas" / tablero "UI-D02 · Consultas"), archivo nuevo `medico-consultas.html`. API: M5, M4 (estado de llegada).
  - Aviso de `consulta por cerrar` con el texto del límite de 24 horas.
  - Filtro: `Paciente o folio de cita`, `Estado`, `Desde`, `Hasta`.
  - Sección `Hoy` (todas las de hoy, también las atendidas) y sección `Anteriores`.
  - Una fila muestra `Iniciar consulta` solo cuando recepción registró la llegada; si no, el texto del estado.
  - Estados vacíos `Ninguna consulta de hoy coincide con el filtro.` y `Ninguna consulta anterior coincide con el filtro.`
  - Nota al pie: una consulta en curso solo la ve el médico asignado.
  - Estados de ejemplo: `normal`, `llegada aún no registrada`, `sin consultas por cerrar`, `plazo de 24 horas vencido`, `fuera de la red del hospital`.
- [ ] **UI-D02 · Consulta** (página "Agenda y consulta · 3 · Consulta" / tablero "UI-D02 · Consulta"), archivo nuevo `medico-consulta.html`. API: M5 (consulta), M6 (resultados de servicios). Es la pantalla más difícil; lee la sección 5.3.
  - Panel del paciente: alergias (`Reportado por el paciente` y `Registrado en consulta` como fuentes separadas), padecimientos (`Padecimientos`), enlace `Ver el panel completo del paciente`.
  - Antecedentes de solo lectura: las últimas 3 consultas atendidas, un selector de fecha `Ver otras consultas` y la receta elegida con `Descargar PDF`.
  - Resultados de servicios de solo lectura: los últimos 3 servicios, un selector de fecha y el resultado con `Descargar PDF`.
  - Sección `Receta en curso` con: `Peso y estatura`, `Alergias registradas en consulta (opcional)`, `Hallazgos y diagnóstico` (`Diagnóstico` y `Tratamiento` son obligatorios), `Medicamentos` (líneas de texto con indicaciones, agregar y `Quitar`), `Servicios` (líneas de texto; no se vinculan al catálogo ni se reservan aquí, D-77), `Observaciones` y `Resultado de la consulta` (obligatorio).
  - El indicador de guardado, `Guardar ahora` y los estados de guardado de la sección 5.3.
  - `Cerrar consulta y emitir receta` y `No se pudo completar` (diálogo con `Motivo administrativo (obligatorio)` y `Atención brindada (obligatorio)`: `Sin atención` o `Atención parcial`).
  - Después del cierre: la receta emitida de solo lectura, con su descarga.
  - Aviso `Consulta por cerrar.` cuando pasaron las dos horas; estado "plazo de 24 horas vencido" cuando terminó la ventana.
  - Diálogo `¿Salir con cambios sin guardar?`.
  - Estados de ejemplo: `guardado`, `guardando`, `no se pudo guardar`, `conflicto con otra pestaña`, `guardado rechazado fuera de la red`, `cierre bloqueado por campos faltantes`, `aviso al salir sin guardar`, `confirmar cierre`, `cerrada`, `consulta por cerrar`, `plazo de 24 horas vencido`, `declarar incompleta`, `declarada incompleta`, `fuera de la red del hospital`.
- [ ] **UI-D03 · Expediente** (página "Agenda y consulta · 4 · Expediente" / tablero "UI-D03 · Expediente"), archivo nuevo `medico-expediente.html`. API: M5, M6 (resultados de servicios).
  - Solo lectura. Secciones: `Datos del paciente`, `Alergias, estatura y peso` (cada valor muestra quién lo registró y cuándo; el más reciente es el vigente), `Consultas`, `Resultados de servicios`.
  - Enlace `Volver a la consulta`.
  - La nota final: este expediente no se modifica aquí.
  - Estados de ejemplo: `con antecedentes y resultados`, `sin antecedentes`, `fuera de la red del hospital`.
- [ ] **UI-D04 · Recetas** (página "Agenda y consulta · 5 · Recetas" / tablero "UI-D04 · Recetas"), archivo nuevo `medico-recetas.html`. API: M5.
  - Búsqueda por `Folio, paciente o cita`, filtros `Desde` y `Hasta`, tabla `Historial de recetas` con `Ver receta`.
  - Estados vacíos `Ninguna receta coincide con la búsqueda.` y `Aún no ha emitido recetas` (estado de ejemplo `sin recetas emitidas`).
  - Estados de ejemplo: `normal`, `sin recetas emitidas`, `fuera de la red del hospital`.
- [ ] **UI-D04 · Receta** (página "Agenda y consulta · 6 · Receta" / tablero "UI-D04 · Receta"), archivo nuevo `medico-receta.html` (el bloque 1 es dueño de `receta.html`, la receta del paciente). API: M5.
  - La receta emitida, de solo lectura: folio, paciente, fecha, peso y estatura, diagnóstico, tratamiento, medicamentos, servicios, observaciones, `Descargar PDF`.
  - La nota: una receta emitida es definitiva; el sistema no la envía por correo (D-76).
  - Estados de ejemplo: `normal`, `fuera de la red del hospital`.
- [ ] **UI-D05 · Mi perfil** (página "Perfil y solicitudes · 1 · Mi perfil" / tablero "UI-D05 · Mi perfil"), archivo nuevo `medico-perfil.html`. API: M2 (datos y horario, SPEC-011), M1 (contacto y contraseña, SPEC-009).
  - Identificador institucional de solo lectura con `Leer más` / `Leer menos`; datos del médico de solo lectura; tabla del horario semanal (`Día`, `Turno`, `Horario`, `Consultorio`).
  - Contacto editable: `Correo de contacto` y `Teléfono`, cada uno con `Editar`, `Guardar`, `Cancelar` y su propio texto de error.
  - `Cambiar contraseña` con `Contraseña actual`, `Nueva contraseña`, `Confirmar nueva contraseña`.
  - Estado de carga, y `No se pudo cargar su perfil.` con `Intentar de nuevo`.
  - Estados de ejemplo: `normal`, `contacto guardado`, `correo no válido`, `contraseña cambiada`, `contraseña actual incorrecta`, `contraseñas no coinciden`, `no se pudo cargar`, `fuera de la red del hospital`.
- [ ] **UI-D06 · Solicitudes de cancelación** (página "Perfil y solicitudes · 2 · Solicitudes de cancelación" / tablero "UI-D06 · Solicitudes de cancelación"), archivo nuevo `medico-solicitudes.html`. API: M3 (SPEC-014).
  - Explicación: el médico no cancela, envía una solicitud y recepción decide.
  - `Próximas citas` con `Solicitar cancelación` o `Ver solicitud` en cada fila.
  - El diálogo con `Motivo (obligatorio)`, `Enviar solicitud`, `Volver`.
  - `Mis solicitudes` con el filtro `Estado` (`Todas`, `Pendientes`, `Aprobadas`, `Rechazadas`).
  - Errores: la consulta ya empezó (la solicitud no se envía) y `No se pudieron cargar sus citas ni sus solicitudes.`
  - Estados de ejemplo: `normal`, `solicitud enviada`, `falta el motivo`, `solicitud aprobada`, `solicitud rechazada`, `la consulta ya empezó`, `sin solicitudes`, `no se pudo cargar`, `fuera de la red del hospital`.
- [ ] **UI-D06 · Solicitud de cancelación** (página "Perfil y solicitudes · 3 · Solicitud de cancelación" / tablero "UI-D06 · Solicitud de cancelación"), archivo nuevo `medico-solicitud.html`. API: M3 (SPEC-014).
  - Detalle: los datos de la cita, `Su solicitud` (fecha de envío, motivo) y `Respuesta de recepción` (pendiente, aprobada con quién respondió, o rechazada con el motivo).
  - La nota de que una solicitud enviada no se puede retirar.
  - Estados de ejemplo: `normal`, `fuera de la red del hospital`.
- [ ] Los enlaces del menú del médico funcionan entre estas páginas. Pides los enlaces al responsable en `layout.ts` (ver sección 4).

### 2.2 Lienzo "Acceso al sistema" (todas las páginas)

- [ ] **UI-C01 · Iniciar sesión** (página "2 · Iniciar sesión" / tablero "UI-C01 · Iniciar sesión"), archivo nuevo `login.html`. API: M1 (SPEC-009, SPEC-004).
  - Un solo campo que acepta el correo del paciente o un identificador del personal (por ejemplo `DOC-CAR-00001`); la pantalla reconoce el identificador del personal por su formato y cambia la etiqueta del campo.
  - Campo de contraseña con el aviso `Bloq Mayús está activado`.
  - Botón `Iniciar sesión` y enlace `Crear cuenta`.
  - Toda falla muestra una sola alerta con `Ver qué hacer`. Los casos del lienzo ("Al presionar «Iniciar sesión»"): `correo o contraseña incorrectos (paciente)`, `identificador o contraseña incorrectos (personal)`, `correo con formato inválido`, `identificador con formato inválido`, `cuenta desactivada (paciente)`, `cuenta desactivada (personal)`, `rol no autorizado`, `solo red del hospital`, `falla general`.
  - Una cuenta que no existe y una contraseña incorrecta muestran el mismo mensaje. Nunca reveles si una cuenta existe.
  - Tras un inicio de sesión correcto, la página va al inicio del rol.
- [ ] **UI-C02 · Crear cuenta de paciente** (página "3 · Crear cuenta de paciente" / tablero "UI-C02 · Crear cuenta de paciente"), archivo nuevo `crear-cuenta.html`. API: M2 (SPEC-010, SPEC-008).
  - Tres secciones: `Sus datos` (nombre, fecha de nacimiento como día / mes / año, CURP, teléfono opcional), `Datos para entrar` (correo, contraseña, confirmar contraseña), `Datos de salud (opcional)` (alergias con `Quitar` y agregar, estatura en cm, peso en kg).
  - El resumen de errores `Revise 7 datos antes de continuar` al enviar con errores (con el número real de errores).
  - Estados de duplicado: CURP ya registrada y correo ya registrado, cada uno con salida a `Iniciar sesión`.
  - El bloque `¿Fue menor vinculado a un tutor y ya cumplió 18 años?` / `Active su cuenta`: la persona escribe solo la CURP y recibe un resultado (`cuenta activable`, `CURP no encontrada`, `CURP con cuenta`, `aún no cumple 18`, `no fue menor vinculado`); si se puede activar, nombre y fecha de nacimiento llegan bloqueados desde el expediente.
  - El estado de éxito con `Iniciar sesión`.
  - Estados de ejemplo: `adulto nuevo` y `menor vinculado que cumplió 18`; `formulario`, `con errores`, `CURP ya registrada`, `correo ya registrado`, `cuenta creada`.
- [ ] **UI-C03 · Disponible solo desde la red del hospital** (página "4 · Solo red del hospital" / tablero "UI-C03 · Disponible solo desde la red del hospital"), archivo nuevo `solo-red.html`. API: M1.
  - Título, explicación, ayuda y nota; botones `Iniciar sesión de nuevo`, `Intentar de nuevo`, `Volver a iniciar sesión`, `Ir al inicio del hospital`, según el caso (estados de ejemplo `fuera de la red`, `la sesión salió de la red`, `sesión vencida`).
  - Sin contenido de pacientes ni clínico. Ningún mensaje menciona una VPN, direcciones IP ni una forma de eludirlo.
  - El mismo estado se muestra dentro de las páginas del médico (2.1): constrúyelo una vez como componente en `app/web/src/acceso/solo-red/components/` e impórtalo desde las páginas del médico.
- [ ] **Inicio público del hospital** (página "1 · Inicio del hospital" / tablero "Inicio público del hospital (vista propuesta, sin identificador UI)"), archivo nuevo `publico.html`. API: la ruta de catálogo que ya existe.
  - Portada, `Agendar cita`, `Especialidades`, `Su visita`, `Preguntas`, botones `Iniciar sesión` y `Crear cuenta`, la línea de tiempo de tres pasos, las especialidades y algunos servicios con precios, y las preguntas frecuentes.
  - Las especialidades vienen de `api.specialties()`. Todavía no hay una ruta de servicios con precios: pídesela al responsable (issue o chat). Mientras no exista, deja fuera esa lista y dilo en el PR; nunca escribas precios en el código.
  - Es una vista propuesta. El bloque 1 es dueño de `index.html` (el inicio del paciente). Pregunta al responsable en tu PR si `index.html` pasa a ser este inicio público; mientras responde, constrúyelo como `publico.html`.

## 3) Mapa de recursos

Clave: LEES = solo lo lees; EDITAS = el archivo existe y lo cambias; CREAS = lo creas tú. Los documentos de `docs/`, `plans/`, `specs/` y `teammates/` tienen su versión en español en `espanol/`, con la misma ruta.

```text
Proyecto_Hospital/
├── teammates/tasks/
│   ├── README.md                                   LEES (Git para principiantes, sección 4)
│   ├── front-quality.md                            LEES (obligatorio)
│   ├── setup-demo.md                               LEES (cómo arrancar la demostración)
│   └── final/
│       ├── README.md                               LEES (guía común de los cuatro bloques)
│       └── block-2-doctor-access.md                LEES (este archivo)
├── plans/
│   ├── 2026-12-01-post-entrega-plan.md             LEES (orden de módulos M0 a M9)
│   └── 2026-11-30-artifact-alignment.md            LEES (diferencias entre documentos y lienzos)
├── docs/
│   ├── 00-context.md                               LEES (D-03, D-09, D-27, D-30, D-36, D-41, D-43, D-55, D-57, D-64, D-65, D-76, D-77, D-81, D-85, D-86, D-87)
│   ├── 03-business-rules.md                        LEES (RN-45, RN-08, RN-40, RN-41, RN-43)
│   └── 04-view-design.md                           LEES (UI-D01 a UI-D06, UI-C01 a UI-C03)
├── specs/
│   ├── 002-consultation-service-order.md           LEES (cierre de la consulta y receta, M5)
│   ├── 004-authentication-and-staff-identifiers.md LEES (M1)
│   ├── 005-check-in-and-consultation-no-show.md    LEES (M4)
│   ├── 006-incomplete-consultation-follow-up.md    LEES (M5)
│   ├── 008-minor-adult-account-transition.md       LEES ("Active su cuenta", M2)
│   ├── 009-sessions-and-login.md                   LEES (M1)
│   ├── 010-patient-registration-profile-and-minors.md  LEES (UI-C02, M2)
│   ├── 011-reception-records-staff-and-schedules.md    LEES (datos y horario de UI-D05, M2)
│   └── 014-doctor-cancellation-request.md          LEES (UI-D06, M3)
└── app/
    ├── README.md                                   LEES (cómo arrancar la app, con datos simulados o con la base)
    ├── shared/contract.ts                          LEES (tipos; los edita el responsable)
    ├── .env.example                                LEES (se copia a .env)
    └── web/
        ├── medico.html                             EDITAS (cascarón vacío)
        ├── medico-consultas.html, medico-consulta.html,
        │   medico-expediente.html, medico-recetas.html,
        │   medico-receta.html, medico-perfil.html,
        │   medico-solicitudes.html, medico-solicitud.html   CREAS (páginas del médico)
        ├── login.html, crear-cuenta.html,
        │   solo-red.html, publico.html             CREAS (páginas de acceso)
        └── src/
            ├── medico/                             EDITAS y CREAS (la agenda existe en main.ts, state.ts, view.ts, errors.ts, components/; agrega una carpeta por página nueva: consultas/, consulta/, expediente/, recetas/, receta/, perfil/, solicitudes/, solicitud/)
            ├── acceso/                             CREAS (login/, crear-cuenta/, solo-red/, publico/)
            ├── api.ts                              LEES (el responsable agrega las funciones de cada módulo)
            ├── shared/session.ts                   LEES
            ├── ui/dom.ts, ui/format.ts, ui/layout.ts   LEES
            └── style.css                           LEES
```

Lienzos (cualquiera con el enlace puede abrirlos):

- Lienzo "Médico": https://claude.ai/artifact/SD2PN1P8pCoCyiKAjTuNaK
  - Páginas: "Agenda y consulta · 1 · Agenda", "Agenda y consulta · 2 · Consultas", "Agenda y consulta · 3 · Consulta", "Agenda y consulta · 4 · Expediente", "Agenda y consulta · 5 · Recetas", "Agenda y consulta · 6 · Receta", "Perfil y solicitudes · 1 · Mi perfil", "Perfil y solicitudes · 2 · Solicitudes de cancelación", "Perfil y solicitudes · 3 · Solicitud de cancelación" (tableros "UI-D01 · Agenda" a "UI-D06 · Solicitud de cancelación", como en 2.1).
- Lienzo "Acceso al sistema": https://claude.ai/artifact/5DzMRsfDjJ6bsXF8iJKbFs
  - Páginas: "1 · Inicio del hospital", "2 · Iniciar sesión", "3 · Crear cuenta de paciente", "4 · Solo red del hospital" (tableros como en 2.2).
- Lienzo "Paciente" (solo para las reglas de diseño, tablero "Sistema de diseño «Clínica blanca» v0.1"): https://claude.ai/artifact/DFqbpBbSnn6oLRH2TwskfW
- Otros lienzos (no los necesitas): Recepción https://claude.ai/artifact/TpS1Z9a4JkWbKbaWudBia1, Caja https://claude.ai/artifact/KF6iydpHsD476EmiScq8eu, Administración https://claude.ai/artifact/EG3eq7m97wTZwZd4n4pmAL.

Documentos (enlaces desde esta carpeta):

- [Git para principiantes](../README.md) y [guía común de los bloques finales](README.md)
- [Guía de calidad del front](../front-quality.md), [preparación de la demostración](../setup-demo.md) y [README de la app](../../../../app/README.md)
- [Plan posterior a la entrega: orden de módulos](../../../plans/2026-12-01-post-entrega-plan.md)
- [Plan de alineación con los lienzos](../../../plans/2026-11-30-artifact-alignment.md)
- [Decisiones D-*](../../../docs/00-context.md)
- [Reglas de negocio](../../../docs/03-business-rules.md)
- [Diseño de vistas UI-D01 a UI-D06 y UI-C01 a UI-C03](../../../docs/04-view-design.md)
- [Contrato de la API](../../../../app/shared/contract.ts) y [cliente de la API](../../../../app/web/src/api.ts)

Regla de oro (D-86): los lienzos son la fuente de lo que se construye. Si un documento y un lienzo no coinciden, sigue el lienzo y avisa al responsable.

## 4) Archivos que puedes tocar y los que NO

Solo puedes tocar:

- `app/web/medico.html` y las páginas nuevas del médico: `medico-consultas.html`, `medico-consulta.html`, `medico-expediente.html`, `medico-recetas.html`, `medico-receta.html`, `medico-perfil.html`, `medico-solicitudes.html`, `medico-solicitud.html` (todas en `app/web/`).
- Las páginas de acceso: `app/web/login.html`, `crear-cuenta.html`, `solo-red.html`, `publico.html`.
- `app/web/src/medico/**` y `app/web/src/acceso/**` (crea ahí todos los `.ts` y carpetas que necesites).

NO toques (solo cambian con un PR revisado del responsable):

- `app/server/**`, `app/shared/contract.ts`, `app/web/src/api.ts`, `app/web/src/ui/**` (`dom.ts`, `format.ts`, `layout.ts`), `app/web/src/style.css`, `app/web/src/shared/session.ts`, `app/vite.config.ts`, `app/package.json`, `espanol/DB/**` y los documentos en inglés de `docs/`.
- Páginas y carpetas de otros bloques: `index.html`, `agendar.html`, `comprobante.html`, `mis-citas.html` y las páginas nuevas del paciente como `receta.html` (bloque 1); `recepcion.html`, `caja.html` y sus páginas nuevas (bloque 3); `admin.html` y sus páginas nuevas (bloque 4).
- Cualquier librería npm nueva. El stack es HTML + Tailwind CSS v4 + TypeScript (D-85).

Cosas que pides al responsable en la descripción del PR o en el chat. Nunca las hagas tú:

- Agregar cada página nueva a `app/vite.config.ts` (si no, `npm run build` no la incluye).
- El encabezado del médico y los enlaces del menú (`Agenda`, `Consultas`, `Recetas`, `Solicitudes de cancelación`, `Mi perfil`, `Cerrar sesión`) y el enlace de inicio de sesión en `app/web/src/ui/layout.ts`.
- Cambiar la etiqueta de etapa de cada página terminada a `Final` (`FINAL_PAGES` en `layout.ts`).
- Un campo o ruta nuevos de la API: abre un issue o escribe en el chat con la pantalla, el campo y un ejemplo. El responsable actualiza `contract.ts` y los datos simulados. Tú nunca editas archivos del servidor.

## 5) Paso a paso

Idioma: el texto que ve la persona va en español; el código, los nombres y los comentarios del código van en inglés. La primera línea de todo `.ts` nuevo es `// Owner: team front-2 (doctor and access). Other teams change this file only through a reviewed PR.`

### 5.1 Prepara el entorno

1. Instala Node.js 20 o superior (LTS) y Git.
2. Sigue [setup-demo.md](../setup-demo.md) y usa los comandos de las secciones 6 y 7.
3. Abre `http://localhost:5173/medico.html`. Verás la agenda provisional de la segunda entrega. Es tu punto de partida.
4. Abre los dos lienzos y lee una por una sus páginas (sección 3).
5. Deja `USE_MOCKS=true` en `app/.env` hasta que el responsable anuncie que un módulo ya está activo.

Construye una página a la vez. Cada página tiene su carpeta con `main.ts`, `state.ts`, `view.ts`, `errors.ts` y `components/`, como en [front-quality.md](../front-quality.md); en tu bloque la carpeta va dentro de `src/medico/` o `src/acceso/`, así que el cascarón carga, por ejemplo, `<script type="module" src="/src/medico/consulta/main.ts"></script>` o `/src/acceso/login/main.ts`. Para las páginas del médico, reutiliza lo que ya existe en `src/medico/` (filtros, títulos de error, manejo de estado) en lugar de copiarlo.

### 5.2 Diseño visual ("Clínica blanca")

Reglas obligatorias (están en el tablero "Sistema de diseño «Clínica blanca» v0.1" del lienzo "Paciente"):

- Fondo blanco, menta solo para acciones y el lugar actual, ámbar solo como texto de urgencia, rojo oscuro para errores, morado de referencia solo para las referencias de receta.
- Sin tarjetas, sombras, degradados ni emojis. Horas en formato de 12 horas (`9:00 a. m.`). Importes como `$850.00 MXN`. Los textos largos de ayuda van bajo `Leer más` / `Leer menos`.
- Usa los tokens del tema de Tailwind de `style.css`, nunca colores hexadecimales en TypeScript.
- Etiqueta en cada campo, `fieldset` y `legend` para los grupos, errores enlazados con `aria-describedby`, foco visible, 320 px.

### 5.3 El autoguardado de la consulta (UI-D02 · Consulta)

Este es el comportamiento que debes reproducir (D-30, RN-45; SPEC-002). Lee estas reglas antes de escribir código. Compara cada estado con los estados de ejemplo del tablero "UI-D02 · Consulta".

1. La consulta en curso es la receta en su estado en curso. Se guarda en el servidor mientras el médico escribe. No es un borrador de receta: no se emite, no se envía, el paciente no la ve y la caja no la ve. Solo la ve el médico asignado.
2. La pantalla guarda un número de `revision` que da el servidor. Cada guardado envía los campos y la última revisión que la pantalla conoce. El servidor responde con la revisión nueva. La ruta y los nombres de los campos vienen del contrato que el responsable publica en M5; no los inventes.
3. El guardado empieza solo unos segundos después de que el médico deja de escribir (unos 3 segundos). El botón `Guardar ahora` guarda de inmediato.
4. Un indicador de guardado siempre está visible y se anuncia con `aria-live="polite"` (un solo elemento creado una vez en `main.ts`). Estos son sus estados y los textos exactos:
   - Guardado: `Guardado a las 10:41 a. m.` (la hora real, en formato de 12 horas, de la respuesta del servidor) con `Se guarda en el servidor mientras escribe.`
   - Cambios sin guardar: `Cambios sin guardar` con `Se guardarán en unos segundos.`
   - Guardando: `Guardando…`
   - Falla: `No se pudo guardar`, con el texto `Sus cambios siguen en esta pantalla. Intente de nuevo; mientras tanto no puede cerrar la consulta.` y el botón `Intentar de nuevo`.
   - Conflicto de revisión: `No se guardó: hay una versión más reciente`, con el texto del lienzo: la consulta se guardó a esa hora en otra pestaña o equipo, no se sobrescribió nada, y el médico debe copiar lo que escribió antes de cargar la versión más reciente, porque lo que escribió aquí no se guardó y se reemplazará. El botón es `Cargar la versión más reciente`. Nunca sobrescribas en silencio.
   - Rechazado fuera de la red: ver el punto 5.
5. Un guardado rechazado porque el equipo salió de la red del hospital (`OUTSIDE_HOSPITAL_NETWORK`) muestra `No se pudo guardar. Disponible solo desde la red del hospital`, el texto que pide volver a conectarse a la red del hospital e `Intentar de nuevo`. El cierre sigue bloqueado y no se muestra nada que no estuviera ya en pantalla.
6. El botón `Cerrar consulta y emitir receta` se marca con `aria-disabled="true"` (no con `disabled`, para que conserve el foco) mientras un guardado está pendiente o falló, después de un conflicto, fuera de la red, o mientras `Diagnóstico`, `Tratamiento` o `Resultado de la consulta` estén vacíos. El motivo se escribe junto al botón y se enlaza con `aria-describedby`, con los textos del lienzo: `Para cerrar, complete: …` (los campos que faltan), `Para cerrar, cargue la versión más reciente.`, `Para cerrar, vuelva a la red del hospital y guarde.`, `Para cerrar, el último cambio debe estar guardado.` Si el médico lo presiona con campos faltantes, la pantalla muestra los errores de campo obligatorio y mueve el foco al primero; si el último cambio no está guardado, muestra el motivo y no cierra.
7. El cierre es explícito y atómico. La pantalla pide confirmación (`¿Cerrar la consulta y emitir la receta?`), envía una sola solicitud de cierre y espera. Si tiene éxito, muestra la receta emitida de solo lectura con su descarga. Si falla, la consulta sigue abierta y nada cambia. Nunca la marques como cerrada antes de que el servidor responda.
8. `No se pudo completar` abre un diálogo con `Motivo administrativo (obligatorio)` (sin datos clínicos) y `Atención brindada (obligatorio)`: `Sin atención` o `Atención parcial`. Al enviar, la cita muestra `Atención incompleta` y no se emite receta (D-81).
9. Si el médico sale con cambios sin guardar, aparece el diálogo `¿Salir con cambios sin guardar?` con `Quedarme en la consulta` y `Salir sin guardar`. Usa también el aviso del navegador al cerrar la pestaña.
10. Si pasaron las dos horas, la pantalla muestra `Consulta por cerrar.` con el límite (24 horas después del inicio). Si el límite pasó, la consulta queda incompleta y la pantalla es de solo lectura con esa explicación (D-57).
11. Prueba cada estado con los datos simulados. Pregunta al responsable cómo forzar cada respuesta simulada (falla, conflicto, solo red) en M5; mientras tanto, construye los estados a partir de los tipos y pruébalos con un cambio temporal en tu propio código que deshaces antes del commit.

### 5.4 Orden de trabajo

Sigue el orden de los módulos del responsable. Empieza cada módulo con los datos simulados. Cuando el responsable anuncie que el módulo está activo, pon `USE_MOCKS=false` en tu equipo solo si el responsable te dice cómo (ver [app/README.md](../../../../app/README.md)) y prueba de nuevo.

1. **M1 Identidad** (pantallas de acceso, SPEC-009 y SPEC-004).
   1. Construye primero `solo-red.html` (UI-C03): es una pantalla pequeña y las páginas del médico reutilizan su componente.
   2. Construye `login.html` (UI-C01) con todos los estados de falla. Mientras M1 no esté activo, el responsable mantiene actores de demostración (D-87): la pantalla puede llamar al inicio de sesión simulado que el responsable publique; no guardes tú una contraseña ni un token en el navegador.
   3. Construye `publico.html` (el inicio público), con las especialidades de `api.specialties()` (sección 2.2).
   4. En las páginas del médico, cambia el selector del médico de demostración por el médico con sesión iniciada cuando el responsable lo anuncie. `Cerrar sesión` está en el encabezado del responsable; prueba que funciona desde cada página del médico y avisa al responsable si no.
2. **M2 Personas, expedientes y horarios** (SPEC-010, SPEC-008, SPEC-011).
   1. Construye `crear-cuenta.html` (UI-C02) con sus tres secciones y el flujo "Active su cuenta".
   2. Construye `medico-perfil.html` (UI-D05): datos y tabla del horario. La edición de contacto y el cambio de contraseña usan rutas de M1 (SPEC-009); constrúyelos con los datos simulados de M1.
   3. Muestra el horario tal como lo devuelve el servidor; nunca lo calcules.
3. **M3 Pago y ciclo de vida de la cita** (solicitudes de cancelación, SPEC-014).
   1. Construye `medico-solicitudes.html` (UI-D06) y `medico-solicitud.html`.
   2. Prueba el error "la consulta ya empezó": la solicitud no se envía y nada cambia.
4. **M4 Llegada y no-shows** (estado de llegada, SPEC-005).
   1. Amplía `medico.html` (UI-D01) con los estados de llegada. La ruta `GET /api/staff/doctor-agenda` ya existe con datos simulados; el responsable amplía su contrato.
   2. Construye `medico-consultas.html` (UI-D02 · Consultas) con filtros, secciones de hoy y anteriores, e `Iniciar consulta` solo cuando la llegada está registrada.
5. **M5 Consulta, receta y seguimiento** (SPEC-002, SPEC-006 y el comportamiento de D-30).
   1. Termina `medico.html`: `Hoy` y `Semana`, `En curso`, `Por cerrar`, `Sin costo`, el aviso de la consulta por cerrar y la leyenda de estados.
   2. Construye `medico-consulta.html` siguiendo la sección 5.3.
   3. Construye `medico-expediente.html` (UI-D03) y `medico-recetas.html` / `medico-receta.html` (UI-D04).
   4. Prueba el cierre, la declaración de consulta incompleta, el conflicto, la falla de guardado y el estado de solo red.
6. **M6 Servicios**: cuando el responsable lo anuncie, muestra los resultados de servicios en la consulta y el expediente con datos reales.
7. **M9 Seguridad** (al final): cuando el responsable lo anuncie, prueba que toda página muestra el estado de solo red y nada clínico cuando el servidor rechaza la solicitud.

En la descripción del PR marca cada pantalla con su id de UI y la etapa que pides (`Final`).

## 6) Cómo probar

```bash
cd app
npm install
cp .env.example .env
npm run dev
```

En Windows PowerShell usa `Copy-Item .env.example .env` en lugar de `cp`.

- Páginas de desarrollo (recarga en vivo): `http://localhost:5173/medico.html`, `.../medico-consultas.html`, `.../medico-consulta.html`, `.../login.html`, etcétera.
- Comprobación de la API: `http://localhost:5173/api/health` debe responder `{"ok":true,"db":"mock"}`.
- Demostración compilada: detén `npm run dev` (Ctrl+C), luego `npm run build` y `npm start`, y abre `http://localhost:3000`. Una página nueva aparece ahí solo después de que el responsable la agregue a `vite.config.ts`.

Comprobaciones obligatorias antes de cada Pull Request:

```bash
cd app
npm run typecheck
npm run build
```

Ambas deben terminar sin errores.

En cada pantalla prueba a mano:

1. El camino feliz con datos simulados.
2. Cada estado de ejemplo de su página del lienzo listado en la sección 2, incluidos el vacío, el de error y el de solo red (`OUTSIDE_HOSPITAL_NETWORK`).
3. Solo teclado: Tab, Mayús+Tab, Enter; Escape cierra los diálogos y devuelve el foco al botón que los abrió.
4. 320 px de ancho y escritorio. Adjunta ambas capturas al PR.
5. Compárala con la página de su lienzo: textos, orden y estados.

Al final, todos hacen las pruebas del sistema completo y el ensayo. Tú presentas tu parte: inicio de sesión, el día del médico (agenda, consulta con autoguardado, cierre, receta, solicitud de cancelación, perfil).

## 7) Git para tu rama

Reglas generales: [Git para principiantes](../README.md), sección 4. Nunca hagas commit en `main`. Nunca uses `--force` ni `rebase`. Nunca uses `git add -A` ni `git add .`. Nunca subas `.env`, `node_modules` ni `dist`.

La primera vez (después de que el responsable anuncie que la rama existe; si `git switch` dice que la rama no existe, pregúntale al responsable y no la crees):

```bash
git clone https://github.com/Migue198LG/Proyecto_Hospital.git
cd Proyecto_Hospital
git fetch origin
git switch final-2-medico-acceso
```

Antes de empezar cada día:

```bash
git switch final-2-medico-acceso
git fetch origin
git merge origin/main
```

Guarda tu trabajo (commits pequeños, mensaje en español, solo tus archivos):

```bash
git status
git add app/web/medico.html app/web/medico-consultas.html app/web/medico-consulta.html app/web/medico-expediente.html app/web/medico-recetas.html app/web/medico-receta.html app/web/medico-perfil.html app/web/medico-solicitudes.html app/web/medico-solicitud.html
git add app/web/login.html app/web/crear-cuenta.html app/web/solo-red.html app/web/publico.html
git add app/web/src/medico app/web/src/acceso
git commit -m "Agregar la pantalla de consulta con guardado automático"
git push -u origin final-2-medico-acceso
```

Si un `git add` dice que un archivo todavía no existe, quítalo del comando y ejecútalo otra vez.

Si la fusión reporta conflictos, conserva ambos cambios, ejecuta `npm run typecheck` y `npm run build`, y pregunta al responsable si algo se rompe. No fuerces nada.

Pull Request:

1. En GitHub abre un PR de `final-2-medico-acceso` hacia `main`.
2. En la descripción escribe: qué pantallas (ids de UI) están terminadas y la etapa que pides para cada una, las páginas que hay que agregar a `vite.config.ts`, los enlaces de menú que hay que agregar a `layout.ts`, las necesidades de API, cómo probaste, la salida de `npm run typecheck` y `npm run build`, y las capturas (escritorio y 320 px).
3. Pide a otra persona del equipo que lo revise.
4. Fusiona solo cuando `npm run typecheck` y `npm run build` pasen y la revisión esté aprobada.

## 8) Si usas IA

Reglas:

- Dale al chatbot el prompt de abajo y los archivos que debe leer. Si no puede leer archivos, pega el contenido de cada uno.
- Rechaza cualquier código que toque archivos fuera de la lista de la sección 4 o agregue librerías.
- Prueba todo tú mismo en el navegador. La IA no decide reglas de negocio: salen del lienzo, de este archivo y de los documentos.
- Trabaja una pantalla a la vez. No pidas todo el bloque en un solo mensaje.

Prompt listo para pegar (reemplaza el texto entre ángulos):

```text
Eres mi asistente para construir una pantalla de un proyecto escolar (Hospital Callejas): <PANTALLA, por ejemplo UI-D02 Consulta, lienzo "Médico", página "Agenda y consulta · 3 · Consulta">.
Primero lee completos estos archivos, en este orden:
0. teammates/tasks/front-quality.md (obligatorio: sigue todas sus reglas y su prompt, sin excepciones)
1. teammates/tasks/final/block-2-doctor-access.md (o su versión en español, espanol/teammates/tasks/final/block-2-doctor-access.md)
2. app/shared/contract.ts
3. app/web/src/api.ts
4. app/web/src/shared/session.ts
5. app/web/src/ui/layout.ts, app/web/src/ui/dom.ts, app/web/src/ui/format.ts y app/web/src/style.css
6. app/web/medico.html y los archivos de app/web/src/medico/
7. La página del lienzo que pego o describo: <pega el texto de la página o una captura>

Stack: HTML + Tailwind CSS v4 + TypeScript. Prohibido: React, Vue, Angular, Bootstrap, jQuery y cualquier dependencia npm nueva.

Solo puedes modificar o crear estos archivos:
- Los cascarones HTML de mi bloque en app/web/ (medico.html, medico-*.html, login.html, crear-cuenta.html, solo-red.html, publico.html; solo el cascarón vacío: head, <div id="app"></div> y un <script type="module" src="/src/medico/<pagina>/main.ts"> o "/src/acceso/<pagina>/main.ts"; nunca marcado, script en línea, style= ni atributos on* en el HTML).
- app/web/src/medico/** y app/web/src/acceso/**.

Modificar cualquier otro archivo está prohibido: app/server, app/shared/contract.ts, app/web/src/api.ts, app/web/src/ui, app/web/src/style.css, app/web/src/shared/session.ts, app/vite.config.ts, package.json, docs y las páginas de otros equipos. Si crees que hace falta un cambio fuera de esa lista (una ruta nueva, un campo nuevo, una página en vite.config.ts, un enlace de menú), dímelo y no lo hagas.

Reglas:
- Construye toda la interfaz en TypeScript con el() (nunca innerHTML), tipos estrictos (sin any ni @ts-ignore) y sigue las 14 reglas de front-quality.md. Revisa tu código contra ellas antes de responder.
- Usa solo el cliente app/web/src/api.ts. No llames a fetch directamente. No inventes rutas, campos, códigos de error ni textos: usa solo lo que dicen el contrato, la página del lienzo y el archivo de la tarea.
- El texto que ve la persona va en español; el código, los nombres y los comentarios van en inglés.
- Muestra horas, fechas e importes solo con los ayudantes de ui/format.ts.
- Sigue el diseño "Clínica blanca" (sin tarjetas, sombras, degradados ni emojis).
- Para la pantalla de consulta, implementa el autoguardado exactamente como dice la sección 5.3 del archivo de la tarea: revisión, cada estado de guardado con su texto exacto, cierre bloqueado (aria-disabled, con su motivo) mientras un guardado esté pendiente o haya fallado, cierre explícito y atómico, y el aviso de salida.
- Nunca guardes una contraseña, un token ni datos clínicos en localStorage o sessionStorage.
- Primera línea de todo .ts nuevo: // Owner: team front-2 (doctor and access). Other teams change this file only through a reviewed PR.

Después de cada cambio, ejecuta en la carpeta app:
  npm run typecheck
  npm run build
y muéstrame la salida completa de ambos comandos. Si fallan, corrígelo y ejecútalos otra vez. No digas que algo funciona si no lo ejecutaste.
Termina listando exactamente qué archivos modificaste y qué cambios debe hacer el responsable (vite.config.ts, layout.ts, contrato).
```

Herramientas de Claude Code (solo si usas Claude Code con un plan de pago; pueden no estar disponibles en tu plan):

- Advisor ([documentación](https://code.claude.com/docs/en/advisor)): `/advisor opus` hace que Claude consulte un modelo más fuerte antes de elegir un enfoque, cuando se atora y antes de decir que terminó. Es experimental y cuenta contra los límites de tu plan.
- `/code-review` revisa tus cambios actuales antes del PR.
- Pull Requests con Claude Ship ([anuncio](https://claude.com/resources/articles/introducing-claude-ship)): `/ship` hace push, abre el Pull Request, lo revisa y atiende los comentarios. Se anunció para los planes Team y Enterprise; tu plan puede no tenerlo. Si no, abre el PR a mano como en la sección 7.
- Escaneo del código con Claude Security ([documentación](https://code.claude.com/docs/en/claude-security)): ejecuta `/claude-security scan my branch` antes de abrir el PR. Requiere un plan de pago, gasta muchos tokens y nunca aplica parches automáticamente.
- Con un chatbot gratuito: pega el prompt listo y los archivos, una pantalla a la vez.

## 9) Errores comunes

- Probar en `localhost:3000` durante el desarrollo. Las páginas con recarga en vivo están en `http://localhost:5173/...`; el puerto 3000 sirve páginas solo después de `npm run build` y `npm start`.
- Crear una página nueva y olvidar que no está en `vite.config.ts`: funciona en `npm run dev` pero desaparece en `npm run build`. Pídeselo al responsable.
- Nombrar una página nueva del médico sin el prefijo `medico-`: `receta.html` es la receta del paciente del bloque 1, y dos bloques nunca deben crear el mismo archivo.
- Editar `layout.ts`, `api.ts` o `contract.ts` "solo para que funcione". Pregunta al responsable.
- Mostrar la hora con `new Date(...).getHours()`. Usa `formatTime` de `ui/format.ts`.
- Sobrescribir el texto del médico cuando llega un conflicto de guardado. Nunca reemplaces lo que el médico escribió sin que presione `Cargar la versión más reciente`.
- Habilitar `Cerrar consulta y emitir receta` mientras un guardado está pendiente o falló.
- Mostrar la consulta en curso como "borrador" o "receta" antes del cierre. Es `Receta en curso` y nadie más la ve.
- Mostrar datos clínicos cuando la respuesta es `OUTSIDE_HOSPITAL_NETWORK`. Reemplaza el contenido por el estado de solo red.
- Decirle a la persona si un correo o un identificador existe. Usa el mismo mensaje que para una contraseña incorrecta.
- Escribir una acción del médico que cancele una cita o registre una llegada. El médico solo envía una solicitud y nunca registra llegadas (D-43, D-36).
- Editar una receta o el expediente después del cierre. Son de solo lectura.
- Copiar el HTML del lienzo. Los lienzos son referencias; el código final sigue [front-quality.md](../front-quality.md).
- Olvidar pedirle al responsable el cambio de la etiqueta de etapa (`Final`) en el PR.
