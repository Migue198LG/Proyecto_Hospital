# Medicamentos que requieren receta en México (nota de investigación)

Estado: nota de investigación, 2026-10-21. No constituye asesoría legal ni una afirmación de cumplimiento; sustenta D-38, RN-60 y la pregunta abierta P-08, y requiere validación del profesor o de una persona experta en el dominio (IQ-12). Actualización del 2026-10-22: solo para el entorno académico cerrado y simulado, el propietario del proyecto adoptó la lectura de esta nota de que las fracciones I–IV requieren receta y las fracciones V–VI no, con las marcas adicionales para antibióticos (D-49); las fuentes, la lectura y las incertidumbres de abajo no cambian, y la validación para uso real sigue pendiente (P-08; IQ-12).

Esta nota reúne lo que dicen las fuentes oficiales mexicanas sobre qué medicamentos requieren receta en el punto de venta, para que el equipo modele la verificación del cajero que decide D-38 y que enuncia RN-60. Los hechos de las fuentes citan el artículo o la disposición de donde provienen y se cotejaron con el texto obtenido el 2026-10-21 (sección 7). Todo lo marcado como **Propuesta** es una sugerencia de modelado para revisión del equipo; deciden el responsable de las reglas y el responsable del modelo de datos.

## 1. Propósito y límites

- El sistema hospitalario es una simulación académica con datos de catálogo ficticios. Nada de lo aquí escrito afirma que el diseño cumpla con la ley mexicana, que la caja del hospital pueda dispensar legalmente algún medicamento ni que un producto real pertenezca a un grupo determinado. No constituye asesoría legal.
- Las citas breves en español son textuales; la versión en inglés ofrece paráfrasis, no traducciones oficiales.
- Fuera de alcance: la licencia sanitaria del establecimiento, su responsable sanitario, las áreas de guarda y custodia, los libros de control como instrumentos legales, las disposiciones estatales y el uso veterinario. No se modelan lotes ni fechas de caducidad (RN-61); los lotes siguen abiertos en P-08.
- Que la verificación estructural de este archivo no reporte errores solo prueba su estructura, no la exactitud de la lectura legal.

## 2. Clasificación de los medicamentos para su venta

El artículo 226 de la Ley General de Salud (LGS) clasifica los medicamentos "para su venta y suministro al público" en seis fracciones, y el artículo 227 faculta a la Secretaría de Salud para determinar qué medicamentos integran cada grupo. Por ello, la fracción de un producto proviene de su registro sanitario y de su etiqueta, no solo del principio activo: la NOM-072-SSA1-2012 exige una leyenda de etiqueta por fracción (numerales 6.1.1–6.1.4), y el artículo 62 del Reglamento de Insumos para la Salud (RIS) solo exige receta para los medicamentos vitamínicos que rebasan ciertas dosis diarias o que se administran por vía parenteral.

