# Glosario y mapa de nombres (D-59, segunda evaluación)

Fuente: `docs/07-data-model.md` v0.20 más los cambios de `019_servicios.sql` y lo que retiran 035, 036 y 037 (48 tablas más `partida_alergia_receta` de 041, 49; 038 a 040 no cambian tablas). El archivo `mapa-nombres.csv` de esta misma carpeta (tabla_en, columna_en, tabla_es, columna_es) es la trazabilidad columna por columna con ese diccionario; se verificó 49 tablas, 475 filas (las de 041 se suman: `partida_alergia_receta`, 4 columnas) (las 464 columnas del diccionario, 2 columnas de ajustes de lienzo, `bloque_horario.id_turno`, PAC-08, y `llegada.documento_identidad_otro`, REC-14, y las 5 de `resultado_servicio` que la base conserva aunque D-122 las quita del diccionario) y cada par (tabla, columna) ingles una sola vez, sin duplicados de columna dentro de una tabla, solo `[a-z0-9_]`, longitud <= 128 y sin palabras reservadas de T-SQL.

## Reglas elegidas
1. ASCII sin acentos ni enie (`anio`, `contrasena`); `snake_case`; tablas en singular.
2. PK: `id_<tabla>` (`id_cita`). FK al mismo concepto: `id_<tabla_referida>` (`id_paciente`). FK con papel o varias hacia la misma tabla: `id_<tabla>_<papel>` (`id_cuenta_registro`, `id_cita_reemplazada`, `id_doctor_solicita`).
3. Fechas e instantes: siempre `fecha_<sustantivo>` (`created_at` -> `fecha_creacion`, `start_at` -> `fecha_inicio`, `birth_date` -> `fecha_nacimiento`, `effective_from` -> `fecha_vigencia_inicio`). Nunca sufijo `_en`. Hora del dia sin fecha: `hora_<x>` (`start_local` -> `hora_inicio`, `appointment_time` -> `hora_cita`).
4. Booleanos: `is_active` -> `activo` (adjetivo); `is_X` -> `es_X` (`es_terminal`, `es_antibiotico`, `es_simulado`); verbos en tercera persona (`requiere_receta`, `permite_consultas`, `cruza_medianoche`, `atiende_menores`); `is_online_bookable` -> `reservable_en_linea` (adjetivo).
5. Cuentas que actuan: `<x>_by_account_id` -> `id_cuenta_<verbo>` (`id_cuenta_creacion`, `id_cuenta_decide`, `id_cuenta_reporta`).
6. Bitacoras con prefijo `bitacora_`; tablas heredadas de terminos de la UI: `linea_captura`, `receta`, `cita`, `folio`, `consultorio`, `turno`, `especialidad`, `tecnico`, `venta`.
7. Prefijos de objetos intactos: `usp_`, `vw_`, `fn_`, `trg_`; restricciones `pk_`, `fk_`, `uq_`, `ck_`, `df_`, `ix_` con nombres de tabla/columna ya en espanol (ej. `uq_cuenta_usuario_correo_acceso`).
8. Sufijos: `_snapshot` -> `_congelado`/`_congelada`; `_kind` -> `tipo_`; `_state` -> `estado`.

## Tablas
| Ingles | Espanol |
| --- | --- |
| `role` | `rol` |
| `user_account` | `cuenta_usuario` |
| `employee` | `empleado` |
| `doctor` | `doctor` |
| `technician` | `tecnico` |
| `patient` | `paciente` |
| `self_reported_health_entry` | `registro_salud_autorreportado` |
| `guardian` | `tutor` |
| `patient_guardian` | `paciente_tutor` |
| `walk_in_customer` | `cliente_sin_cuenta` |
| `specialty` | `especialidad` |
| `consultation_room` | `consultorio` |
| `service` | `servicio` |
| `specialty_service` | `especialidad_servicio` |
| `medication` | `medicamento` |
| `hospital_shift` | `turno` |
| `schedule_block` | `bloque_horario` |
| `appointment_status` | `estado_cita` |
| `cancellation_policy` | `politica_cancelacion` |
| `appointment` | `cita` |
| `cancellation_request` | `solicitud_cancelacion` |
| `consultation_follow_up_case` | `caso_seguimiento_consulta` |
| `appointment_replacement` | `reemplazo_cita` |
| `payment_reference` | `linea_captura` |
| `payment_provider_event` | `evento_proveedor_pago` |
| `online_payment` | `pago_en_linea` |
| `refund_request` | `solicitud_reembolso` |
| `guardian_access_grant` | `acceso_tutor` |
| `service_booking` | `reserva_servicio` |
| `medical_record` | `expediente_medico` |
| `patient_allergy` | `alergia_paciente` |
| `patient_condition` | `padecimiento_paciente` |
| `prescription` | `receta` |
| `prescription_item` | `partida_receta` |
| `prescription_service_item` | `partida_servicio_receta` |
| `prescription_allergy_line` | `partida_alergia_receta` |
| `service_request` | `solicitud_servicio` |
| `check_in` | `llegada` |
| `service_result` | `resultado_servicio` |
| `service_request_log` | `bitacora_solicitud_servicio` |
| `sale` | `venta` |
| `sale_line` | `linea_venta` |
| `sale_prescription_verification` | `verificacion_receta_venta` |
| `stock_movement` | `movimiento_inventario` |
| `appointment_status_log` | `bitacora_estado_cita` |
| `consultation_history_log` | `bitacora_historial_consulta` |
| `account_event_log` | `bitacora_evento_cuenta` |
| `user_session` | `sesion_usuario` |

## Glosario de palabras frecuentes
| Ingles | Espanol | Ingles | Espanol |
| --- | --- | --- | --- |
| account | cuenta | appointment | cita |
| patient | paciente | guardian | tutor |
| walk-in customer | cliente sin cuenta | doctor | doctor |
| technician | tecnico | specialty | especialidad |
| prescription | receta | prescription item | partida de receta |
| service request | solicitud de servicio | check-in | llegada |
| payment reference | linea de captura | online payment | pago en linea |
| refund | reembolso | cancellation | cancelacion |
| sale / sale line | venta / linea de venta | stock | existencia / inventario |
| log | bitacora | snapshot | congelado |
| state / status | estado | reason | motivo |
| amount / price | monto / precio | quantity | cantidad |
| unit price | precio_unitario | line number | numero_linea |
| shift | turno | room | consultorio |
| effective from/to | fecha_vigencia_inicio / fecha_vigencia_fin | actor kind | tipo_actor |
| old / new value | valor_anterior / valor_nuevo | client ip | ip_cliente |

