# Relevo 2026-12-07: front de acceso y del paciente rehecho con front-quality

Para quien siga el trabajo (el agente de Isaac o cualquier compañero). Lea primero `front-quality.md`; todo lo de abajo lo sigue.

## Qué contiene este commit

Las páginas de acceso y casi todo el portal del paciente se rehicieron con una carpeta por página (`main.ts`, `state.ts`, `view.ts`, `components/`): sin `innerHTML`, solo `el()`, archivos de menos de 150 líneas con comentario de dueño, tokens de Tailwind, fechas y dinero con `ui/format.ts` y HTML que solo son cascarones. El comportamiento, los datos y los textos son los de las páginas anteriores; todas funcionan con el API y la base reales.

| Página (cascarón en `app/web/final/`) | Módulo en `app/web/src/` | Probada con la base |
| --- | --- | --- |
| `index.html` | `acceso-inicio/` | sí |
| `iniciar-sesion.html` | `acceso-login/` | sí |
| `crear-cuenta.html` | `acceso-registro/` | sí |
| `cambiar-contrasena.html` | `acceso-contrasena/` | sí |
| `solo-red.html` | `acceso-red/` | sí |
| `pagar-linea-captura.html` | `acceso-linea/` (dice con honestidad «todavía no disponible»: no hay ruta pública para D-139) | sí |
| `paciente/inicio.html` | `paciente-inicio/` | sí |
| `paciente/citas.html` | `paciente-citas/` | sí |
| `paciente/cancelar.html` | `paciente-cancelar/` | solo la vista; no se hizo una cancelación real |
| `paciente/reembolsos.html` | `paciente-reembolsos/` | sí |
| `paciente/consulta-incompleta.html` | `paciente-caso/` (elegir reembolso dice «no disponible»: no hay ruta para D-79) | sí |
| `paciente/agendar.html` | `paciente-agendar/` | sí |
| `paciente/agendar-revision.html` | `paciente-revision/` | sí (se agendó CIT-2026-000093) |
| `paciente/agendar-comprobante.html` | `paciente-comprobante/` | sí (rechazado y luego pagado) |
| `paciente/comprar-servicios.html` | `paciente-servicios-compra/` | sí |
| `paciente/servicios-horario.html` | `paciente-servicios-horario/` | sí |
| `paciente/servicios-revision.html` | `paciente-servicios-revision/` | sí (rechazado y luego pagado SRV-2026-000024) |
| `paciente/servicios-comprobante.html` | `paciente-servicios-comprobante/` | sí |
| `paciente/servicios.html` | `paciente-servicios/` | sí (lista, detalle y resultado) |

Piezas compartidas: `acceso-comun/` (inicio de sesión, registro, marco público, campo de contraseña), `paciente-comun/` (marco, registros, textos, tarjetas de opción, pasos del flujo, resumen de compra y borradores en `sessionStorage`) y, en `ui/`: `days.ts` (aritmética de días del hospital, UTC-6), `select.ts`, más las opciones de `field()` y el `keepFocus` que conserva el cursor en `controls.ts`, y `hospitalMinutes`, `formatDay`, `formatDateTime` y `formatReference` en `format.ts`.

## Qué falta

1. **Tres páginas del paciente siguen con el código viejo** (`src/final/paciente/menores.ts`, `menor.ts`, `mis-datos.ts`, con `datos.ts`, `portal.ts`, `fechas.ts`, `textos.ts` y los CSS): rehacerlas igual como `paciente-menores/`, `paciente-menor/` y `paciente-datos/`.
   - Mis menores (UI-P12): `api.minors`, `api.linkMinor`, `api.unlinkMinor`; errores `MINOR_ADULT`, `MINOR_OTHER_GUARDIAN`, `MINOR_ALREADY_LINKED` y `MINOR_BIRTH_MISMATCH` (mapee cada código exacto; vea la lección de abajo). Solo el tutor desvincula (D-133). Después de vincular o desvincular, vuelva a llamar a `mountPatientFrame('menores')` para que el enlace «Mis menores» del encabezado aparezca o desaparezca. Use una confirmación en línea en vez del modal viejo (como `paciente-caso/`).
   - Menor y Mis datos: `api.health(patientId?)`, `reportMeasurement`, `addAllergy`, `withdrawAllergy`, `updateProfile`, `changeEmail` y `changePassword(false, …)`. Códigos de género: `female`, `male`, `other`, `undisclosed` (etiquetas como en `acceso-registro/components/personal.ts`).