| Fracción | Significado (paráfrasis del art. 226 de la LGS) | Qué se presenta, retiene o registra | Leyenda de etiqueta (NOM-072) | Fuentes |
| --- | --- | --- | --- | --- |
| I | Solo con receta o permiso especial expedido por la Secretaría de Salud, conforme al capítulo de estupefacientes | Recetario especial con código de barras asignado por la Secretaría o por la autoridad sanitaria estatal, para tratamientos no mayores de 30 días (art. 241 de la LGS); el establecimiento recoge invariablemente la receta o el permiso y hace el asiento en el libro de estupefacientes (art. 242 de la LGS); la receta especial lleva folio, código de barras, datos de quien prescribe y nombre, domicilio y diagnóstico del paciente (art. 52 del RIS); las farmacias verifican su autenticidad en un portal de la COFEPRIS antes de vender (reglas de 2015, regla décima séptima) | "Su (venta o dispensación) requiere receta o permiso especial con código de barras la cual se retendrá en la farmacia" (6.1.1) | LGS arts. 226-I, 240–242; RIS arts. 50–53; reglas del DOF de 2015 |
| II | Receta que la farmacia que la surte retiene y registra en libros de control, conforme al capítulo de sustancias psicotrópicas; como máximo dos presentaciones del mismo producto; vigencia de 30 días a partir de su elaboración | Presentar, retener y registrar. Art. 251 de la LGS (grupo III de psicotrópicos del art. 245): receta con el número de cédula profesional de quien la expide, que se surte una sola vez y se retiene | "Su (venta o dispensación) requiere receta médica, la cual se retendrá en la farmacia" (6.1.2) | LGS arts. 226-II, 251; RIS arts. 50, 117, 159 |
| III | Receta que puede surtirse hasta tres veces; se sella y registra en libros de control en cada ocasión y se retiene en la tercera; quien prescribe determina las presentaciones por ocasión | Presentar; sellar y registrar en cada surtido; retener en el tercero. Art. 252 de la LGS (grupo IV de psicotrópicos): número de cédula, hasta tres surtidos, vigencia de seis meses desde su expedición, sin retención las dos primeras veces | "Su (venta o dispensación) requiere receta médica que podrá surtirse en tres ocasiones con vigencia de seis meses…" (6.1.3) | LGS arts. 226-III, 252; RIS arts. 50, 159 |
| IV | Requiere receta médica, que puede resurtirse tantas veces como lo indique quien prescribe | Presentar la receta; el art. 226 no establece retención ni libro de control para esta fracción. Los antibióticos, listados en esta fracción, tienen obligaciones adicionales (sección 3). Ejemplo que da la propia fuente: los medicamentos vitamínicos que rebasan las dosis diarias del art. 62 del RIS, o que se administran por vía parenteral, requieren receta que puede surtirse tantas veces como lo indique quien prescribe | "Su (venta o dispensación) requiere receta médica" (6.1.4) | LGS art. 226-IV; RIS arts. 33, 62 |
| V | Sin receta; venta autorizada exclusivamente en farmacias | Nada que presentar | Ninguna de las leyendas de prescripción del numeral 6.1 | LGS art. 226-V |
| VI | Sin receta; pueden expenderse también en establecimientos que no son farmacias | Nada que presentar | Ninguna de las leyendas de prescripción del numeral 6.1 | LGS art. 226-VI |

La correspondencia de las fracciones II y III con los grupos III y IV de psicotrópicos del artículo 245 es la lectura de esta nota a partir de los términos coincidentes de los artículos 251–252 y de las leyendas de la NOM-072; ninguna disposición revisada la enuncia por sí sola, por lo que requiere validación. El artículo 226 también prohíbe vender medicamentos en puestos semifijos, módulos móviles o ambulantes, y exige que quien emite la receta prescriba en denominación genérica (párrafo adicionado DOF 30-03-2022). El artículo 227 Bis de la LGS permite a los laboratorios y almacenes vender los medicamentos de las fracciones I y II solo a establecimientos con licencia para suministrar al público medicamentos que contengan estupefacientes o psicotrópicos.

### Disposiciones relacionadas que inciden en la verificación

