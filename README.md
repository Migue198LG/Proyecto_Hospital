# Tarea 1 · Diagramas de casos de uso y de secuencia — Hospital Callejas

Rama: `tarea-1-diagramas` · Peso: 20 % · Herramienta: draw.io

Los diagramas se hicieron a partir de los 6 artifacts (capturas): **UI-P00** Inicio público, **UI-P01** Inicio del paciente, **UI-D01** Agenda del médico, **UI-R01** Inicio de recepción, **UI-K01** Inicio de caja y **UI-A01** Inicio del administrador.

## Contenido

| Archivo | Qué contiene |
|---|---|
| `diagramas/casos-de-uso.drawio` | 7 páginas: vista general (actores ↔ artifacts) y una página de detalle por artifact con `«include»`, `«extend»` y generalizaciones |
| `diagramas/secuencia-agendar-cita.drawio` | Secuencia **Agendar cita** con 6 flujos de error (E1–E6) |
| `diagramas/secuencia-llegada-recepcion.drawio` | Secuencia **Llegada a recepción** con 7 flujos de error (E1–E7), incluida la regla automática de «No acudió» |
| `diagramas/png/` | Exportación PNG de cada página (vista previa) |

Para editar: abrir los `.drawio` en <https://app.diagrams.net> (Archivo → Abrir de → Dispositivo) o en draw.io Desktop.

## 1. Actores

| Actor | Tipo | Descripción |
|---|---|---|
| **Visitante** | Principal | Persona sin sesión que consulta el sitio público; puede crear cuenta o iniciar sesión. |
| **Paciente** | Principal | Titular de cuenta; también actúa como tutor de sus menores. Es un Visitante con sesión (generalización). |
| **Médico** | Principal | Atiende consultas desde su agenda. Sus funciones solo se abren desde la red del hospital. |
| **Recepcionista** | Principal | Registra la llegada de pacientes, registra compras de servicios y gestiona inasistencias y cancelaciones. No cobra. |
| **Cajero** | Principal | Cobra ventas de medicamentos y compras de servicios. No cobra consultas ni hace reembolsos. |
| **Administrador** | Principal | Revisa pendientes (anulaciones, incidencias de servicios), administra catálogos, usuarios y bitácoras. |
| **Pasarela de pagos** | Secundario (sistema externo) | Procesa el pago en línea de citas y servicios. Supuesto: las capturas solo dicen «pague en línea». |
| **Sistema (tareas programadas)** | Secundario (temporizador) | Ejecuta reglas por tiempo: cancelar por falta de pago, marcar «No acudió» a los 15 min, etc. |

### Actores por artifact

● = actor principal · ○ = actor secundario / participa · — = no aparece

| Actor | UI-P00 | UI-P01 | UI-D01 | UI-R01 | UI-K01 | UI-A01 | Todos |
|---|---|---|---|---|---|---|---|
| Visitante | ● | — | — | — | — | — | ● |
| Paciente | ○ | ● | — | ○ | — | — | ● |
| Médico | — | — | ● | ○ | — | — | ● |
| Recepcionista | — | — | ○ | ● | ○ | — | ● |
| Cajero | — | — | — | ○ | ● | ○ | ● |
| Administrador | — | — | — | — | ○ | ● | ● |
| Pasarela de pagos | — | ○ | — | — | — | — | — |
| Sistema (tareas programadas) | — | — | — | ● | — | — | — |

*Notas:* Paciente es un Visitante con sesión (generalización), por eso puede hacer todo lo de UI-P00. «Cerrar sesión» (CU-08) lo usan Paciente, Médico, Recepcionista, Cajero y Administrador. Pasarela de pagos y Sistema (tareas programadas) son actores secundarios que agregué porque las pantallas dependen de ellos (ver supuestos).

## 2. Tabla de actores y casos de uso por artifact

Evidencia: **Visible** = se ve en la captura · **Solo menú** = aparece en el menú lateral pero la pantalla no está en los artifacts · **Inferido** = se deduce de otras pantallas.

### UI-P00 · Inicio público

