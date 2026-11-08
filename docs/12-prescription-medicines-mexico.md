# Prescription-required medicines in Mexico (research note)

Status: research note, 2026-10-21. Not legal advice and not a compliance claim; it informs D-38, RN-60, and the open question P-08, and needs instructor or domain-expert validation (IQ-12). Update of 2026-10-22: for the closed, simulated academic environment only, the project owner adopted this note's reading that fractions I–IV require a prescription and fractions V–VI do not, with the additional antibiotic flags (D-49); the sources, the reading, and the uncertainties below are unchanged, and real-world validation stays open (P-08; IQ-12).

This note collects what official Mexican sources say about which medicines need a prescription at the point of sale, so the team can model the cashier's check decided in D-38 and stated in RN-60. Source facts cite the article or clause they come from and were checked against the fetched text on 2026-10-21 (section 7). Everything labeled **Proposal** is a modeling suggestion for team review; the rules owner and the data-model owner decide.

## 1. Purpose and limits

- The hospital system is an academic simulation with fictional catalog data. Nothing here claims that the design complies with Mexican law, that the hospital's cash desk could legally dispense any medicine, or that a real product belongs to a given group. It is not legal advice.
- Short Spanish quotations are verbatim; the English renderings next to them are paraphrases, not official translations.
- Out of scope: sanitary licensing of the establishment, its responsible person, storage and custody areas, control books as legal instruments, state-level rules, and veterinary use. Lots and expiration dates are not modeled (RN-61); batches stay open in P-08.
- A clean structural check of this file proves only its structure, not the accuracy of the legal reading.

## 2. Classification of medicines for sale

Ley General de Salud (LGS) art. 226 classifies medicines "para su venta y suministro al público" (for sale and supply to the public) into six fractions, and art. 227 gives the Secretaría de Salud the power to determine which medicines belong to each group. A product's fraction therefore comes from its sanitary registration and label, not from the active ingredient alone: NOM-072-SSA1-2012 requires a fraction-specific label legend (numerals 6.1.1–6.1.4), and the Reglamento de Insumos para la Salud (RIS) art. 62 requires a prescription for vitamin medicines only above set daily doses or when given parenterally.

| Fraction | Meaning (paraphrase of LGS art. 226) | What is presented, retained, or registered | Label legend (NOM-072) | Sources |
| --- | --- | --- | --- | --- |
| I | Only with a special prescription or permit issued by the Secretaría de Salud, under the narcotics chapter (estupefacientes) | Special prescription booklet with a barcode assigned by the Secretaría or a state health authority, for treatments of no more than 30 days (LGS art. 241); the establishment always collects the prescription or permit and records it in the narcotics book (LGS art. 242); the special prescription carries a folio, the barcode, the prescriber's data, and the patient's name, address, and diagnosis (RIS art. 52); pharmacies check its authenticity in a COFEPRIS portal before selling (2015 rules, seventeenth rule) | "Su (venta o dispensación) requiere receta o permiso especial con código de barras la cual se retendrá en la farmacia" (6.1.1) | LGS arts. 226-I, 240–242; RIS arts. 50–53; DOF 2015 rules |
| II | Prescription that the dispensing pharmacy retains and records in control books, under the psychotropics chapter; at most two presentations of the same product; valid 30 days from the date it was written | Present, retain, record. LGS art. 251 (psychotropic group III of art. 245): prescription bearing the prescriber's cédula profesional number, filled once and retained | "Su (venta o dispensación) requiere receta médica, la cual se retendrá en la farmacia" (6.1.2) | LGS arts. 226-II, 251; RIS arts. 50, 117, 159 |
| III | Prescription that can be filled up to three times; stamped and recorded in control books at each fill and retained at the third; the prescriber sets the presentations per fill | Present; stamp and record at each fill; retain at the third. LGS art. 252 (psychotropic group IV): cédula number, up to three fills, valid six months from issue, not retained the first two times | "Su (venta o dispensación) requiere receta médica que podrá surtirse en tres ocasiones con vigencia de seis meses…" (6.1.3) | LGS arts. 226-III, 252; RIS arts. 50, 159 |
| IV | Prescription required; it may be refilled as many times as the prescriber indicates | Present the prescription; art. 226 states no retention or control book for this fraction. Antibiotics, listed under this fraction, carry extra duties (section 3). Example given by the source itself: vitamin medicines above the daily doses of RIS art. 62, or given parenterally, need a prescription refillable as the prescriber indicates | "Su (venta o dispensación) requiere receta médica" (6.1.4) | LGS art. 226-IV; RIS arts. 33, 62 |
| V | No prescription; sale authorized only in pharmacies | Nothing to present | None of the 6.1 prescription legends | LGS art. 226-V |
| VI | No prescription; may also be sold outside pharmacies | Nothing to present | None of the 6.1 prescription legends | LGS art. 226-VI |