- Quién puede prescribir: el artículo 28 Bis de la LGS enumera a médicos, médicos homeópatas, cirujanos dentistas, médicos veterinarios en el área de su competencia y licenciados en enfermería (para los medicamentos del Compendio Nacional de Insumos para la Salud que determine la Secretaría), todos con cédula profesional; el artículo 28 del RIS contiene una lista similar que agrega a pasantes en servicio social, enfermeras y parteras. Para las fracciones I–III, el artículo 50 del RIS limita la prescripción a médicos, homeópatas, cirujanos dentistas (casos odontológicos) y médicos veterinarios (aplicación en animales) con cédula profesional; el artículo 240 de la LGS establece quiénes prescriben estupefacientes y permite a los pasantes de medicina en servicio social hacerlo con las limitaciones que determine la Secretaría.
- Datos de una receta ordinaria, artículo 29 del RIS: "La receta médica deberá contener impreso el nombre y el domicilio completos y el número de cédula profesional de quien prescribe, así como llevar la fecha y la firma autógrafa del emisor." Los artículos revisados no enumeran datos del paciente para una receta ordinaria; el artículo 52 del RIS sí lo hace para la receta especial de la fracción I.
- Artículo 30 del RIS: quien emite la receta indica la dosis, la presentación, la vía de administración, la frecuencia y el tiempo de duración del tratamiento.
- Artículo 31 del RIS: cuando la receta expresa la denominación distintiva, la venta debe ajustarse a ella y solo puede sustituirse con autorización expresa de quien prescribe; la venta de medicamentos biotecnológicos debe ajustarse a lo prescrito.
- Artículo 33 del RIS: un medicamento cuya etiqueta o envase indica que requiere receta solo puede venderse con esa condición. Artículo 116 del RIS: los establecimientos solo pueden surtir las recetas que cumplan con las disposiciones de prescripción del Reglamento.
- Artículo 117 del RIS: al surtir una receta especial que debe retenerse, el personal de la farmacia registra el folio y la fecha de emisión; el medicamento, la cantidad, la dosificación y el saldo; el nombre, el domicilio y la cédula de quien prescribe, y la fecha del descargo, en el libro de control autorizado o en sistemas automatizados. El artículo 46 del RIS define los libros de control como registros "obtenidos por cualquier sistema autorizado"; esta nota no trata el sistema académico como un sistema autorizado.

## 3. Antibióticos

Hechos de la fuente, tomados del acuerdo de la Secretaría de Salud publicado en el DOF el 2010-05-27, que entró en vigor 90 días después de su publicación (artículo transitorio único):

- Punto primero: para efectos de los artículos 226 (fracción IV y último párrafo) y 227 de la LGS, la venta y dispensación de antibióticos se realiza "única y exclusivamente contra la exhibición de la receta médica correspondiente", elaborada conforme a los artículos 31 y 32 del RIS.
- Punto segundo, obligaciones de todo establecimiento que venda o dispense antibióticos al menudeo:
  - llevar un registro con la fecha de adquisición; la fecha de venta, dispensación o desechamiento; la denominación distintiva o genérica; la presentación; la cantidad, y el nombre, el número de cédula profesional y el domicilio de quien prescribe cuando la receta no se retiene. Si se retiene, esos tres datos pueden sustituirse por un número consecutivo que correlacione el asiento del registro con la receta retenida.
  - conservar las recetas retenidas y su registro durante 365 días naturales.
  - sellar la receta en cada surtido con la cantidad vendida y la fecha, y retenerla al agotarse la cantidad prescrita.
  - surtir la receta solo dentro del tiempo de duración del tratamiento que indica (artículo 30 del RIS).
- Punto tercero: la COFEPRIS publica y mantiene actualizada la lista de antibióticos sujetos a este control.

La COFEPRIS publica el "Listado de antibióticos fracción IV del artículo 226 de la LGS", que muestra como fecha de actualización el 2022-05-15 y contiene 500 registros. Cada registro indica el número de registro sanitario, el titular, la denominación distintiva, la denominación genérica, la fracción (IV), la forma farmacéutica y la vigencia. Las formas incluyen cremas, ungüentos y óvulos, además de tabletas, cápsulas, suspensiones y soluciones. El listado declara que su contenido "es de carácter informativo y no legal".

Situación: esta investigación no encontró ninguna modificación ni abrogación oficial del acuerdo de 2010. La página de documentos informativos de medicamentos de la COFEPRIS (fechada el 2025-07-01) sigue publicando el listado bajo el encabezado "Antibióticos fracción IV del artículo 226 de la Ley General de Salud", que remite al acuerdo. Los lineamientos de 2026 de la Secretaría de Salud sobre el uso seguro de medicamentos, que se declaran de carácter orientador, mencionan la regulación de venta y dispensación de antibióticos de 2010 entre los esfuerzos normativos existentes. Estas fuentes muestran que el acuerdo sigue siendo un referente, pero no certifican su vigencia; por ello sigue siendo un punto por validar.