| ID | Caso de uso | Actor principal | Actores secundarios | Relaciones | Evidencia | Dónde se ve en el artifact |
|---|---|---|---|---|---|---|
| CU-01 | Consultar especialidades y médicos | Visitante | — | — | Visible | Sección «Especialidades y servicios»; enlace «Ver especialidades». |
| CU-02 | Consultar servicios y precios | Visitante | — | — | Visible | «Algunos servicios» con precio en MXN. |
| CU-03 | Consultar próximo horario libre | Visitante | — | — | Visible | Tarjeta «Próximo horario libre» con selector de especialidad. |
| CU-04 | Consultar información de la visita | Visitante | — | — | Visible | Sección «Su visita» (cómo llegar, horarios). |
| CU-05 | Consultar preguntas frecuentes | Visitante | — | — | Visible | Sección «Preguntas frecuentes». |
| CU-06 | Crear cuenta | Visitante | — | — | Visible | Botón «Crear cuenta» en la cabecera. |

### Casos de uso transversales (todas las pantallas)

| ID | Caso de uso | Actor principal | Actores secundarios | Relaciones | Evidencia | Dónde se ve en el artifact |
|---|---|---|---|---|---|---|
| CU-07 | Iniciar sesión | Visitante | — | — | Visible | Enlace «Iniciar sesión» (UI-P00). El acceso del personal se infiere: sus pantallas muestran usuario y «Cerrar sesión». |
| CU-08 | Cerrar sesión | Todo usuario autenticado | — | — | Visible | «Cerrar sesión» en la cabecera de UI-P01, D01, R01, K01 y A01. |

### UI-P01 · Inicio del paciente

| ID | Caso de uso | Actor principal | Actores secundarios | Relaciones | Evidencia | Dónde se ve en el artifact |
|---|---|---|---|---|---|---|
| CU-09 | Ver resumen de inicio | Paciente | — | — | Visible | Próxima cita, «Pendientes de pago» y «Pagadas, por atender». |
| CU-10 | Agendar cita | Paciente | — | «include» CU-07; «extend» CU-03 | Visible | Botón «Apartar este horario» (UI-P00) y opción de agendar en el menú (UI-P01). |
| CU-11 | Agendar cita para un menor | Paciente | — | «extend» CU-10 | Visible | FAQ «¿Puedo agendar para un menor…?»; sección «Sus menores». |
| CU-12 | Pagar cita en línea | Paciente | Pasarela de pagos | «extend» CU-10 | Visible | «Pagar hoy antes de las…» en «Pendientes de pago»; «la consulta no se paga en caja». |
| CU-13 | Consultar citas | Paciente | — | — | Visible | Listas «Pendientes de pago» y «Pagadas, por atender»; «Ver detalle» y «Ver todas». |
| CU-14 | Solicitar cancelación o cambio de cita | Paciente | — | — | Inferido | FAQ «¿Cómo cancelar o cambiar mi cita?». El flujo no está desarrollado; A01 cuenta «Cancelada por el paciente». |
| CU-15 | Consultar a mis menores | Paciente | — | — | Visible | Sección «Sus menores» con «Ver información» y aviso al cumplir 18 años. |
| CU-16 | Consultar y comprar servicios en línea | Paciente | Pasarela de pagos | — | Inferido | Menú «Servicios»; R01 muestra servicios «comprados y pagados en línea». |
| CU-17 | Ver consultas incompletas | Paciente | — | — | Visible | Alerta de consulta incompleta con enlace «Ver más». |
| CU-18 | Administrar mi perfil | Paciente | — | — | Solo menú | Menú «Mi perfil» (pantalla no incluida). |

### UI-D01 · Agenda del médico