The pairing of fractions II and III with psychotropic groups III and IV of art. 245 is this note's reading of the matching terms in arts. 251–252 and the NOM-072 legends; no single provision reviewed states it, so it needs validation. Art. 226 also forbids selling medicines in semi-fixed, mobile, or itinerant stalls, and requires the prescriber to write the generic name (paragraph added DOF 30-03-2022). LGS art. 227 Bis lets laboratories and distributors sell fraction I and II medicines only to establishments licensed to supply medicines containing narcotics or psychotropics.

### Related provisions that bear on the check

- Who may prescribe: LGS art. 28 Bis lists physicians, homeopathic physicians, dental surgeons, veterinarians within their field, and nursing graduates (for the Compendio Nacional de Insumos para la Salud medicines the Secretaría determines), all with a cédula profesional; RIS art. 28 has a similar list that adds interns in social service, nurses, and midwives. For fractions I–III, RIS art. 50 limits prescribers to physicians, homeopaths, dental surgeons (dental cases), and veterinarians (animal use) with a cédula profesional; LGS art. 240 sets the narcotics prescribers and lets medical interns in social service prescribe within limits the Secretaría sets.
- Data on an ordinary prescription, RIS art. 29: "La receta médica deberá contener impreso el nombre y el domicilio completos y el número de cédula profesional de quien prescribe, así como llevar la fecha y la firma autógrafa del emisor." (The prescription must carry the prescriber's printed full name, full address, and professional license number, plus the date and the prescriber's handwritten signature.) The articles reviewed do not list patient data for an ordinary prescription; RIS art. 52 does for the fraction I special prescription.
- RIS art. 30: the prescriber states dose, presentation, route, frequency, and duration of treatment.
- RIS art. 31: when the prescription states a brand (distinctive) name, the sale must match it and substitution needs the prescriber's express authorization; biotechnological medicines must be sold as prescribed.
- RIS art. 33: a medicine whose label or package states that a prescription is required may be sold only on that condition. RIS art. 116: establishments may fill only prescriptions that meet the RIS prescription rules.
- RIS art. 117: when filling a special prescription that must be retained, pharmacy staff record its folio and issue date; the medicine, quantity, dosage, and balance; the prescriber's name, address, and cédula; and the dispensing date, in the authorized control book or an automated system. RIS art. 46 defines control books as records "obtenidos por cualquier sistema autorizado" (from any authorized system); this note does not treat the academic system as an authorized one.

## 3. Antibiotics

Source facts, from the Secretaría de Salud agreement published in the DOF on 2010-05-27, which entered into force 90 days after publication (single transitory article):

- First clause: for the purposes of LGS arts. 226 (fraction IV and last paragraph) and 227, antibiotics are sold and dispensed "única y exclusivamente contra la exhibición de la receta médica correspondiente" (only when the corresponding prescription is shown), written according to RIS arts. 31 and 32.
- Second clause, duties of every establishment that sells or dispenses antibiotics at retail:
  - keep a register with the acquisition date; the date of sale, dispensing, or disposal; the brand and/or generic name; the presentation; the quantity; and the prescriber's name, cédula number, and address when the prescription is not retained. When it is retained, those three data may be replaced by a consecutive number that links the register entry to the retained prescription.
  - keep retained prescriptions and their register for 365 calendar days.
  - stamp the prescription at every fill with the quantity sold and the date, and retain it once the prescribed quantity is used up.
  - fill the prescription only within the treatment duration it states (RIS art. 30).
- Third clause: COFEPRIS publishes and keeps updated the list of antibiotics subject to this control.

COFEPRIS publishes "Listado de antibióticos fracción IV del artículo 226 de la LGS", which shows an update date of 2022-05-15 and 500 records. Each record gives a sanitary registration number, holder, brand name, generic name, fraction (IV), pharmaceutical form, and validity. The forms include creams, ointments, and vaginal ovules besides tablets, capsules, suspensions, and solutions. The list states that its content "es de carácter informativo y no legal" (is informative, not legal, and under permanent review).