## Objetos
| Tipo | Nombres |
| --- | --- |
| Funciones | `fn_edad_paciente`, `fn_porcentaje_reembolso`, `fn_horarios_doctor`, `fn_total_venta`, `fn_bandas_cancelacion`, `fn_monto_reembolso`, `fn_cuenta_cancelacion_paciente`, `fn_estado_efectivo_cita` (D-91), `fn_tipo_acceso`, `fn_normalizar_correo`, `fn_normalizar_acceso`, `fn_cuenta_puede_ver_paciente`, `fn_intentos_fallidos_recientes` (013); de listas (`017_listas_llegadas.sql`, sin concesión): `fn_registro_llegadas` y `fn_consultas_doctor` |
| Funciones auxiliares | `fn_hora_local`, `fn_utc_desde_local`, `fn_dia_semana_iso`, `fn_limite_tres_meses`, `fn_cuenta_cajero` |
| Vistas | `vw_agenda_doctor`, `vw_citas_paciente`, `vw_seguimiento_recepcion`, `vw_pacientes_demo`, `vw_llegadas_recepcion`, `vw_reembolsos_paciente`, `vw_cancelaciones_recientes`, `vw_solicitudes_cancelacion_doctor`, `vw_solicitudes_cancelacion_recepcion`; de caja (`012_ventas_caja.sql`): `vw_existencias_caja`, `vw_busqueda_paciente_caja`, `vw_recibos_caja`, `vw_lineas_recibo_caja` y `vw_conciliacion_inventario` (esta última no se concede a la aplicación); de identidad (`013_identidad_sesiones.sql`): `vw_cuentas_recepcion_admin`; de pagos (`014_pagos_en_linea.sql`): `vw_estado_pago_cita` (no se concede a la aplicación); de listas (`017_listas_llegadas.sql`): `vw_registro_llegadas` y `vw_consultas_doctor` |
| Procedimientos | `usp_agendar_cita`, `usp_agendar_cita_con_referencia`, `usp_vencer_citas`, `usp_listar_especialidades`, `usp_listar_doctores`, `usp_horarios_doctor`, `usp_registrar_llegada`, `usp_registrar_llegada_con_referencia`, `usp_vista_previa_cancelacion`, `usp_vista_previa_cancelacion_con_referencia`, `usp_cancelar_cita`, `usp_cancelar_cita_con_referencia`, `usp_cancelar_cita_recepcion`, `usp_crear_reembolso`, `usp_procesar_reembolsos`, `usp_marcar_inasistencias` (D-91), `usp_ejecutar_barridos`, `usp_solicitar_cancelacion_doctor`, `usp_solicitar_cancelacion_doctor_con_referencia`, `usp_resolver_solicitud_cancelacion`, `usp_resolver_solicitud_cancelacion_con_referencia`; de caja: `usp_buscar_receta_caja`, `usp_cobrar_venta`, `usp_cobrar_venta_con_referencia` (interno) y `usp_resolver_cajero` (interno); de identidad (`013_identidad_sesiones.sql`): `usp_obtener_credencial`, `usp_registrar_intento_fallido`, `usp_contar_intentos_fallidos`, `usp_iniciar_sesion`, `usp_validar_sesion`, `usp_cerrar_sesion`, `usp_obtener_credencial_sesion`, `usp_cambiar_contrasena_propia`, `usp_cambiar_correo_acceso_propio`, `usp_actualizar_contacto_propio_personal`, `usp_cambiar_estado_cuenta_recepcionista`, `usp_cambiar_estado_cuenta_personal`, `usp_listar_citas_paciente`, `usp_listar_reembolsos_paciente` (con gemelo `_con_referencia` los que llevan tiempo); internos sin concesión: `usp_leer_actor_sesion`, `usp_resolver_sesion`, `usp_revocar_sesiones_cuenta`, `usp_cambiar_estado_cuenta_interno`, `usp_ampliar_check_evento_cuenta`; de pagos (`014_pagos_en_linea.sql`): `usp_pagar_cita_simulado`, `usp_pagar_cita_simulado_con_referencia` (interno), `usp_detalle_pago_cita` y `usp_datos_comprobante_cita`; de listas (`017_listas_llegadas.sql`): `usp_citas_por_nombre_medico` y `usp_historial_citas_paciente` (lecturas de la rúbrica, sin concesión) |
| Índices únicos | `uq_solicitud_reembolso_pago` (lectura provisional de la pregunta abierta (4) de SPEC-013, no una decisión) y `uq_venta_token_cobro` (índice filtrado de `012_ventas_caja.sql`, CA-09 de SPEC-015) |
| Disparadores | `trg_<tabla>_solo_insercion` (bitácoras de solo inserción), `trg_cuenta_usuario_identificador_acceso` y, de `012_ventas_caja.sql`, `trg_movimiento_inventario_solo_insercion`, `trg_linea_venta_solo_insercion`, `trg_verificacion_receta_venta_solo_insercion` y `trg_venta_finalizada_inmutable`; de `013_identidad_sesiones.sql`, `trg_sesion_usuario_inmutable` |
| Secuencias | `seq_folio_cita`, `seq_linea_captura`, `seq_folio_receta`, `seq_folio_reserva_servicio`, `seq_folio_recibo_venta`, `seq_acceso_doctor`, `seq_acceso_administrador`, `seq_acceso_recepcionista`, `seq_acceso_cajero` |
| Consulta y receta (`018_consultas.sql`, M5) | Funciones `fn_texto_en_blanco`, `fn_folio_receta`, `fn_fin_ventana_clinica`, `fn_ventana_clinica_abierta` (P-05), `fn_inicio_consulta_permitido` (MED-21), `fn_recepcion_puede_declarar` (MED-07); disparadores `trg_receta_inmutable`, `trg_partida_receta_inmutable`, `trg_partida_servicio_receta_inmutable`; vista `vw_consultas_en_curso_recepcion`; procedimientos concedidos `usp_iniciar_consulta`, `usp_obtener_consulta`, `usp_guardar_consulta`, `usp_cerrar_consulta`, `usp_declarar_consulta_incompleta`, `usp_declarar_consulta_incompleta_recepcion`, `usp_obtener_receta_doctor`; internos no concedidos `*_con_referencia`, `usp_resolver_doctor_consulta`, `usp_candados_consulta`, `usp_marcar_consulta_incompleta`, `usp_aplicar_ventana_clinica`, `usp_resultado_consulta`, `usp_resultado_receta`, `usp_barrer_ventana_clinica` (lo conecta el integrador a `usp_ejecutar_barridos`) y `usp_recetas_emitidas_medico` (solo un objeto SQL, rúbrica 3P, sin GRANT ni ruta) |
| Horarios por bloques (`027_personal_horarios.sql`, M2) | Funciones `fn_citas_cubiertas_doctor` (interna, con su comentario limpiado por 037); `fn_bloque_para_inicio` (003), redefinida por 027 y de nuevo por 037 sin ausencias; procedimientos `usp_cambiar_horario_doctor` y `usp_cambiar_horario_doctor_con_referencia` (037 solo cambia el mensaje del 51190); vistas `vw_horario_doctor` y `vw_consultorios_recepcion`. Lo que 027 creó para las ausencias lo retira 037 (D-132): `indisponibilidad_doctor`, `fn_citas_en_intervalo_doctor`, `usp_agregar_ausencia_doctor` y su `_con_referencia`, y `vw_ausencias_doctor` |
| Perfil de salud del paciente (`028_perfil_alta_paciente.sql`, SPEC-010) | Función `fn_puede_declarar_salud` (interna); procedimientos concedidos `usp_obtener_salud_paciente`, `usp_actualizar_contacto_paciente`, `usp_registrar_medida_autorreportada`, `usp_agregar_alergia_autorreportada`, `usp_retirar_alergia_autorreportada`; internos no concedidos sus `*_con_referencia` |
| Cita gratuita de seguimiento y reposición (`029_reposicion_gratuita.sql`) | Función `fn_beneficios_gratuitos`; procedimientos `usp_agendar_cita_gratuita_con_referencia` (interno), `usp_agendar_cita_gratuita`, `usp_agendar_cita_gratuita_recepcion`, `usp_listar_beneficios_gratuitos_con_referencia` (interno), `usp_listar_beneficios_gratuitos`, `usp_listar_beneficios_gratuitos_recepcion`. Sin tablas ni columnas nuevas: la liga con la original ya existe en `reemplazo_cita` |
| Correcciones del escaneo de seguridad (`032_correcciones_escaneo.sql`) | `receta.nombre_doctor_congelado` y `receta.nombre_paciente_congelado` pasan a `nvarchar(200)` y `usp_cerrar_consulta_con_referencia` (018) se redefine con el límite de 200 (hallazgo F14); índices no únicos `ix_bitacora_evento_cuenta_tipo_acceso` e `ix_bitacora_evento_cuenta_tipo_cuenta` para el bloqueo de acceso de 013 (hallazgos F7 y F20) |
| Cambio obligatorio de contraseña (`033_cambio_contrasena_obligatorio.sql`) | `cuenta_usuario.debe_cambiar_contrasena` (bit, 0 por omisión) marca una cuenta cuya contraseña fijó otra persona: nacen en 1 las de personal que crea recepción o el administrador (`usp_crear_cuenta_personal`) y las de paciente que crea recepción (`usp_registrar_paciente_recepcion_con_referencia`); solo `usp_cambiar_contrasena_propia_con_referencia` la regresa a 0; `usp_leer_actor_sesion` la devuelve como `mustChangePassword`, y el disparador de 001 se redefine para poder actualizarla (D-150) |
| Mis menores del tutor (`034_menores_tutor.sql`, UI-P12) | Procedimientos `usp_listar_menores_tutor`, `usp_vincular_menor_tutor_con_referencia` (interno), `usp_vincular_menor_tutor`, `usp_desvincular_menor_tutor_con_referencia` (interno), `usp_desvincular_menor_tutor`; candado de aplicación `menor_curp_<CURP>` |
| Retiros de D-119 en ventas (`035_retirar_anulaciones_incidencias_venta.sql`) | Quita `solicitud_anulacion_venta` e `incidencia_venta` con sus tres procedimientos de anulación, `usp_revisar_incidencia_venta`, `usp_listar_cola_revision`, `vw_admin_cola_revision`, `vw_revision_administrador`, `fn_folio_anulacion`, `fn_venta_anulada` y el disparador `trg_solicitud_anulacion_venta_inmutable`; quita `verificacion_receta_venta.accion_documento` y `vigencia_y_saldo_confirmados` con sus CHECK, y deja la clase de dispensación de `medicamento` en IV a VI; redefine `usp_crear_medicamento`, `usp_editar_medicamento`, `vw_recibos_caja`, `fn_ticket_paciente`, `usp_ticket_paciente`, `usp_expediente_paciente`, `fn_pago_solicitud`, `usp_cobrar_venta_con_referencia` y `usp_cobrar_venta`; una venta con receta del hospital se registra a nombre del paciente de la receta (51260); crea `fn_buscar_cliente_caja`, la búsqueda del cliente sin cuenta en caja por nombre o teléfono, que nunca devuelve el teléfono (D-119 punto 1) |
| Retiros de D-119 y D-123 en servicios (`036_retirar_pago_posterior_servicio_personalizado.sql`) | Quita `incidencia_servicio_sin_pagar`, `servicio.es_personalizado`, `servicio.se_paga_antes`, `solicitud_servicio.descripcion_personalizada` y `motivo_personalizado`, `turno.caja_vende_servicios`, `fn_turno_de_instante`, `fn_horario_al_llegar` y `fn_momento_incidencia_sin_pago`, con sus restricciones, índices y valores por omisión; la solicitud de servicio exige su horario completo (`ck_solicitud_servicio_horario_completo`, paquete D-110); redefine los procedimientos, funciones y vistas que leían lo retirado |
| Retiros de D-120, D-132 y D-142 (`037_retirar_ausencias_adendas_recetas_paciente.sql`) | Quita `indisponibilidad_doctor`, `adenda_receta`, `usp_agregar_ausencia_doctor` y su `_con_referencia`, `vw_ausencias_doctor`, `fn_citas_en_intervalo_doctor`, `usp_obtener_receta_paciente` y `usp_listar_recetas_paciente`; redefine `fn_bloque_para_inicio`, `fn_citas_cubiertas_doctor` (solo su comentario) y `usp_cambiar_horario_doctor_con_referencia` (mensaje del 51190). Sin números de error nuevos |
| Bloque de rúbrica 3P (`038_rubrica_3p.sql`) | Sin cambios de tablas ni columnas. Semilla (`007_datos_prueba.sql`): los cuatro pediatras (EMP-00045 a 00048) pasan a `atiende_menores = 1`, a pedido del dueño, para que la lista de personal de recepción y la reserva de menores los muestren como médicos que atienden menores xd. Nuevos: `usp_listar_recetas_doctor` (D-122, D-142, UI-D04: recetas emitidas del médico, `@identificador_doctor`, `@desde`, `@hasta`, `@texto`, `@pagina`, `@tamano`, `@total` OUTPUT; `medications` es JSON) y `usp_emitir_ticket_paciente` (D-147, D-51: `@identificador_personal`, `@id_paciente`, `@conjunto` opcional solo para pruebas; dos conjuntos, encabezado con `total` y líneas de `fn_ticket_paciente`; solo recepción o administración activas, si no 51016). Redefinidos: `usp_recetas_emitidas_medico` (018; el nombre se compara sin distinguir acentos), `usp_citas_por_nombre_medico` (017; acepta el título, el estado 6 sale con la etiqueta del catálogo «Atendida», excluye las pendientes con la ventana clínica vencida y recibe `@fecha_referencia` opcional) y `usp_listar_reembolsos_paciente` (013; parámetro nuevo al final `@retraso_minutos int = NULL`, de 1 a 1440 o 51009: una fila pendiente o en proceso con la antigüedad del barrido sale `completed` con `executedAt` = solicitud + retraso, sin escribir y sin tomar el candado `agenda_citas`). Permisos (`GRANT EXECUTE` a `rol_portal_paciente`): `usp_listar_bitacora_citas_paciente` (020, sin redefinir; nada sobre `vw_doctor_bitacora_citas` ni `bitacora_estado_cita`), `usp_listar_recetas_doctor` y `usp_emitir_ticket_paciente`; `usp_recetas_emitidas_medico` y `usp_citas_por_nombre_medico` siguen sin concesión |
| Red y sesiones, bloque 2 (`039_red_sesiones.sql`) | Sin cambios de tablas ni columnas. Redefine `usp_validar_sesion_con_referencia` (interno) y `usp_validar_sesion` (concedido) de 013 con `@minutos_inactividad_personal`, `@minutos_inactividad_paciente` y `@en_red_hospital` obligatorios: inactividad por rol (D-135) y 51280 para una sesión de personal fuera de la red, sin refrescar, revocar ni leer el actor (D-134) |
| Contraseña temporal, bloque 3 (`040_contrasena_temporal.sql`) | Sin cambios de tablas ni columnas. Agrega `usp_emitir_contrasena_temporal_con_referencia` (interno, sin concesión; recibe `@tipo_objetivo` `account`, `employee` o `patient`, `@id_objetivo`, el hash Argon2id y la fecha de referencia) y su envoltura `usp_emitir_contrasena_temporal` (concedida a `rol_portal_paciente`), y el valor `temporary_password_issued` del CHECK `ck_bitacora_evento_cuenta_evento_valido` por el ayudante de 013. Recepción emite a cuentas de paciente, doctor y cajero y el administrador a las de recepcionista (D-149; ninguna de administrador, P-02): guarda el hash, pone `debe_cambiar_contrasena = 1` (D-150), revoca todas las sesiones de la cuenta con el motivo `password_changed` y deja un evento sin valores. Lecturas PROVISIONALES del bloque, sin decisión del dueño: rechazar con 51290 la cuenta inactiva, revocar todas las sesiones y no cortar la racha de fallos de D-103. Prueba: `pruebas/prueba_contrasena_temporal.sql` |
| Médico, paciente y rutas públicas, bloque 4 (`041_medico_paciente_publico.sql`) | Tabla nueva `partida_alergia_receta` (alergias que agrega una consulta; inmutable tras el cierre por `trg_partida_alergia_receta_inmutable`, 51150; sin SELECT para la aplicación) y función `fn_motivo_caso_incompleto`. Médico: `usp_perfil_doctor`, `usp_expediente_doctor` (+ `_con_referencia`; se lee por folio de la cita del médico y trae cuatro conjuntos: encabezado, salud, consultas y resultados, con el contrato `DoctorPatientFile` de la rama de Diego), `usp_resultado_servicio_doctor` (+ `_con_referencia`), `usp_caso_incompleto_doctor` y la función interna `fn_doctor_puede_leer_expediente` (que usan los resultados de servicio; ventana D-24: estado efectivo 2, de 24 h antes del inicio al fin de la ventana clínica). Paciente y públicos: `usp_cuenta_propia_paciente`, `usp_elegir_reembolso_consulta_incompleta` (+ `_con_referencia`, D-79), `usp_consultar_pago_publico`, `usp_pagar_cita_publico` (D-139), `usp_consultar_exmenor`, `usp_activar_cuenta_exmenor` (+ `_con_referencia`, D-68) y `usp_habilitar_portal_paciente` (+ `_con_referencia`, D-137, D-150); candados de aplicación `registro_curp_<CURP>`, `menor_curp_<CURP>` y `correo_<SHA-256>` en ese orden. Redefine: `usp_guardar_consulta_con_referencia` y `usp_guardar_consulta` (018; `@alergias` al final), `usp_cerrar_consulta_con_referencia` (032; copia las alergias a `alergia_paciente` como del clínico), `usp_resultado_consulta` y `usp_resultado_receta` (018; `patientId`, `outcome` y un conjunto de alergias), `fn_consultas_doctor` y `vw_consultas_doctor` (`patientId`), `fn_beneficios_gratuitos` y `usp_listar_beneficios_gratuitos_con_referencia` (029; `caseReason`, `declaredBy`, `choiceAt` al final), `vw_citas_paciente` y `usp_listar_citas_paciente` (009, 013; `paidAt`, `doctorId`, `specialtyId`, `cancelledAt`, `cancellationReason` al final), `usp_horarios_doctor` (005; `roomId` y `room` al final) y `usp_pagar_cita_simulado_con_referencia` (014; `@codigo_publico` al final, excluyente con la cuenta). Concedidos a `rol_portal_paciente` solo los que no llevan referencia de tiempo. Lecturas PROVISIONALES sin decisión del dueño: las tres últimas consultas del expediente son las atendidas (estado 6) y las de atención incompleta (estado 8) salen solo como metadatos; un registro sin CURP no se habilita al portal (51309); la línea cancelada se muestra `canceled` en el pago público |
| Recepción, bloque 5 (`042_recepcion_pacientes_registro_bajas.sql`) | Sin cambios de tablas ni columnas. Agrega, cada uno con interno `_con_referencia` sin concesión y envoltorio concedido, `usp_cambiar_estado_paciente` (D-125), `usp_cambiar_estado_tecnico` (D-126), `usp_registrar_menor_recepcion` (D-124) y `usp_listar_reposiciones_recepcion`; y solo envoltorio `usp_buscar_pacientes_recepcion`, `usp_ficha_paciente_recepcion` (parámetro `@conjunto` opcional para las pruebas), `usp_agendar_cita_recepcion`, `usp_detalle_cita_recepcion` (ídem) y `usp_detalle_servicio_recepcion`. Redefine `usp_vincular_menor_tutor_con_referencia` (034; candado y revalidación del tutor, D-125) y `fn_registro_llegadas` (017; rama de servicios con `UNION ALL`; `vw_registro_llegadas` se refresca), `vw_consultas_en_curso_recepcion` (018; columna `arrivedAt` y consulta nunca iniciada, D-140), `usp_declarar_consulta_incompleta_con_referencia` (018; D-140), `vw_seguimiento_recepcion` (009; sin «Sin llegada a 15 minutos», D-131) y `usp_listar_beneficios_gratuitos_recepcion` (029; 51242). Errores 51340 a 51344. No toca 038 a 041 |
| Administración, bloque 6 (`043_administracion_bitacoras_busqueda.sql`) | Sin cambios de tablas ni columnas; no redefine ningún objeto. Agrega cuatro procedimientos de lectura concedidos a `rol_portal_paciente`: `usp_listar_bitacora_eventos_cuenta` (periodo, tipo exacto, cuenta exacta, página y total; sin `acceso_intentado`), `usp_buscar_personas_admin` (2 a 100 caracteres, dos conjuntos de hasta 20 filas, `@conjunto` opcional), `usp_vinculos_tutor_admin` y `usp_registro_cliente_sin_cuenta_admin` (tres conjuntos, `@conjunto` opcional; 51360). Resuelven al administrador por `@identificador_administrador` (D-87). Agrega la cabecera `SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON` a 002, 006, 015, 022, 023, 025, 026, 029 y 034 sin cambiar ningún objeto |
| Rol de base de datos | `rol_portal_paciente` |
| Inicio de sesión y usuario | `app_hospital` |