| ID | Caso de uso | Actor principal | Actores secundarios | Relaciones | Evidencia | Dónde se ve en el artifact |
|---|---|---|---|---|---|---|
| CU-19 | Ver agenda del día y de la semana | Médico | — | «include» CU-20 | Visible | Pestañas «Hoy» y «Semana». |
| CU-20 | Consultar estado de llegada del paciente | Médico | — | — | Visible | Etiquetas «Pendiente de llegada», «Llegada registrada» y «Siguiente». |
| CU-21 | Iniciar consulta | Médico | — | «include» CU-20 | Visible | «Siguiente: lista para iniciar»; estado de consulta «En curso». |
| CU-22 | Cerrar consulta | Médico | — | — | Visible | Estado «Por cerrar»; puede cerrarse hasta 24 h después del inicio. |
| CU-23 | Declarar consulta incompleta | Médico | — | «extend» CU-22 | Visible | Alerta «Puede cerrarla o declararla incompleta hasta…». |
| CU-24 | Consultar consultas atendidas | Médico | — | — | Visible | Menú «Consultas»; enlaces «Ir a consultas». |
| CU-25 | Emitir y consultar recetas | Médico | — | — | Solo menú | Menú «Recetas» (pantalla no incluida). |
| CU-26 | Solicitar cancelación de cita | Médico | Recepcionista | — | Visible | Menú «Solicitudes de cancelación»; «Usted pidió cancelar esta cita; recepción responde antes del inicio». |
| CU-27 | Consultar mi perfil | Médico | — | — | Solo menú | Menú «Mi perfil» (pantalla no incluida). |

### UI-R01 · Inicio de recepción

| ID | Caso de uso | Actor principal | Actores secundarios | Relaciones | Evidencia | Dónde se ve en el artifact |
|---|---|---|---|---|---|---|
| CU-28 | Ver llegadas por registrar | Recepcionista | — | — | Visible | Sección «Llegadas por registrar»; «Ver todas en Registro de llegada». |
| CU-29 | Registrar llegada del paciente | Recepcionista | Paciente | «include» CU-30 | Visible | Botón «Registrar llegada…»; ventana de 15 min antes a 15 min después del inicio. |
| CU-30 | Verificar identidad con identificación oficial | Recepcionista | — | — | Visible | UI-D01: «Identidad verificada por recepción con identificación oficial». |
| CU-31 | Asignar técnico (servicios) | Recepcionista | — | «extend» CU-29 | Visible | «Registrar llegada y asignar técnico»: en servicios, el técnico se asigna al registrar la llegada. |
| CU-32 | Registrar compra de servicios | Recepcionista | Cajero | — | Visible | Botón «Registrar compra de servicios»; el cobro se hace en Caja («Recepción no cobra»). |
| CU-33 | Gestionar inasistencias y reposiciones | Recepcionista | — | — | Visible | Menú «Inasistencias y reposiciones»; sección «Citas con «No acudió» de hoy». |
| CU-34 | Marcar «No acudió» automáticamente | Sistema (tareas programadas) | — | — | Visible | Texto: el sistema marca «No acudió» a los 15 min del inicio si no hay llegada registrada. |
| CU-35 | Resolver solicitudes de cancelación | Recepcionista | Médico | — | Visible | Menú «Cancelaciones»; UI-D01: «recepción responde antes del inicio». |
| CU-36 | Consultar pacientes | Recepcionista | — | — | Solo menú | Menú «Pacientes» (pantalla no incluida). |
| CU-37 | Consultar personal | Recepcionista | — | — | Solo menú | Menú «Personal» (pantalla no incluida). |

### UI-K01 · Inicio de caja

| ID | Caso de uso | Actor principal | Actores secundarios | Relaciones | Evidencia | Dónde se ve en el artifact |
|---|---|---|---|---|---|---|
| CU-38 | Registrar venta de medicamentos | Cajero | — | «include» CU-41 | Visible | Botón «Nueva venta»; panel de ventas «Con medicamentos». |
| CU-39 | Buscar receta por folio | Cajero | — | «extend» CU-38 | Visible | Sección «Buscar receta por folio»: «Comprar es opcional». |
| CU-40 | Cobrar compra de servicios | Cajero | Recepcionista | «include» CU-41 | Visible | «Compras de servicios por cobrar»: «Pendiente de cobro» → «Cobrar». |
| CU-41 | Emitir y consultar ticket | Cajero | — | — | Visible | «Ver ticket»; menú «Tickets». |
| CU-42 | Solicitar anulación de venta | Cajero | Administrador | — | Visible | «Mis solicitudes de anulación» (ANU-…, estado «Pendiente»). |
| CU-43 | Consultar ventas del día | Cajero | — | — | Visible | Resumen «Importe de las ventas»; menú «Ventas». |
| CU-44 | Consultar existencias | Cajero | — | — | Solo menú | Menú «Existencias» (pantalla no incluida). |

