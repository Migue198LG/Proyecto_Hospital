# Problem statement and objectives

Status: draft v0.2 for team review, 2026-10-16; module list added 2026-10-18 from the review of a teammate's requirements document; service channels, outcomes, and walk-in records updated 2026-10-22 for D-42–D-45. Scope source: S1; submission structure: S2, defined in `00-context.md`. The hospital and its operating problems are assumptions of a fictional academic case, not observed findings.

## Problem statement

The project describes an unnamed fictional hospital whose name and visual identity are still to be defined under P-09. Its operations require coordinating patients, doctor availability, consultation rooms, appointments, payments, and medical care. The case assumes that this information is managed in separate records, which produces scheduling conflicts, inconsistencies between an appointment's status and its payment, and difficulties reviewing the history of operations.

Management also needs to apply advance-booking, online consultation prepayment by línea de captura, online cancellation, and online refund policies consistently (D-04). The cashier collects only medication and additional-service payments; those sales and stock are separate from consultation payments. Additional services may be requested during a consultation, added to a booking, booked alone online, booked the same day by reception for a person at the hospital, or sold to a walk-in customer whose basic details are recorded without an account, and their physical fulfillment must be traceable (D-26; D-44; D-45). Clinical data must be accessed according to each user’s responsibilities.

The project proposes a centralized web system to support these operations, with five roles and a Microsoft SQL Server database. Its related modules cover the minimum entities of the source (S1 p. 2): users and accounts, patients, employees and doctors, specialties and consultation rooms, appointments and online payments, consultations and prescriptions, pharmacy and stock, additional services, cashier sales, and audit logs. It separates reception and cashier tasks, preserves traceability, and restricts reception, administration, cashier operations, and the doctor's consultation functions to the hospital network, available only on site and never through remote access (D-03/D-09/D-41).

**Evidence note:** the risks above are assumptions of the fictional case and describe the problem the project seeks to solve. No actual hospital has been studied, and it has not been demonstrated that one uses separate records or experiences these problems. If the team adopts a reference institution, replace this formulation with evidence from that institution's operations.

## General objective

Develop a web system that manages a hospital's appointments and associated operations, applying business rules, role-based permissions, and activity logging using Microsoft SQL Server.

## Specific objectives

- Facilitate patient registration and appointment requests with valid availability (RF-02, RF-05, RF-06).
- Keep appointment statuses, payments, cancellations, refunds, and outcomes synchronized, including no-shows and free replacement and follow-up appointments (RF-07, RF-09, RF-10, RF-16, RF-28, RF-31).
- Support doctors in reviewing medical history, recording consultations with autosave, and issuing final prescriptions that the patient receives printed when the consultation closes and that the doctor sees and downloads as a PDF only for the prescriptions the doctor issued (RF-11, RF-12; RF-35 withdrawn; D-30; D-76; D-142).
- Facilitate medication and service sales with sales receipts and stock control (RF-13, RF-14).
- Separate patient, doctor, reception, cashier, and administration responsibilities (RF-01, RF-03, RNF-03, RNF-04).
- Record appointment and consultation activity in audit logs that cannot be edited or deleted (RF-15, RNF-08).

Each objective is measured through the acceptance criteria of the requirements it cites in `02-requirements.md`.

## Proposed evidence of success

Detailed criteria are in `02-requirements.md`. The demonstration must allow a valid appointment to be scheduled, reject one that violates the rules, confirm a simulated online payment, check the patient in within the consultation check-in window (D-43), cancel according to the policy, conduct an autosaved consultation, create its final prescription and hand it to the patient printed, and generate a receipt for a sale.

It will also verify that reception cannot collect payments or view clinical content, and that reception, administration, cashier operations, and the doctor's consultation functions reject access from outside the hospital network, including through a remote-access VPN. Authentication and role permissions must still apply inside the hospital network. These are project criteria, not results already achieved.

The first assessment (S2) evaluates this statement together with the requirements, business rules, context diagrams, entity-relationship model, and data dictionary; the second (S3) evaluates the working demonstration described above.