## Decisiones
- La tabla `doctor` conserva ese nombre (no `medico`), coherente con `fn_horarios_doctor` y `vw_agenda_doctor`.
- Los valores codificados de las listas CHECK se mantienen en inglés, igual que en el diccionario (respuesta del propietario, 2026-11-30).
- Los parámetros de los procedimientos están en español.
- Las columnas de resultado que lee la aplicación llevan alias con los nombres del contrato de la API.
- Los textos de estado siguen el lienzo del Paciente (D-86).

## Ajustes de lienzo
`ajustes-lienzo.csv` (misma carpeta) lista las diferencias deliberadas con `docs/07-data-model.md` que aplica el esquema (D-86): `bloque_horario.id_turno` (PAC-08), `codigo_referencia` de `linea_captura` y `evento_proveedor_pago` como `char(20)` (PAC-04) y la columna nueva `llegada.documento_identidad_otro` `nvarchar(60)` (REC-14), el nombre de la identificación cuando el tipo es otro. La fuente es `plans/2026-11-30-artifact-alignment.md`; `scripts/db_check_map.py` usa estos tipos en lugar de los del diccionario para esas columnas.

## Registro de errores
Números que lanzan los procedimientos con `THROW` y nombre de `ErrorCode` que les da la aplicación (`app/server/errors.ts`).