Status: this research found no official modification or abrogation of the 2010 agreement. COFEPRIS's medicines information page (dated 2025-07-01) still publishes the list under the heading "Antibióticos fracción IV del artículo 226 de la Ley General de Salud", which refers to the agreement. The Secretaría de Salud's 2026 guidance on safe medicine use, which describes itself as guidance, names the 2010 antibiotics regulation among existing normative efforts. These sources show that the agreement is still referenced. They do not certify that it is currently in force, so this remains a validation item.

## 4. What the cashier would verify in the academic model

D-38 decides, and RN-60 states, that the cashier verifies prescription-required medicines before recording the sale. The sources assign dispensing duties to the establishment and to "el personal de una droguería, botica o farmacia" (pharmacy staff, RIS art. 117), not to a job title. Letting the cashier act as that staff is a modeling choice, and so is everything else in this section.

### Checks proposed for team review

| Check (proposal) | Source fact behind it | What the cashier would see |
| --- | --- | --- |
| A prescription is presented for every line whose medication is in fractions I–IV | LGS art. 226; RIS art. 33 | The catalog's class and requirement for the medication |
| The prescriber's name and cédula profesional are on the prescription | RIS arts. 28–29 and 50; LGS arts. 251–252 | Prescriber name and cédula |
| The prescription date and whether it is still valid for its class | 30 days (fraction II); six months (fraction III group, art. 252); antibiotics within the treatment duration (agreement, second clause IV) | The date; for hospital prescriptions, a server-computed "valid until" date |
| Medication, presentation, and quantity match; a brand substitution is allowed only when the prescriber authorized it | RIS art. 31 | Medication name, presentation, quantity |
| What happens to the prescription: returned, stamped, or retained | LGS arts. 226-II/III, 251–252; agreement, second clause III | The required action for the class |
| Patient named on the prescription | Only fraction I special prescriptions require patient data (RIS art. 52); otherwise a proposal, not a source requirement | Patient name |
| Hospital-issued (folio) or external prescription | Proposal | The folio only, never the prescription's content |

### Hospital-issued and external prescriptions (proposal)

- Hospital-issued (D-30, D-40): the sale line references the final prescription by folio. The server confirms that the medication appears on an issued prescription of that patient (prescriptions are never superseded, D-55), computes validity and remaining quantity, and shows the cashier only the folio, prescriber name and cédula, issue date, patient name, medication, presentation, and quantity. Diagnosis, treatment, observations, and instructions are never shown.
- External (for example, a walk-in customer under RN-16): the cashier reads the paper prescription and records only the evidence fields of section 5. No image or copy of the prescription is stored, because an image would bring dosage and possibly diagnosis into the system.

### Fit with RN-31

- RN-31 lists what the cashier may see of a hospital prescription: its folio and medication names (D-56). Prescriber name, cédula, and prescription date are not on that list, so RN-60 would have to add them explicitly; the rules owner decides.
- Validity and remaining quantity for antibiotics and for fractions II–III depend on treatment duration and prescribed quantity, which are part of the instructions (RIS art. 30). **Proposal:** structured duration and quantity on the prescription item, from which the server derives "valid until" and the remaining quantity, showing only those results.
- RN-31 can limit what the system shows and stores. It cannot limit what is printed on a paper prescription that a customer hands over; a fraction I special prescription even carries the diagnosis (RIS art. 52).

## 5. Suggested data-model implications

All items here are **proposals** for the data-model owner, who decides names, shapes, and whether to adopt them.

### Medication catalog

| Column | Type | Suggested constraint | Description |
| --- | --- | --- | --- |
| dispensing_class | varchar(3) | CK dispensing_class in ('I','II','III','IV','V','VI') | LGS art. 226 fraction, entered from the product's registration or label (fictional in fixtures) |
| requires_prescription | bit | Computed, or CK requires_prescription = 1 exactly when dispensing_class in ('I','II','III','IV') | Derived from the class; never set independently |
| is_antibiotic | bit | Default 0; CK is_antibiotic = 0 or dispensing_class = 'IV' | Antibiotic under the 2010 agreement: stamp at each fill, retain when used up, register, treatment-duration window |

An antibiotic indicator is needed because the agreement adds duties that the fraction IV rule alone does not impose.

Catalog scope, for team and instructor decision:

- Option A, suggested for the academic version: the cash desk sells only fractions IV (antibiotics included), V, and VI (CK dispensing_class not in ('I','II','III')). Fractions I–III require special prescriptions, control books, and licensed establishments (LGS arts. 227 Bis and 241–242; RIS arts. 46 and 159), which this project does not simulate. Doctors could still prescribe such medicines as free text.
- Option B: allow fractions I–III with class-specific evidence (barcode folio, mandatory retention, control-book entries). This option needs a much larger scope.

### Verification evidence for a sale

A table such as `prescription_check`, with one row per prescription presented in a sale, plus a nullable `sale_line.prescription_check_id`. The sale procedure requires the reference when the medication requires a prescription; that rule spans tables, so the procedure must enforce it.

| Column | Type | Suggested constraint | Description |
| --- | --- | --- | --- |
| prescription_check_id | int | PK, identity | Surrogate key |
| sale_id | int | FK → sale.sale_id | Sale in which the prescription was presented |
| source | varchar(10) | CK source in ('hospital','external') | Hospital-issued (folio) or external paper prescription |
| prescription_id | int | FK → prescription.prescription_id; CK present when source = 'hospital' | Hospital prescription; the cashier sees its folio only |
| prescriber_name | nvarchar(180) | CK present when source = 'external' | As read from the external prescription |
| prescriber_license | varchar(20) | CK present when source = 'external' | Cédula profesional as read |
| prescribed_on | date | CK present when source = 'external' | Prescription date as read |
| patient_name | nvarchar(180) | Nullable | Patient named on the prescription (proposal, section 4) |
| document_action | varchar(10) | CK document_action in ('returned','stamped','retained') | What was done with the prescription |
| retention_number | int | From a SEQUENCE; CK present when document_action = 'retained' | Consecutive number linking a retained prescription to the register (agreement, second clause I f) |
| checked_by_account_id | int | FK → user_account.user_account_id | Cashier who verified |
| checked_at | datetime2(3) | Default SYSUTCDATETIME() | Verification instant in UTC |

For refills and partial fills of hospital prescriptions, a nullable `sale_line.prescription_item_id` would let the server sum earlier fills. On the prescription side, RIS art. 29 requires the prescriber's printed address, which the `prescription` table does not hold (the hospital's address could serve as that address), and a handwritten signature (section 6).

## 6. Uncertainties and items needing validation

1. Whether the instructor expects real dispensing rules or accepts a simplified "requires prescription: yes/no" model (IQ-12).
2. The pairing of fractions II and III with psychotropic groups III and IV of LGS art. 245 is an inference (section 2).
3. Whether the 2010 antibiotics agreement is still in force (no official modification found; not certified). The COFEPRIS list dates from 2022 and calls itself informative.
4. The RIS text used is the Orden Jurídico Nacional copy, last amended 2021-05-31. The 2026-04-24 amendment was checked only through the Supreme Court's DOF summary, which does not list the articles cited here. Other amendments were not checked.
5. NOM-072-SSA1-2012 is listed as in force, but its 2022 systematic review concluded "Modificación". This research did not check whether a revised standard was published.
6. Whether the cashier may stand in for pharmacy staff, and whether the hospital cash desk would count as a pharmacy, are modeling assumptions to validate, never claims.
7. Whether a hospital-issued PDF prescription (D-30, D-40) without a handwritten signature or a printed prescriber address meets RIS art. 29 is not answered here.
8. Who may buy on a prescription: the sources reviewed do not say whether the buyer must be the patient (guardians under D-34; walk-in customers under RN-16).
9. Electronic prescriptions: the only official electronic mechanism found covers fraction I special-prescription permits and the pharmacy validation portal. The consolidated LGS text has no general electronic-prescription rule for fractions II–IV, and other instruments were not verified.
10. The antibiotic register asks for the acquisition date, which needs a link from each sale to a stock entry; batches remain open in P-08.
11. Keeping the antibiotic register for 365 days, and any retention policy for verification data, need a decision.

## 7. Sources

All links were checked on 2026-10-21. Primary official sources come first.