### UI-A01 · Inicio del administrador

| ID | Caso de uso | Actor principal | Actores secundarios | Relaciones | Evidencia | Dónde se ve en el artifact |
|---|---|---|---|---|---|---|
| CU-45 | Revisar pendientes | Administrador | — | — | Visible | «Pendientes de revisión»; «Ir a la sección de revisión». |
| CU-46 | Resolver anulación de venta | Administrador | Cajero | especializa a CU-45 | Visible | Pendiente «Anulación de venta» (ANU-… sobre VTA-…). |
| CU-47 | Revisar servicio personalizado repetido | Administrador | — | especializa a CU-45 | Visible | Pendiente «Servicio personalizado repetido». |
| CU-48 | Revisar servicio realizado sin pagar | Administrador | — | especializa a CU-45 | Visible | Pendiente «Servicio realizado sin pagar». |
| CU-49 | Consultar resumen administrativo | Administrador | — | — | Visible | «Resumen administrativo (propuesta)»: tarjetas de citas por estado, ventas, farmacia, etc. |
| CU-50 | Consultar expedientes del hospital | Administrador | — | — | Visible | Menú «Expedientes del hospital»; enlaces «Buscar citas/casos/ventas en expedientes». |
| CU-51 | Gestionar usuarios y cuentas de recepción | Administrador | — | — | Visible | Menú «Usuarios»; tarjeta «Cuentas de recepción» (activas/inactivas). |
| CU-52 | Gestionar catálogos | Administrador | — | — | Visible | Menú «Catálogos»; tarjeta con especialidades, médicos y servicios adicionales. |
| CU-53 | Gestionar farmacia y existencias | Administrador | — | — | Visible | Menú «Farmacia»; tarjeta de medicamentos y «Sin existencias». |
| CU-54 | Gestionar servicios | Administrador | — | — | Visible | Menú «Servicios»; enlace «Ir a Servicios». |
| CU-55 | Revisar incidencias de servicios | Administrador | — | — | Solo menú | Menú «Incidencias de servicios». |
| CU-56 | Consultar bitácoras | Administrador | — | — | Visible | Menú «Bitácoras»; tarjeta «Cambios de estatus de citas hoy». |

## 3. Diagramas de secuencia

### 3.1 Agendar cita (CU-10)

Participantes: Paciente → Portal web (UI-P00/UI-P01) → Sistema de citas → Pasarela de pagos; Sistema (tareas programadas) para el vencimiento del plazo.

Flujo normal: validar sesión → (opcional: menor) → elegir especialidad → consultar disponibilidad → apartar horario → cita «Pendiente de pago» → (opcional) pagar en línea → cita «Pagada, pendiente por atender».

| Error | Condición | Respuesta del sistema | Base en los artifacts |
|---|---|---|---|
| E1 | Sesión no válida o expirada | Redirige a Iniciar sesión (CU-07) | Supuesto razonable; «Iniciar sesión» está en UI-P00 |
| E2 | El menor ya cumplió 18 años | Avisa que debe crear su propia cuenta | UI-P01: «ya cumplió 18 años; debe crear su propia cuenta» |
| E3 | No hay horarios libres | Sugiere otra especialidad o fecha | Supuesto (UI-P00 muestra «Próximo horario libre») |
| E4 | Horario ya ocupado o traslape con otra cita del paciente | Rechaza y pide elegir otro horario | Supuesto: regla estándar de reservas |
| E5 | Pago rechazado o la pasarela no responde | La cita sigue «Pendiente de pago»; permite reintentar | UI-P01: «Pagar hoy antes de las…» (plazo) |
| E6 | Vence el plazo de pago | Cita «Cancelada por falta de pago» y se libera el horario | UI-A01: citas «Cancelada por falta de pago»; UI-P00: plazo de horas para pagar |