## 4. Qué verificaría el cajero en el modelo académico

D-38 decide, y RN-60 enuncia, que el cajero verifica los medicamentos que requieren receta antes de registrar la venta. Las fuentes asignan las obligaciones de dispensación al establecimiento y a "el personal de una droguería, botica o farmacia" (artículo 117 del RIS), no a un puesto determinado. Que el cajero actúe como ese personal es una decisión de modelado, al igual que todo lo demás en esta sección.

### Verificaciones propuestas para revisión del equipo

| Verificación (propuesta) | Hecho de la fuente que la sustenta | Qué vería el cajero |
| --- | --- | --- |
| Se presenta una receta para cada línea cuyo medicamento pertenece a las fracciones I–IV | LGS art. 226; RIS art. 33 | La clase y el requisito del medicamento en el catálogo |
| La receta contiene el nombre y la cédula profesional de quien prescribe | RIS arts. 28–29 y 50; LGS arts. 251–252 | Nombre y cédula de quien prescribe |
| Fecha de la receta y si sigue vigente para su clase | 30 días (fracción II); seis meses (grupo de la fracción III, art. 252); antibióticos dentro de la duración del tratamiento (acuerdo, punto segundo, fracción IV) | La fecha; para recetas del hospital, una fecha "vigente hasta" calculada por el servidor |
| Coinciden medicamento, presentación y cantidad; la sustitución de la denominación distintiva solo procede con autorización de quien prescribe | RIS art. 31 | Nombre del medicamento, presentación, cantidad |
| Destino de la receta: se devuelve, se sella o se retiene | LGS arts. 226-II/III, 251–252; acuerdo, punto segundo, fracción III | La acción que exige la clase |
| Paciente nombrado en la receta | Solo la receta especial de la fracción I exige datos del paciente (RIS art. 52); en los demás casos es una propuesta, no un requisito de la fuente | Nombre del paciente |
| Receta emitida por el hospital (folio) o receta externa | Propuesta | Solo el folio, nunca el contenido de la receta |

### Recetas emitidas por el hospital y recetas externas (propuesta)

- Emitidas por el hospital (D-30, D-52): la línea de venta hace referencia a la receta final mediante su folio. El servidor confirma que el medicamento figura en una receta emitida de ese paciente (las recetas nunca se sustituyen, D-55), calcula la vigencia y la cantidad restante, y muestra al cajero solo el folio, el nombre y la cédula de quien prescribe, la fecha de emisión, el nombre del paciente, el medicamento, la presentación y la cantidad. Nunca se muestran el diagnóstico, el tratamiento, las observaciones ni las indicaciones.
- Externas (por ejemplo, un cliente sin registro conforme a RN-16): el cajero lee la receta en papel y registra solo los campos de evidencia de la sección 5. No se almacena ninguna imagen ni copia de la receta, porque una imagen introduciría en el sistema la dosificación y posiblemente el diagnóstico.

### Compatibilidad con RN-31

- RN-31 enumera lo que el cajero puede ver de una receta del hospital: su folio y los nombres de los medicamentos (D-56). El nombre y la cédula de quien prescribe y la fecha de la receta no figuran en esa lista, por lo que RN-60 tendría que agregarlos expresamente; decide el responsable de las reglas.
- La vigencia y la cantidad restante para los antibióticos y para las fracciones II–III dependen de la duración del tratamiento y de la cantidad prescrita, que forman parte de las indicaciones (artículo 30 del RIS). **Propuesta:** registrar de forma estructurada la duración y la cantidad en la partida de la receta, para que el servidor derive la fecha "vigente hasta" y la cantidad restante y muestre solo esos resultados.
- RN-31 puede limitar lo que el sistema muestra y almacena. No puede limitar lo que está impreso en una receta en papel que entrega un cliente; la receta especial de la fracción I incluso contiene el diagnóstico (artículo 52 del RIS).