| Title | Issuing body | URL | Version as printed | Supports |
| --- | --- | --- | --- | --- |
| Ley General de Salud | Cámara de Diputados (Secretaría de Servicios Parlamentarios) | https://www.diputados.gob.mx/LeyesBiblio/pdf/LGS.pdf | "Últimas reformas publicadas DOF 15-01-2026" | Arts. 28 Bis, 225–227 Bis, 240–242, 245, 250–252 |
| Acuerdo por el que se determinan los lineamientos a los que estará sujeta la venta y dispensación de antibióticos | Secretaría de Salud, DOF | https://dof.gob.mx/nota_detalle.php?codigo=5144336&fecha=27/05/2010 | DOF 27-05-2010; in force 90 days after publication | Section 3 |
| Reglas generales para la tramitación electrónica de permisos para el uso de recetarios especiales con código de barras para medicamentos de la fracción I del artículo 226 de la Ley General de Salud | COFEPRIS, DOF | https://dof.gob.mx/nota_detalle.php?codigo=5411543&fecha=14/10/2015 | DOF 14-10-2015 | Fraction I: 200 barcoded digital prescriptions assigned to the prescriber, portal check of authenticity, retention and narcotics-book entry |
| NOM-072-SSA1-2012, Etiquetado de medicamentos y de remedios herbolarios | Secretaría de Salud (COFEPRIS), DOF | https://dof.gob.mx/nota_detalle.php?codigo=5278341&fecha=21/11/2012 | DOF 21-11-2012 | Label legends 6.1.1–6.1.4 |
| Reglamento de Insumos para la Salud | Orden Jurídico Nacional (Secretaría de Gobernación) | https://www.ordenjuridico.gob.mx/Documentos/Federal/pdf/wo88318.pdf | "Última reforma publicada en el Diario Oficial de la Federación: 31 de mayo de 2021" | Arts. 28–33, 46, 50–53, 62, 116–117, 159 |
| Síntesis vespertina del DOF, 24-04-2026 | Suprema Corte de Justicia de la Nación | https://www.scjn.gob.mx/sites/default/files/sintesis_dof_gocdmx/documento/2026-04/DOF%2024042026%20S%C3%8DNTESIS%20VESPERTINA.pdf | Publication 103/2026 | The 2026 RIS decree amends arts. 2 (XV), 166, 167, 167 Bis, 177, 177 Bis 1, 2, 4, and 5, and 190 Bis 1, 3, and 7, and adds 166 Bis 1–5; none of the articles cited here |
| Documentos informativos de medicamentos | COFEPRIS (gob.mx) | https://www.gob.mx/cofepris/documentos/documentos-informativos-de-medicamentos | Page dated 01-07-2025 | The fraction IV antibiotics list is still published under the agreement |
| Listado de antibióticos fracción IV del artículo 226 de la LGS | COFEPRIS | https://www.gob.mx/cms/uploads/attachment/file/736138/Lista_Antibi_ticos_fracci_n_IV.pdf | "Fecha de actualización 15/05/2022"; 500 records | Section 3; informative, not legal |
| Sistema de recetarios electrónicos para medicamentos de Fracción I | COFEPRIS (gob.mx) | https://www.gob.mx/cofepris/acciones-y-programas/sistema-de-recetarios-electronicos-para-medicamentos-de-fraccion-i | Page dated 03-08-2021 | Pharmacies validate fraction I prescriptions before dispensing |
| NOM-072-SSA1-2012 catalog entry | Secretaría de Economía | https://platiica.economia.gob.mx/normalizacion/nom-072-ssa1-2012/ | "Vigente"; systematic review 20-02-2022, result "Modificación" | Status of the standard |
| Lineamientos para el Uso Seguro de Medicamentos e Insumos para la Salud | Secretaría de Salud (DGPLADES) | https://www.gob.mx/cms/uploads/attachment/file/1101221/Lineamientos_para_el_Uso_Seguro_de_Medicamentos_e_Insumos_para_la_Salud_Sept_26.pdf | 1st edition, 2026; guidance only | Still cites the 2010 antibiotics regulation |

Not fetched or not verified:

- The Secretaría de Salud's own RIS copy (oag.salud.gob.mx, "56-31052021.pdf") was found but could not be fetched because the host did not resolve. The Cámara de Diputados regulations index does not list the RIS.
- The full DOF text of the 2026-04-24 RIS decree was not fetched; only the Supreme Court summary was.
- No official source was found that modifies or abrogates the 2010 antibiotics agreement, and none that certifies it is in force.
- The pharmacy supplement of the Farmacopea de los Estados Unidos Mexicanos and state-level rules were not consulted.
- Law-firm summaries of the 2026 RIS amendment turned up in searches but were not used as evidence.