### 3.2 Llegada a recepción (CU-29)

Elegí este escenario (y no la venta en caja) porque conecta con «Agendar cita» y con la agenda del médico. Participantes: Paciente, Recepcionista, Sistema de recepción (UI-R01), Agenda del médico (UI-D01) y Sistema (tareas programadas).

| Error | Condición | Respuesta del sistema | Base en los artifacts |
|---|---|---|---|
| E1 | No hay cita ni servicio vigente hoy | Sin resultados; se sugiere agendar o comprar servicio | Supuesto |
| E2 | Cita pendiente de pago o cancelada por falta de pago | Rechaza el registro; la consulta se paga en línea | UI-K01: «las consultas se pagan en línea; en caja no se cobran» |
| E3 | Más de 15 min antes del inicio | «Aún no se puede registrar la llegada» y hora de apertura | UI-R01: «Aún no se puede registrar la llegada» |
| E4 | Más de 15 min después del inicio | Cita «No acudió»; se orienta a reposición | UI-R01: «Inasistencias y reposiciones» |
| E5 | La identificación oficial no coincide | No se registra la llegada | UI-D01: «Identidad verificada por recepción con identificación oficial» |
| E6 | No hay técnico disponible (servicios) | La llegada queda pendiente | **Supuesto**: UI-R01 solo dice que el técnico se asigna al registrar la llegada |
| E7 | Pasan 15 min sin llegada registrada | El sistema marca «No acudió» automáticamente (sin reembolso) | UI-R01: «El sistema marca «No acudió» automáticamente a los 15 minutos…» |

## 4. Reglas de negocio que salen de las pantallas

- Las consultas se pagan en línea; caja no cobra consultas ni hace reembolsos (UI-K01, UI-P00).
- La llegada se registra desde 15 min antes hasta 15 min después del inicio; en servicios, al registrarla se asigna un técnico (UI-R01, UI-D01).
- A los 15 min sin llegada registrada el sistema marca «No acudió» (UI-R01).
- El médico puede cerrar una consulta hasta 24 h después del inicio o declararla incompleta (UI-D01).
- Las funciones del médico solo se abren desde la red del hospital (UI-D01).
- Recepción registra la compra de un servicio pero no cobra; el cobro se hace en caja (UI-R01, UI-K01).
- Una anulación de venta la solicita el cajero y la resuelve el administrador (UI-K01, UI-A01).
- Un menor que cumple 18 años debe crear su propia cuenta (UI-P01).
- El médico puede solicitar cancelar una cita; recepción responde antes del inicio (UI-D01, UI-R01).

## 5. Supuestos y puntos a confirmar

- Las capturas son pequeñas; algunos textos se leyeron ampliando la imagen. Si algún nombre no coincide con el diseño final, se corrige en `model.py`/draw.io.
- Los casos marcados **Solo menú** salen únicamente del menú lateral (p. ej. Recetas, Pacientes, Personal, Existencias, Mi perfil). Conviene confirmar si deben quedar en la entrega.
- **Pasarela de pagos** y **Sistema (tareas programadas)** no aparecen como pantallas; se agregaron como actores secundarios porque «pague en línea» y las reglas por tiempo lo requieren.
- El inicio de sesión del personal (Médico, Recepcionista, Cajero, Administrador) se infiere de que sus pantallas muestran usuario y «Cerrar sesión».
- «Solicitar cancelación o cambio de cita» (paciente) se infiere de la pregunta frecuente; el flujo no está desarrollado.
- E3, E4 y E6 de «Agendar cita»/«Llegada» son errores razonables que no están escritos en las pantallas (están marcados como supuesto).

## 6. Entrega en Git

```bash
git checkout -b tarea-1-diagramas
git add README.md diagramas/
git commit -m "Tarea 1: diagramas de casos de uso y de secuencia"
git push -u origin tarea-1-diagramas
```