## 5. Implicaciones sugeridas para el modelo de datos

Todo lo de esta sección son **propuestas** para el responsable del modelo de datos, quien decide los nombres, la forma y si las adopta.

### Catálogo de medicamentos

| Columna | Tipo | Restricción sugerida | Descripción |
| --- | --- | --- | --- |
| dispensing_class | varchar(3) | CK dispensing_class in ('I','II','III','IV','V','VI') | Fracción del art. 226 de la LGS, capturada a partir del registro o la etiqueta del producto (ficticia en los datos de prueba) |
| requires_prescription | bit | Calculada, o CK requires_prescription = 1 exactamente cuando dispensing_class in ('I','II','III','IV') | Se deriva de la clase; nunca se asigna por separado |
| is_antibiotic | bit | Predeterminado 0; CK is_antibiotic = 0 or dispensing_class = 'IV' | Antibiótico sujeto al acuerdo de 2010: sello en cada surtido, retención al agotarse, registro y ventana de duración del tratamiento |

Se necesita un indicador de antibiótico porque el acuerdo agrega obligaciones que la regla de la fracción IV por sí sola no impone.

Alcance del catálogo, para decisión del equipo y del profesor:

- Opción A, sugerida para la versión académica: la caja vende solo las fracciones IV (incluidos los antibióticos), V y VI (CK dispensing_class not in ('I','II','III')). Las fracciones I–III requieren recetas especiales, libros de control y establecimientos con licencia (LGS arts. 227 Bis y 241–242; RIS arts. 46 y 159), lo que este proyecto no simula. Los médicos podrían seguir prescribiendo esos medicamentos como texto libre.
- Opción B: permitir las fracciones I–III con evidencia específica por clase (folio con código de barras, retención obligatoria y asientos en libros de control). Esta opción requiere un alcance mucho mayor.

### Evidencia de verificación de una venta

Una tabla como `prescription_check`, con una fila por receta presentada en una venta, más una columna anulable `sale_line.prescription_check_id`. El procedimiento de venta exige esa referencia cuando el medicamento requiere receta; como la regla abarca varias tablas, debe hacerla cumplir el procedimiento.

| Columna | Tipo | Restricción sugerida | Descripción |
| --- | --- | --- | --- |
| prescription_check_id | int | PK, identity | Clave sustituta |
| sale_id | int | FK → sale.sale_id | Venta en la que se presentó la receta |
| source | varchar(10) | CK source in ('hospital','external') | Receta emitida por el hospital (folio) o receta externa en papel |
| prescription_id | int | FK → prescription.prescription_id; CK present when source = 'hospital' | Receta del hospital; el cajero solo ve su folio |
| prescriber_name | nvarchar(180) | CK present when source = 'external' | Tal como se lee en la receta externa |
| prescriber_license | varchar(20) | CK present when source = 'external' | Cédula profesional tal como se lee |
| prescribed_on | date | CK present when source = 'external' | Fecha de la receta tal como se lee |
| patient_name | nvarchar(180) | Anulable | Paciente nombrado en la receta (propuesta, sección 4) |
| document_action | varchar(10) | CK document_action in ('returned','stamped','retained') | Lo que se hizo con la receta |
| retention_number | int | Desde una SEQUENCE; CK present when document_action = 'retained' | Número consecutivo que correlaciona una receta retenida con el registro (acuerdo, punto segundo, fracción I, inciso f) |
| checked_by_account_id | int | FK → user_account.user_account_id | Cajero que verificó |
| checked_at | datetime2(3) | Predeterminado SYSUTCDATETIME() | Instante de la verificación en UTC |