**Bloques reservados (M0, 2026-12-04; 027–030 por el integrador, 2026-12-05).** `026_integracion_servicios.sql` usa los bloques de 019 y 021. Cada migración nueva usa solo su bloque; los números ya usados no cambian. Los bloques de 013 (51075–51083) y 014 (51110–51112) conservan sus números; la marca PROVISIONAL de sus filas se refiere a su texto, no al número.

| Bloque | Migración | Módulo |
| --- | --- | --- |
| 51050–51059 | `017_listas_llegadas.sql` | M4 listas |
| 51060–51074 | `016_registro_personas.sql` | M1/M2 registro de pacientes y de personal |
| 51084–51089 | `015_corte_identidad.sql` | M1 corte (si necesita números nuevos) |
| 51090–51099 | `022_disparador_insercion_bitacora.sql` | Disparador de inserción de la bitácora (D-115, rúbrica 3P) |
| 51113–51119 | `014_pagos_en_linea.sql` | M3 (reservados) |
| 51120–51139, internos 50020–50022 | `021_d94_servicios_hospital.sql` | Fase 9 (D-94); 51120, 51127, 51128 y 51132 retirados por 035 y 036 (D-119) |
| 51140–51159 | `018_consultas.sql` | M5 consulta y receta |
| 51160–51179 | `019_servicios.sql` | M6 servicios |
| 51180–51189 | `020_administracion_lecturas.sql` | M8 lecturas |
| 51190–51209 | `027_personal_horarios.sql` | Horarios por bloques (SPEC-011); 51194 y 51195 retirados por 037 (D-132) |
| 51210–51219 | `028_perfil_alta_paciente.sql` | Alta propia del paciente y perfil de salud (SPEC-010) |
| 51220–51229 | `029_reposicion_gratuita.sql` | Seguimiento y reposición gratuitos (D-80, SPEC-006) |
| 51230–51249 | `030_administracion_revision.sql` | Expedientes y bitácora del catálogo (SPEC-018, ADM-28); la cola de revisión y las anulaciones (51230–51240) se retiraron en 035 (D-119) |
| 51250–51259 | `034_menores_tutor.sql` | Agregar, volver a vincular y desvincular menores (D-67, D-133) |
| 51260–51269 | `035_retirar_anulaciones_incidencias_venta.sql` | Retiros de D-119 en ventas |
| 51270–51279 | `036_retirar_pago_posterior_servicio_personalizado.sql` | Retiros de D-119 y D-123 en servicios |
| 51280–51289 | `039_red_sesiones.sql` | Bloque 2: red del hospital para todo el personal y vencimiento por inactividad según el rol (D-122, D-134, D-135) |
| 51290–51299 | `040_contrasena_temporal.sql` | Bloque 3: contraseña temporal nueva, D-136 y D-149; usa 51290 y deja 51291–51299 sin usar |
| 51300–51319 | `041_medico_paciente_publico.sql` | Bloque 4: médico, paciente y pago público; usa 51301–51311 y 51319 (guarda de construcción), deja 51300 y 51312–51318 sin usar; incluye 51300–51309, que 038 tenía reservado de forma provisional y no usó (038 reutiliza 51009, 51016, 51022, 51082, 51180, 51181 y 51242); su reserva pasó a 51320–51339 |
| 51320–51339 | `038_rubrica_3p.sql` (reservado) | Hueco libre reservado para un número propio del ticket de la rúbrica 3P, si el dueño lo pide (el bloque provisional 51300–51309 de 038 no se usó y pasó al bloque 4) |
| 51340–51349 | 042 | Bloque 5: recepción (51340 a 51344 en uso; 51345 a 51349 sin usar) |
| 51360–51369 | 043 | Bloque 6: administración, bitácoras y búsqueda (51360 y 51369 en uso; 51361 a 51368 sin usar) |
| 51370–51379 | (reservado) | Bloque 7: clientes sin cuenta y datos de demostración (no construido; no lo usa el bloque 6) |