2. **Limpieza**, cuando existan esas tres: borrar `src/final/paciente/` y `src/final/clinica.css`, salvo lo que importan las páginas del médico: `final/medico/*` todavía importa `../paciente/portal` (`esc`, `ICON`), `../paciente/fechas` (`DOW`, `MON`, `clock`) y `../ui` (`busy`, `mxn`). Primero muévalos al módulo del médico, o consérvelos.
3. **Revisiones**: los grep de la Definición de terminado (sección 5 de `front-quality.md`), `npx tsc -p tsconfig.json --noEmit` desde `app/`, `npm run build` y una pasada a 320 px con el teclado.
4. **Documentación**: la nota del front en `app/README.md` (y su espejo); después, `python scripts/trace_check.py`.

## Lo que no está en este commit (lado de Isaac)

El árbol de trabajo de Diego todavía tiene cambios sin commit del portal del médico, el servidor, la base y el contrato, hechos antes de repartir el trabajo (`app/server/**`, `app/shared/contract.ts`, los métodos del médico en `app/web/src/api.ts`, `app/web/src/final/medico/**`, `espanol/DB/035_ticket_personal.sql`, `hospital_completo.sql`, `glosario.md` y las notas del README y de la spec 018). **No** se suben aquí; Isaac los tiene como `parche-referencia-para-isaac.patch` con `notas-para-isaac.md` (los manda Diego). Las migraciones 035 y 036 ya están aplicadas en la base de demostración de Diego.

## Hallazgos para el dueño del servidor

- `GET /api/patients/:id/refunds` tarda de 3 a 7 s por persona, así que Citas, Reembolsos y Consulta incompleta cargan lento.
- Un paciente registrado por recepción (contraseña temporal) inicia sesión con `mustChangePassword: false`: D-150 no se cumple para pacientes.
- Todavía no hay rutas para D-139 (pago público con línea de captura), D-68 (activar la cuenta) ni D-79 (elegir el reembolso de una consulta incompleta).
- Con carga, el API a veces responde 503 `DB_UNAVAILABLE` (`db pool error`); al reintentar funciona.
- En los datos de demostración, los cuatro pediatras tienen `atiende_menores` en 0.

## Lección: mapear los códigos de error exactos

La página vieja de agendar comparaba códigos con `/SLOT|TAKEN|UNAVAILABLE/`, así que un 503 `DB_UNAVAILABLE` se mostraba como «ese horario ya está ocupado». Las páginas nuevas comparan valores exactos de `ErrorCode`; haga lo mismo en las páginas que faltan.

## Datos de prueba creados en la base de demostración

- Paciente 22 «Prueba Registro Calidad» (`prueba.calidad@correo.demo`) y paciente 23 «Prueba Temporal Calidad» (`prueba.temporal@correo.demo`, contraseña cambiada a `nueva-clave-2026`).
- Lucía Hernández (paciente 12): cita CIT-2026-000093 (Cardiología, 2026-12-10 a las 2:00 p. m., pagada) y compra de servicios SRV-2026-000024 (dos servicios, pagados en línea). CIT-2026-000093 sirve para probar una cancelación real con reembolso del 100% antes del 2026-12-08 a las 2:00 p. m.

Contraseña de las cuentas de demostración: vea `app/README.md` («Demo accounts»).