Para resurtidos y surtidos parciales de recetas del hospital, una columna anulable `sale_line.prescription_item_id` permitiría al servidor sumar los surtidos anteriores. Del lado de la receta, el artículo 29 del RIS exige el domicilio impreso de quien prescribe, que la tabla `prescription` no guarda (el domicilio del hospital podría servir como tal), y la firma autógrafa (sección 6).

## 6. Incertidumbres y puntos que requieren validación

1. Si el profesor espera las reglas reales de dispensación o acepta un modelo simplificado de "requiere receta: sí/no" (IQ-12).
2. La correspondencia de las fracciones II y III con los grupos III y IV de psicotrópicos del artículo 245 de la LGS es una inferencia (sección 2).
3. Si el acuerdo de antibióticos de 2010 sigue vigente (no se encontró modificación oficial; no está certificado). El listado de la COFEPRIS es de 2022 y se declara informativo.
4. El texto del RIS utilizado es la copia del Orden Jurídico Nacional, con última reforma del 2021-05-31. La reforma del 2026-04-24 solo se verificó mediante la síntesis del DOF de la Suprema Corte, que no enumera los artículos aquí citados. No se verificaron otras reformas.
5. La NOM-072-SSA1-2012 figura como vigente, pero su revisión sistemática de 2022 concluyó "Modificación". Esta investigación no verificó si se publicó una norma revisada.
6. Si el cajero puede actuar como personal de farmacia y si la caja del hospital contaría como farmacia son supuestos de modelado por validar, nunca afirmaciones.
7. Esta nota no resuelve si una receta en PDF emitida por el hospital (D-30, D-52) sin firma autógrafa ni domicilio impreso de quien prescribe cumple con el artículo 29 del RIS.
8. Quién puede comprar con una receta: las fuentes revisadas no indican si el comprador debe ser el paciente (tutores conforme a D-34; clientes sin registro conforme a RN-16).
9. Recetas electrónicas: el único mecanismo electrónico oficial encontrado abarca los permisos de recetarios especiales de la fracción I y el portal de validación para farmacias. El texto vigente de la LGS no contiene una regla general de receta electrónica para las fracciones II–IV, y no se verificaron otros instrumentos.
10. El registro de antibióticos pide la fecha de adquisición, lo que requiere vincular cada venta con una entrada de inventario; los lotes siguen abiertos en P-08.
11. Conservar el registro de antibióticos durante 365 días, así como cualquier política de conservación de los datos de verificación, requiere una decisión.

## 7. Fuentes

Todos los enlaces se consultaron el 2026-10-21. Las fuentes oficiales primarias aparecen primero.