| Número | ErrorCode | Significado |
| --- | --- | --- |
| 51001 | `SLOT_TAKEN` (409) | El horario ya fue ocupado |
| 51002 | `OUTSIDE_DOCTOR_SCHEDULE` (422) | Fuera de la agenda del médico |
| 51003 | `TOO_SOON_48H` (422) | Menos de 48 horas de anticipación |
| 51004 | `TOO_FAR_3_MONTHS` (422) | Más de 3 meses de anticipación |
| 51005 | `PENDING_WITH_SAME_DOCTOR` (409) | Ya hay una cita pendiente con ese médico |
| 51006 | `AGE_SPECIALTY_MISMATCH` (422) | La especialidad no corresponde a la edad |
| 51007 | `PATIENT_INACTIVE` (403) | El paciente no está activo |
| 51008 | `DOCTOR_OR_SPECIALTY_INACTIVE` (422) | Médico o especialidad inactivos |
| 51009 | `VALIDATION_ERROR` (400) | Formulario, actor o datos no válidos; en llegadas, también el nombre de la identificación mal enviado |
| 51010 | `AGENDA_BUSY` (503) | La agenda está ocupada; se reintenta |
| 51011 | `CHECKIN_NOT_PAID` (422) | La cita no está pagada |
| 51012 | `CHECKIN_ALREADY_DONE` (409) | La llegada ya fue registrada |
| 51013 | `CHECKIN_WRONG_STATUS` (422) | La cita no está en estado para registrar la llegada |
| 51014 | `CHECKIN_OUTSIDE_WINDOW` (422) | Fuera de la ventana de llegada (D-43) |
| 51015 | `CHECKIN_GUARDIAN_REQUIRED` (422) | Un menor solo llega con su tutor presente (D-70); también la llegada a un servicio de un menor sin su tutor presente (019) |
| 51016 | `INTERNAL_ERROR` (500) | La recepcionista de demostración configurada no está disponible (D-87); error del servidor |
| 51017 | `CANCEL_NOT_ALLOWED` (409) | La cita no se puede cancelar en su estado actual (también: recepción no cancela un seguimiento ni una reposición gratuitos, REC-33) |
| 51018 | `CANCEL_AFTER_START` (422) | La cita ya comenzó; no se cancela |
| 51019 | `APPOINTMENT_NOT_FOUND` (404) | La cita no existe para este paciente (una ajena y una inexistente dan lo mismo) |
| 51020 | `REFUND_ALREADY_EXISTS` (409) | Ya existe un reembolso para ese pago (regla provisional, pregunta abierta (4) de SPEC-013) |
| 51021 | `CANCEL_ACCOUNT_UNAUTHORIZED` (403) | No hay una cuenta activa autorizada para cancelar la cita del paciente (la propia o la del tutor activo de un menor) |
| 51022 | `INTERNAL_ERROR` (500) | La cuenta de médico de demostración configurada (`DEMO_DOCTOR_LOGIN`) no está disponible (D-87); error del servidor, `010_solicitudes_cancelacion.sql` |
| 51023 | `CANCEL_REQUEST_NOT_ALLOWED` (422) | Solo se puede solicitar la cancelación de una cita pagada, sin receta y que no ha comenzado (MED-19) |
| 51024 | `CANCEL_REQUEST_ALREADY_PENDING` (409) | Ya hay una solicitud de cancelación pendiente para la cita |
| 51025 | `CANCEL_REQUEST_NOT_PENDING` (409) | La solicitud ya no está pendiente (otra decisión llegó primero) |
| 51026 | `CANCEL_REQUEST_APPOINTMENT_CHANGED` (409) | La cita ya no está en estado 2 o ya tiene receta (la consulta empezó): la decisión no procede |
| 51027 | `CANCEL_REQUEST_TOO_LATE` (422) | La cita ya comenzó: la solicitud no puede decidirse (pregunta abierta de SPEC-014) |
| 51028 | `SALE_TOTAL_CHANGED` (409) | El total a los precios actuales del catálogo difiere del total que mostró la pantalla; no se escribió nada (SPEC-015) |
| 51030 | `INSUFFICIENT_STOCK` (409) | Una línea pide más que la existencia actual (SPEC-015) |
| 51031 | `PRESCRIPTION_VERIFICATION_INVALID` (422) | Verificación de receta faltante, sin confirmar, incompleta para un antibiótico (sin la anotación en el registro), enviada en una venta sin antibiótico o mal formada |
| 51032 | `PRESCRIPTION_NOT_FOUND` (404) | El folio de la receta del hospital no existe o la receta no está emitida |
| 51033 | `MEDICATION_UNAVAILABLE` (422) | El medicamento no existe o está inactivo |
| 51034 | `COLLECTION_TOKEN_CONFLICT` (409) | El token de cobro ya se usó en otra venta |
| 51035 | `SALE_NOT_FOUND` (404) | Venta no encontrada; ningún procedimiento de `012` la lanza: la ruta del recibo la responde cuando `vw_recibos_caja` no tiene la fila |
| 51037 | `CASHIER_ACTOR_UNAVAILABLE` (500) | La cuenta de cajero de demostración configurada no está disponible, está inactiva o es de otro rol (D-87); error del servidor, `012_ventas_caja.sql`. Se lanza antes de leer o escribir |
| 51038 | `BUYER_NOT_FOUND` (404) | El paciente o el cliente sin cuenta comprador no existe |
| 51039 | `IMMUTABLE_RECORD` (409) | Actualización o borrado de un movimiento de inventario, una línea de venta, una verificación o una venta finalizada, por cualquier identidad |
| 51040 | `ADMIN_ACTOR_UNAVAILABLE` (500) | La cuenta de administrador de demostración configurada no está disponible, está inactiva o es de otro rol (D-87); error del servidor, `011_catalogos_admin.sql`. Se lanza antes de leer o escribir (SPEC-017 CA-06) |
| 51041 | `CATALOG_VALIDATION` (400) | Datos de catálogo faltantes o no válidos: nombre vacío o más largo que la columna, precio no positivo, código de especialidad que no son tres letras mayúsculas, código de consultorio de más de 10 caracteres, cantidad no válida o que haría pasar la existencia del máximo entero, motivo de más de 300 caracteres, lista de especialidades de un servicio que no es un arreglo JSON de enteros de 1 a 32767 sin repetidos y de a lo sumo 50 elementos (D-96); un texto de solo espacios, tabuladores o saltos de línea cuenta como vacío |
| 51042 | `CATALOG_NOT_FOUND` (404) | El registro del catálogo no existe (especialidad, servicio, medicamento o consultorio) |
| 51043 | `CATALOG_DUPLICATE` (409) | Nombre o código repetido, código institucional de la especialidad que se intenta cambiar, o nombre de especialidad reservado (`Servicios generales`, el laboratorio general, D-83) |
| 51044 | `SPECIALTY_IN_USE` (409) | La especialidad no se puede desactivar: doctores activos, citas futuras agendadas o pagadas, menos de diez activas (RN-18), servicios activos cuyo único vínculo vigente con una especialidad activa es el suyo (D-104: con otra especialidad activa solo se retira ese vínculo), técnicos activos o servicios pagados por realizarse en su laboratorio, contando solo el vínculo vigente del servicio (D-78, D-84); una cita agendada con el plazo de pago vencido no cuenta |
| 51045 | `SERVICE_RULE` (422) | Regla de servicios: ámbito no válido, liga que no corresponde al ámbito (general ninguna, de especialidad una o varias, D-96; lista vacía para un servicio de especialidad o con elementos para uno general) o especialidad inactiva (o, al reactivar un servicio, ninguna especialidad activa entre sus vínculos, D-104), servicio con reservas pagadas por realizarse que cambia de ámbito o de especialidad, servicio inactivo que cambia de ámbito o de especialidad sin reactivarse, o menos de tres servicios activos (RN-18); también el renombre de una especialidad mientras alguna solicitud viva (por realizar, pendiente de cobro o con llegada) tenga congelado su laboratorio con el nombre anterior (revisión del 2026-12-06, 019) |
| 51046 | `MEDICATION_RULE` (422) | Regla de medicamentos: fracción no válida (solo se venden las IV a VI, D-119) o marca de antibiótico fuera de la fracción IV (RN-60, RN-61) |
| 51047 | `ROOM_IN_USE` (409) | El consultorio lo usa un bloque de horario vigente y no se puede desactivar (D-73) |
| 51048 | `STOCK_RULE` (422) | La existencia quedaría negativa o falta el motivo del ajuste (CA-10, CA-11) |
| 51060 | `CURP_TAKEN` (409) | 016. Ya existe una cuenta de paciente ligada a esa CURP (D-60) |
| 51061 | `CURP_FORMER_LINKED_MINOR` (409) | 016. La CURP es de un menor que tuvo vínculo de tutor y ya es adulto: «Active su cuenta» (ACC-07) |
| 51062 | `REGISTRATION_UNDER_18` (422) | 016. El registro es para adultos; un menor lo agrega su tutor |
| 51063 | `CURP_RECORD_WITHOUT_ACCOUNT` (409) | 016. D-137. La CURP ya está registrada en recepción sin cuenta; no se liga ni se duplica: recepción habilita el portal de ese registro con una identificación oficial (`usp_habilitar_portal_paciente`, 041) |
| 51064 | `STAFF_DUPLICATE` (409) | 016. CURP, número de empleado o cédula repetidos |
| 51065 | `PATIENT_ALREADY_REGISTERED` (409) | 016. Recepción: el paciente ya está registrado sin cuenta |
| 51066 | `DOCTOR_DEACTIVATION_BLOCKED` (409) | 016. PROVISIONAL (decisión del dueño del 2026-12-04). La baja del médico se rechaza con citas en estado efectivo 1 o 2; los folios van en el mensaje de SQL y no llegan a la API |
| 51067 | `TECHNICIAN_LABORATORY_INVALID` (422) | 016. Laboratorio del técnico no válido (Medicina general, especialidad inactiva o combinación incorrecta, REC-38) |
| 51068 | `IDENTIFIER_SEQUENCE_EXHAUSTED` (500) | 016. Se agotó la secuencia del identificador institucional (D-27) |
| 51075 | `SESSION_INVALID` (401) | PROVISIONAL (013, bloque 51075 a 51083; el bloque definitivo lo asigna M0 o el integrador). La sesión no es válida: no existe, está revocada o venció por vida máxima o inactividad, o su cuenta está inactiva |
| 51076 | `ACCOUNT_INACTIVE` (403) | PROVISIONAL. La cuenta está inactiva (la aplicación lo revela solo después de verificar la contraseña, RNF-11) |
| 51077 | `PASSWORD_STALE` (409) | PROVISIONAL. La contraseña cambió mientras se procesaba la solicitud (compare-and-set); en el inicio de sesión se responde como `LOGIN_FAILED` |
| 51078 | `EMAIL_TAKEN` (409) | PROVISIONAL. Ya existe una cuenta con ese correo de acceso (D-60, D-64) |
| 51079 | `ACCOUNT_ACTION_NOT_ALLOWED` (403) | PROVISIONAL. La cuenta no puede hacer ese cambio o el destino no está permitido (D-35, D-47, D-71, P-02); la baja de un doctor también la rechaza mientras falte la revisión de citas de M2 (REC-35); también la compra de servicios en línea de un tutor para un paciente adulto (PROVISIONAL PD-4, 019) |
| 51080 | `ACCOUNT_STATE_UNCHANGED` (409) | PROVISIONAL. La cuenta ya está en ese estado |
| 51081 | `ACCOUNT_NOT_FOUND` (404) | PROVISIONAL. La cuenta o el empleado con cuenta no existe; también: empleado sin cuenta (un técnico) o paciente sin cuenta en la contraseña temporal (040) |
| 51082 | `PATIENT_ACCESS_DENIED` (403) | PROVISIONAL. El paciente no pertenece a la cuenta ni a un menor con vínculo activo de tutor |
| 51083 | `INTERNAL_ERROR` (500) | PROVISIONAL. Error de programación: se intentó cambiar el dueño, el token o la revocación de una sesión (`trg_sesion_usuario_inmutable`) |
| 51090 | `INTERNAL_ERROR` (500) | D-115 (022). La fila de la bitácora de estado no corresponde a su cita (folio, especialidad o inicio distintos); solo la causa un error de programación o un INSERT directo |
| 51110 | `PAYMENT_KEY_REUSED` (422) | PROVISIONAL (014, bloque 51110 a 51119). La misma clave de idempotencia del pago se usó con otro contenido |
| 51111 | `PAYMENT_NOT_APPLICABLE` (409) | PROVISIONAL. La cita no tiene pago pendiente (cita gratuita o sin línea de captura) |
| 51112 | `RECEIPT_NOT_AVAILABLE` (409) | PROVISIONAL. El comprobante solo existe para una cita pagada |
| 51140 | `CONSULTATION_NOT_CHECKED_IN` (422) | Recepción aún no registra la llegada del paciente; la consulta no se inicia (`018_consultas.sql`) |
| 51141 | `CONSULTATION_WRONG_STATUS` (422) | La cita no está en estado 2 (de consulta) |
| 51142 | `CONSULTATION_STALE_REVISION` (409) | Otro guardado llegó antes: la revisión es vieja y no se escribió nada (D-30, RN-45); también un cierre con revisión vieja |
| 51143 | `CONSULTATION_NOT_IN_PROGRESS` (409) | No hay una consulta en curso: ya cerrada, ya incompleta o sin iniciar; nada reabre una receta cerrada |
| 51144 | `CONSULTATION_WINDOW_CLOSED` (422) | Terminó la ventana clínica de 24 horas y la consulta quedó incompleta (D-57; P-05 PROVISIONAL: el límite exacto ya está fuera) |
| 51145 | `CONSULTATION_REQUIRED_FIELDS` (422) | Para cerrar faltan diagnóstico, tratamiento o desenlace |
| 51146 | `INCOMPLETE_DECLARATION_NOT_ALLOWED` (422) | La declaración de atención incompleta no procede: sin consulta iniciada (Q-8), «sin atención» con receta en curso (C-35) o fuera de lo que recepción puede declarar (MED-07/REC-30). 042 (D-140): recepción sí declara una consulta nunca iniciada si hay llegada y llegó la hora de inicio, con atención `none` (lectura PROVISIONAL de D-140: desde la hora de inicio y solo `none`, pregunta abierta 7.2 de `plans/2026-12-09-block-5-open-questions.md`); el médico sigue con 51146 sin consulta iniciada, y sin llegada o antes de la hora recepción también recibe 51146 |
| 51147 | `CONSULTATION_PRESCRIPTION_NOT_FOUND` (404) | La receta final no existe para este lector (ajena, inexistente, en curso o incompleta dan lo mismo; el lector es el doctor, D-142) |
| 51150 | `PRESCRIPTION_IMMUTABLE` (409) | Actualización o borrado de una receta emitida o incompleta o de sus líneas, por cualquier identidad (disparadores de `018`) |
| 51151 | `CONSULTATION_BEFORE_START` (422) | La consulta no empieza ni se cierra antes de la hora programada (MED-21 PROVISIONAL) |
| 51152 | `INTERNAL_ERROR` (500) | Interno: `usp_marcar_consulta_incompleta` se llamó sin transacción o sin los candados (error de programación) |
| 51153 | `INTERNAL_ERROR` (500) | Interno: un nombre por congelar en la receta pasa de 200 caracteres (180 hasta `032_correcciones_escaneo.sql`) |
| 51180 | `PERIOD_INVALID` (400) | Lecturas de bitácoras (020): el fin del periodo es anterior a su inicio o una fecha queda fuera de 2000-01-01 a 2999-12-31 |
| 51181 | `READ_FILTER_INVALID` (400) | Lecturas de bitácoras (020): folio con otro formato o en blanco, página o tamaño de página fuera de rango (página de 1 a 1 000 000, tamaño de 1 a 100), o paciente indicado por identificador y por nombre a la vez o por ninguno, o nombre de menos de 3 caracteres |
| 51120 | — | Retirado por 036 (D-119, camino A): la caja cobra servicios a cualquier hora (D-83) y no hay regla de noche; el número no se reutiliza |
| 51121 | `SERVICE_COLLECTION_EXPIRED` (409) | Compra en el hospital (021): una compra «Pendiente de cobro» ya pasó su inicio + 15 min (inclusivo en s+15); recepción la reprograma (D-94 punto 5, D-109) |
| 51122 | — | Reservado (021); sin usar: la llegada de una compra «Pendiente de cobro» usa 51167 de 019 |
| 51123 | `SERVICE_NOT_COLLECTIBLE` (409) | Compra en el hospital (021): la solicitud ya está pagada (en línea o en otra venta, RN-33), o no está en «Pendiente de cobro» (solo se cobran esas; rechazo defensivo, 035) |
| 51124 | `SERVICE_BUYER_MISMATCH` (422) | Compra en el hospital (021): el comprador de la venta no es la persona de la compra, o un comprador que solo da su nombre lleva servicios (RN-16) |
| 51125 | `SERVICE_PURCHASE_NOT_FOUND` (404) | Compra en el hospital (021): la solicitud de servicio que se cobra o se reprograma no existe |
| 51126 | `SERVICE_REGISTRATION_KEY_CONFLICT` (409) | Compra en el hospital (021): la clave de registro ya se usó con otra persona u otros servicios u horarios |
| 51127 | — | Retirado por 036 (D-119): ya no hay incidencia «Servicio realizado sin pagar»; el número no se reutiliza |
| 51128 | — | Retirado por 036 (D-119): ya no hay incidencia «Servicio realizado sin pagar»; el número no se reutiliza |
| 51129 | `SERVICE_RESCHEDULE_NOT_ALLOWED` (422) | Compra en el hospital (021): solo se reprograma una compra «Pendiente de cobro» y solo cuando su cobro ya venció (PROVISIONAL, lectura de D-109) |
| 51130 | `SERVICE_NOT_SELLABLE` (422) | Compra en el hospital (021): el servicio no existe o está inactivo, o la especialidad no está ligada, está inactiva o sobra en un servicio general (D-96) |
| 51131 | `SERVICE_START_RULE` (422) | Compra en el hospital (021): el inicio no cae en la rejilla de 30 minutos, es anterior al siguiente espacio, llega a tres meses (D-74) o abarca dos turnos (PROVISIONAL P-24) |
| 51132 | — | Retirado por 035 (D-119): la venta ya no incluye cobros obligatorios de servicios realizados y sin pagar; el número no se reutiliza |
| 51133–51139 | — | Reservados (021); sin usar |
| 51160 | `ONLINE_SERVICE_NOT_BOOKABLE` (422) | Compra en línea (019): un servicio inexistente, inactivo, no reservable en línea, o una especialidad que no lo ofrece (liga vigente y activa, especialidad activa; D-96); un servicio general con especialidad o uno de especialidad sin ella |
| 51161 | `ONLINE_SERVICE_START_INVALID` (422) | Compra en línea (019): el inicio es anterior al siguiente espacio estrictamente posterior (PROVISIONAL A-1), llega a tres meses (D-74, RN-48) o abarca dos turnos (PROVISIONAL P-24) |
| 51162 | `ONLINE_SERVICE_KEY_REUSED` (409) | Compra en línea (019): la misma clave de idempotencia se envió con otro paciente, otras líneas u otro resultado simulado |
| 51163 | — | Reservado (019); sin usar |
| 51164 | — | Reservado (019); sin usar |
| 51165 | `PATIENT_SERVICE_NOT_FOUND` (404) | Lecturas del paciente (019): la compra o la solicitud no existe o es de otro paciente (el mismo error en los dos casos) |
| 51166 | `SERVICE_RESULT_NOT_READY` (409) | Lecturas del paciente (019): el servicio aún no queda Realizado con su resultado simulado |
| 51167 | `SERVICE_CHECKIN_PENDING_COLLECTION` (422) | Llegada a un servicio (019): la compra está «Pendiente de cobro»; primero se cobra en caja (D-94 punto 3) |
| 51168 | `SERVICE_CHECKIN_ALREADY_DONE` (409) | Llegada a un servicio (019): ya tiene llegada |
| 51169 | `SERVICE_CHECKIN_WRONG_STATE` (422) | Llegada a un servicio (019): la solicitud no está por realizar (Realizado o No acudió) |
| 51170 | `SERVICE_CHECKIN_OUTSIDE_WINDOW` (422) | Llegada a un servicio (019): fuera de la ventana de 15 minutos antes a 15 minutos después del inicio (D-83); no aplica al servicio sin horario que agregó la caja (D-110) |
| 51171 | — | Retirado por 036 (paquete D-110, que depende de D-119): toda solicitud nace con su horario, así que la llegada no asigna uno; el número no se reutiliza |
| 51172 | `SERVICE_TECHNICIAN_INVALID` (422) | Llegada a un servicio (019, D-84): el técnico no existe, está inactivo, no es del laboratorio del servicio o ya atiende otro servicio que se traslapa |
| 51173–51179 | — | Reservados (019); sin usar |
| 51190 | `SCHEDULE_RULE` (422) | Horarios (027): un bloque no cabe en un turno de consultas, mide menos de 120 minutos, se traslapa o toca otro del mismo turno (sin descanso, D-127; 037 reescribe el mensaje: «Dos bloques del mismo turno no pueden traslaparse ni tocarse; únalos»), usa un consultorio inactivo o inexistente, la fecha de vigencia es pasada, o ya hay un cambio programado desde esa fecha o después |
| 51191 | `SCHEDULE_ROOM_CONFLICT` (409) | Horarios (027): otro médico tiene el consultorio en esas horas y vigencia (D-73) |
| 51192 | `SCHEDULE_STRANDS_APPOINTMENTS` (409) | Horarios (027): alguna cita en estado efectivo 1 o 2 que hoy cabe en el horario quedaría fuera (RN-04); los folios (hasta 20) van en el mensaje y la aplicación los devuelve en `folios` |
| 51193 | `SCHEDULE_UNCHANGED` (409) | Horarios (027): el horario pedido ya es el vigente; nada que cambiar |
| 51194 | — | Retirado por 037 (D-132): ya no hay ausencias; el número no se reutiliza |
| 51195 | — | Retirado por 037 (D-132): ya no hay ausencias; el número no se reutiliza |
| 51210 | `ALLERGY_NOT_FOUND` (404) | 028. La alergia no existe en el expediente de ese paciente (también cuando es de otro paciente: no se distingue) |
| 51211 | `ALLERGY_NOT_WITHDRAWABLE` (409) | 028. La alergia la registró un médico o ya está retirada |
| 51212 | `HEALTH_REPORT_NOT_ALLOWED` (403) | 028. La cuenta ve al paciente pero no puede declarar sus datos: un tutor sobre alguien de 18 años o más (CA-13), o el tutor al editar el teléfono o género de un menor (D-64) |
| 51213 | (sin uso) | 028. Lo tenía el tipo de sangre autodeclarado, que se quitó (D-34, D-46, D-61 y D-66 solo permiten declarar alergias, estatura y peso); no se reasigna |
| 51214 | `HEALTH_RECORD_BUSY` (409) | 028. Una llave duplicada en una carrera sobre el expediente; se reintenta |
| 51220 | `FREE_APPOINTMENT_NOT_ELIGIBLE` (422) | Seguimiento y reposición gratuitos (`029_reposicion_gratuita.sql`, D-80). La cita original no está en estado 7 ni en estado 8 con su caso, o es ya una cita gratuita (PROVISIONAL sin ID 1: una gratuita no genera otra; D-101 solo respalda el No acudió, el resto toca P-28) |
| 51221 | `FREE_APPOINTMENT_ALREADY_USED` (409) | El beneficio ya se usó o se perdió: una sola gratuita por cita original (`uq_reemplazo_cita_original`); si el paciente la canceló pierde el beneficio sin reembolso (D-80) |
| 51222 | `FREE_APPOINTMENT_WINDOW_EXPIRED` (422) | Pasaron 48 horas desde la apertura del caso (seguimiento) o desde inicio + 15 minutos de la original (reposición, D-102) |
| 51223 | `FREE_APPOINTMENT_REFUND_CHOSEN` (409) | El paciente ya eligió el reembolso del caso de consulta incompleta (D-79); no hay seguimiento gratuito |
| 51224 | `FREE_APPOINTMENT_SPECIALTY_MISMATCH` (422) | El médico elegido no es de la especialidad de la cita original (la especialidad no cambia, D-80) |
| 51230–51240 | — | Retirados por 035 (D-119): anulación de venta (solicitud, decisión, folio ANU, inmutabilidad), cola de revisión del administrador e incidencias de venta; los números no se reutilizan |
| 51242 | `PATIENT_RECORD_NOT_FOUND` (404) | El paciente del expediente no existe (SPEC-018) |
| 51244 | `CATALOG_LOG_IMMUTABLE` (409) | La bitácora de cambios del catálogo es de solo inserción (ADM-28; RN-17) |
| 51250 | `MINOR_INVALID` (400) | Datos del menor no válidos: CURP, nombre, género, parentesco o fecha de nacimiento (`034_menores_tutor.sql`) |
| 51251 | `MINOR_ADULT` (422) | La CURP o la fecha de nacimiento son de alguien de 18 años o más (D-67) |
| 51252 | `MINOR_OTHER_GUARDIAN` (409) | El menor tiene un vínculo activo con otro tutor (D-67) |
| 51253 | `MINOR_ALREADY_LINKED` (409) | El menor ya está vinculado a esta cuenta |
| 51254 | `MINOR_BIRTH_MISMATCH` (422) | Al volver a vincular, la fecha de nacimiento escrita no coincide con la registrada |
| 51255 | `MINOR_NOT_LINKABLE` (409) | El expediente existe pero esta cuenta nunca fue su tutora, o tiene cuenta propia: no se vincula desde el portal (D-67) |
| 51256 | `MINOR_NOT_LINKED` (404) | Desvincular a alguien sin vínculo activo con esta cuenta; solo el tutor desvincula (D-133) |
| 51257 | `MINOR_LINK_RACE` (409) | Otra operación vinculaba la misma CURP al mismo tiempo |
| 51260 | `PRESCRIPTION_PATIENT_MISMATCH` (422) | 035. La venta con receta del hospital se registra a nombre del paciente de la receta (D-119, RN-31): otro paciente, un cliente sin cuenta o un nombre libre como comprador; el mensaje pide dejar el comprador vacío o elegir a ese paciente |
| 51261 | — | 035, solo construcción (sin `ErrorCode`): la migración se detiene porque hay medicamentos de fracción I a III |
| 51262 | — | 035, solo construcción: la migración se detiene porque otra tabla apunta a las tablas de anulaciones o de incidencias de venta |
| 51263 | — | 035, solo construcción: la comprobación final encontró algo retirado que sigue vivo |
| 51270 | — | 036, solo construcción: la migración se detiene sin cambiar nada porque un módulo que no redefine ni retira aún lee lo que se retira (035 sin aplicar) |
| 51271 | — | 036, solo construcción: otra tabla apunta a `incidencia_servicio_sin_pagar` |
| 51272 | — | 036, solo construcción: queda un servicio personalizado sembrado |
| 51273 | — | 036, solo construcción: una llave primaria o restricción única usa una columna que se retira |
| 51274 | — | 036, solo construcción: la comprobación final encontró algo retirado que sigue vivo o falta el CHECK de horario completo |
| 51275 | — | 036, solo construcción: hay solicitudes de servicio sin horario completo, que el CHECK nuevo rechazaría |
| 51280 | `OUTSIDE_HOSPITAL_NETWORK` (403) | 039. Una sesión de personal validada desde fuera de la red del hospital (D-134): no se refresca la actividad, no se revoca y no se lee el actor; también lo responde el servidor al inicio de sesión del personal desde fuera, antes de cualquier lectura |
| 51290 | `TEMPORARY_PASSWORD_ACCOUNT_INACTIVE` (409) | 040. No se genera una contraseña temporal: la cuenta, o el registro del empleado o del paciente, está inactiva. Lectura PROVISIONAL, sin decisión del dueño |
| 51300 | — | 041. Reservado y sin usar: los rangos de fechas del bloque usan 51180 (`usp_validar_filtros_lectura`) y no tienen tope de días |
| 51301 | `PATIENT_RECORD_NOT_AVAILABLE` (404) | 041. Lectura de un resultado de servicio (`usp_resultado_servicio_doctor`): el expediente de ese paciente no está disponible para el médico: respuesta única para un paciente inexistente, uno sin cita del médico en estado efectivo 2 y uno fuera de la ventana (de 24 h antes del inicio al fin de la ventana clínica; D-24, D-114) |
| 51302 | `SERVICE_RESULT_NOT_FOUND` (404) | 041. El resultado del servicio no existe o no está realizado, o no es del paciente (`usp_resultado_servicio_doctor`) |
| 51303 | `ALLERGY_LINE_DUPLICATED` (400) | 041. Una alergia repetida en la lista de la consulta (sin distinguir mayúsculas ni espacios sobrantes; los acentos sí distinguen) |
| 51304 | `INCOMPLETE_CASE_NOT_FOUND` (404) | 041. La consulta no tiene un caso de atención incompleta (`usp_caso_incompleto_doctor`, `usp_elegir_reembolso_consulta_incompleta`) |
| 51305 | `INCOMPLETE_CASE_NOT_AWAITING` (409) | 041. El caso ya tiene un seguimiento elegido; repetir el reembolso no da error y responde `replayed = 1` (D-79, D-80) |
| 51306 | `INCOMPLETE_CASE_NO_PAYMENT` (409) | 041. La cita no tiene un pago en línea que reembolsar (por ejemplo, una cita gratuita de seguimiento). PROVISIONAL, sin decisión del dueño |
| 51307 | `PUBLIC_PAYMENT_NOT_FOUND` (404) | 041. Pago público (D-139): el folio y la línea de captura no coinciden; es el único error de búsqueda, con el mismo texto para folio inexistente, código ajeno, formato no válido o cita sin línea |
| 51308 | `FORMER_MINOR_NOT_ELIGIBLE` (409) | 041. La CURP ya no puede activar una cuenta de exmenor (D-68): cambió su estado entre la consulta y la activación, o nunca fue elegible (incluye un registro inactivo, D-125) |
| 51309 | `PORTAL_ACCESS_NOT_ALLOWED` (409) | 041. Recepción no puede habilitar el portal de ese registro (D-137): paciente inactivo, menor de edad, con cuenta o sin CURP (esto último PROVISIONAL: la restricción `ck_paciente_curp_con_cuenta` lo exigiría) |
| 51310 | `RECORD_APPOINTMENT_NOT_FOUND` (404) | 041. El expediente por folio (`usp_expediente_doctor`): la cita no existe o no es de este médico, con la misma respuesta (UI-D03; D-142). El nombre del código es el del contrato del front de la rama de Diego, cuyo 51280 no se usa porque ese número es `OUTSIDE_HOSPITAL_NETWORK` |
| 51311 | `RECORD_NOT_OPEN` (409) | 041. El expediente por folio: la cita es del médico pero está fuera de su ventana de D-24 (estado efectivo distinto de 2, antes de 24 h del inicio o ya terminada la ventana clínica). El nombre del código es el del contrato del front de la rama de Diego, cuyo 51281 no se usa |
| 51319 | — | 041, solo construcción (sin `ErrorCode`): falta aplicar 037 antes de 041 |
| 51340 | `PATIENT_DEACTIVATION_PENDING` (409) | 042. La baja del paciente se rechaza con una cita en estado efectivo 1 o 2 o un servicio Por realizar o con Llegada registrada (D-125); los folios (hasta 20, CIT primero) van en el mensaje y la aplicación los devuelve en `folios`. Un servicio en Pendiente de cobro no bloquea (PROVISIONAL) |
| 51341 | `PATIENT_DEACTIVATION_GUARDIAN` (409) | 042. La baja del paciente se rechaza porque es tutor activo de un menor (D-125) |
| 51342 | `TECHNICIAN_DEACTIVATION_BLOCKED` (409) | 042. La baja del técnico se rechaza porque atiende un servicio con llegada registrada que aún no termina (D-126); los folios van en el mensaje y la aplicación los devuelve en `folios` |
| 51343 | `TECHNICIAN_NOT_FOUND` (404) | 042. El técnico no existe |
| 51344 | `GUARDIAN_NOT_ELIGIBLE` (422) | 042. El tutor de un menor que registra recepción no es un paciente adulto activo con cuenta activa (D-124). PROVISIONAL: el modelo no liga un tutor a un paciente sin cuenta (pregunta abierta 7.1 de `plans/2026-12-09-block-5-open-questions.md`) |
| 51345–51349 | — | 042. Reservados y sin usar |
| 51360 | `WALK_IN_RECORD_NOT_FOUND` (404) | 043. El cliente sin cuenta no existe (lectura del administrador, UI-A09; el bloque 7 lo reutilizará al reutilizar un registro) |
| 51361–51368 | — | 043. Reservados y sin usar |
| 51369 | (interno, sin código de la aplicación) | 043. La comprobación final de la migración encontró un procedimiento faltante o sin EXECUTE para el rol de la aplicación |
| 51370–51379 | — | Reservados para el bloque 7 (no construido) |