| Título | Emisor | URL | Versión según el documento | Sustenta |
| --- | --- | --- | --- | --- |
| Ley General de Salud | Cámara de Diputados (Secretaría de Servicios Parlamentarios) | https://www.diputados.gob.mx/LeyesBiblio/pdf/LGS.pdf | "Últimas reformas publicadas DOF 15-01-2026" | Arts. 28 Bis, 225–227 Bis, 240–242, 245, 250–252 |
| Acuerdo por el que se determinan los lineamientos a los que estará sujeta la venta y dispensación de antibióticos | Secretaría de Salud, DOF | https://dof.gob.mx/nota_detalle.php?codigo=5144336&fecha=27/05/2010 | DOF 27-05-2010; entra en vigor 90 días después de su publicación | Sección 3 |
| Reglas generales para la tramitación electrónica de permisos para el uso de recetarios especiales con código de barras para medicamentos de la fracción I del artículo 226 de la Ley General de Salud | COFEPRIS, DOF | https://dof.gob.mx/nota_detalle.php?codigo=5411543&fecha=14/10/2015 | DOF 14-10-2015 | Fracción I: 200 recetas digitales foliadas con código de barras asignadas a quien prescribe, cotejo de autenticidad en el portal, retención y asiento en el libro de estupefacientes |
| NOM-072-SSA1-2012, Etiquetado de medicamentos y de remedios herbolarios | Secretaría de Salud (COFEPRIS), DOF | https://dof.gob.mx/nota_detalle.php?codigo=5278341&fecha=21/11/2012 | DOF 21-11-2012 | Leyendas de etiqueta 6.1.1–6.1.4 |
| Reglamento de Insumos para la Salud | Orden Jurídico Nacional (Secretaría de Gobernación) | https://www.ordenjuridico.gob.mx/Documentos/Federal/pdf/wo88318.pdf | "Última reforma publicada en el Diario Oficial de la Federación: 31 de mayo de 2021" | Arts. 28–33, 46, 50–53, 62, 116–117, 159 |
| Síntesis vespertina del DOF, 24-04-2026 | Suprema Corte de Justicia de la Nación | https://www.scjn.gob.mx/sites/default/files/sintesis_dof_gocdmx/documento/2026-04/DOF%2024042026%20S%C3%8DNTESIS%20VESPERTINA.pdf | Publicación 103/2026 | El decreto de 2026 reforma los arts. 2 (XV), 166, 167, 167 Bis, 177, 177 Bis 1, 2, 4 y 5, y 190 Bis 1, 3 y 7 del RIS, y adiciona los arts. 166 Bis 1–5; ninguno de los artículos aquí citados |
| Documentos informativos de medicamentos | COFEPRIS (gob.mx) | https://www.gob.mx/cofepris/documentos/documentos-informativos-de-medicamentos | Página fechada el 01-07-2025 | El listado de antibióticos de la fracción IV se sigue publicando conforme al acuerdo |
| Listado de antibióticos fracción IV del artículo 226 de la LGS | COFEPRIS | https://www.gob.mx/cms/uploads/attachment/file/736138/Lista_Antibi_ticos_fracci_n_IV.pdf | "Fecha de actualización 15/05/2022"; 500 registros | Sección 3; informativo, no legal |
| Sistema de recetarios electrónicos para medicamentos de Fracción I | COFEPRIS (gob.mx) | https://www.gob.mx/cofepris/acciones-y-programas/sistema-de-recetarios-electronicos-para-medicamentos-de-fraccion-i | Página fechada el 03-08-2021 | Las farmacias validan las recetas de la fracción I antes de dispensar |
| Ficha de la NOM-072-SSA1-2012 | Secretaría de Economía | https://platiica.economia.gob.mx/normalizacion/nom-072-ssa1-2012/ | "Vigente"; revisión sistemática del 20-02-2022 con resultado "Modificación" | Situación de la norma |
| Lineamientos para el Uso Seguro de Medicamentos e Insumos para la Salud | Secretaría de Salud (DGPLADES) | https://www.gob.mx/cms/uploads/attachment/file/1101221/Lineamientos_para_el_Uso_Seguro_de_Medicamentos_e_Insumos_para_la_Salud_Sept_26.pdf | 1.ª edición, 2026; de carácter orientador | Sigue citando la regulación de antibióticos de 2010 |

No obtenido o no verificado:

- Se localizó la copia del RIS de la propia Secretaría de Salud (oag.salud.gob.mx, "56-31052021.pdf"), pero no pudo obtenerse porque el dominio no resolvió. El índice de reglamentos de la Cámara de Diputados no incluye el RIS.
- No se obtuvo el texto completo del DOF del decreto del 2026-04-24 que reforma el RIS; solo se consultó la síntesis de la Suprema Corte.
- No se encontró ninguna fuente oficial que modifique o abrogue el acuerdo de antibióticos de 2010, ni ninguna que certifique su vigencia.
- No se consultaron el Suplemento para establecimientos de la Farmacopea de los Estados Unidos Mexicanos ni las disposiciones estatales.
- En las búsquedas aparecieron resúmenes de despachos de abogados sobre la reforma de 2026 al RIS, pero no se usaron como evidencia.