Los errores solo de la aplicación (sin número SQL) de identidad son `LOGIN_FORMAT_INVALID` (400), `LOGIN_FAILED` (401), `CURRENT_PASSWORD_WRONG` (403), `FORBIDDEN_ROLE` (403), `ORIGIN_REJECTED` (403) y `RATE_LIMITED` (429, desactivado hasta Q-2). `51016`, `51022`, `51040` y `51037` significan, tras el corte de D-87, que la cuenta de la sesión dejó de ser válida (`SESSION_INVALID`); mientras no haya corte siguen siendo errores de configuración (500).

`51029` y `51036` quedan sin usar (el segundo se reservaba para la solicitud de anulación de venta, que D-119 retiró); no se reasignan. `51049` queda reservado y sin usar (lo tenía una propuesta de bitácora de cambios del catálogo, ADM-28, que no se construye en este módulo y espera la aceptación del dueño); no se reasigna. La agenda ocupada al desactivar una especialidad o un consultorio reusa `51010`.

`51019` también lo usa `010_solicitudes_cancelacion.sql` para una cita que no es del médico o no existe y para una solicitud inexistente; las rutas del personal (`POST /api/staff/doctor/cancellation-requests` y `POST /api/staff/reception/cancellation-requests/:id/decision`) lo responden con su propio texto («La cita no existe para este doctor.», «La solicitud no existe.») en lugar del texto para pacientes.

Números internos que no llegan a la aplicación: 50002 (el ayudante de reembolsos se llamó sin una transacción con el candado `agenda_citas`, error de programación), 50003 (la mejora de `009_cancelaciones.sql` se detiene porque hay pagos con más de un reembolso), 50004 (`012_ventas_caja.sql` se detiene en su lote previo, antes de cualquier cambio de esquema, porque el folio de un recibo existente no cumple `VTA-AAAA-NNNNNN`; el paso 1d lo vuelve a comprobar), 50005 (`012` se detiene en su lote previo porque las líneas verificadas de una venta se contradicen; el paso 1b lo vuelve a comprobar), 50006 (la secuencia de folios de recibo pasó de 999999), 50010 (`013_identidad_sesiones.sql` se detiene en su lote previo, antes de cualquier cambio de esquema, porque hay correos de acceso sin normalizar) y 50011 (`usp_ampliar_check_evento_cuenta` recibió parámetros no válidos o su verificación falló), y 50012 (`014_pagos_en_linea.sql` se detiene antes de agregar las restricciones de los eventos del proveedor porque hay datos que las violan; PROVISIONAL); con el significado de la nota de diseño de D-94, sección 3.6, `019_servicios.sql` usa 50020 (se detiene en su lote previo, antes de cualquier cambio de esquema, porque hay reservas del hospital hechas por una cuenta que no es de recepción ni de caja) y 50022 (`usp_registrar_incidencias_sin_pago_con_referencia` se llamó sin una transacción con el candado `agenda_citas` o sin referencia de tiempo); `021_d94_servicios_hospital.sql` usa 50021 (la secuencia de folios SRV pasó de 999999).

La alta propia del paciente (`POST /api/auth/register`) conserva los códigos distintos 51060, 51061 y 51078 (D-60, D-68) y usa el `ErrorCode` solo de aplicación `REGISTRATION_NOT_AVAILABLE` (409) únicamente para el 51062 que viene de la base (CURP de un menor con tutor); el 51063 tiene su propio `CURP_RECORD_WITHOUT_ACCOUNT` (D-137); el detalle queda solo en el registro del servidor (lectura PROVISIONAL sin ID).

Notas del bloque 5 (042): (1) los procedimientos nuevos de recepción de 042 resuelven al actor por `@hash_token` con `usp_resolver_sesion` (una cuenta que no es de recepción da 51079), mientras los de recepción anteriores (016, 018, 029) usan `@identificador_recepcion` o `@identificador_*`; son dos convenciones válidas y no se mezclan en una misma ruta (crítica C6). (2) Orden de candados: `agenda_citas`, luego `cita_paciente_<id>`, luego los de cuenta de `usp_cambiar_estado_cuenta_interno` (024); el registro de un menor toma `menor_curp_<CURP>` antes de `cita_paciente_<tutor>`; la baja del técnico toma solo `agenda_citas`; el vínculo de un menor desde el portal (`usp_vincular_menor_tutor_con_referencia`, 034, redefinido en 042) toma `menor_curp_<CURP>`, luego `cita_paciente_<id del tutor>` y revalida al tutor activo, para que una baja confirmada a mitad de camino no deje un tutor inactivo con un menor vinculado (D-125); nunca toma `agenda_citas`. (3) El texto de 51066 (baja del médico) solo cambia en `app/server/errors.ts`; el SQL de 016 no se redefine. (4) La baja del paciente sin cuenta, y la del técnico, escriben `record_deactivated` o `record_reactivated` en `bitacora_evento_cuenta`; un paciente con cuenta usa `deactivated` o `reactivated` por `usp_cambiar_estado_cuenta_interno`.
