# Application architecture proposal

Status: proposal for the project owner's decision, 2026-10-21. Not a decision: no identifier is defined here, the stack, provider, and production topology stay open in P-10, and nothing described here is implemented or tested. Once the owner decides, the accepted points become D-* entries in `00-context.md` and the architecture document `08-architecture.md` is written from them. Diagrams are not drawn here: a brief in `briefs/` would commission them through Claude Design. *Note of 2026-10-30:* D-51 in `00-context.md` confirms the strict SQL-first data-access policy (version-controlled SQL migrations, critical operations in stored procedures, views and functions where appropriate, application database identities limited to the `EXECUTE` and `SELECT` permissions they require, session-related operations through stored procedures); every other point of this note, including one schema per module and the process split, stays a proposal.

The project is academic, but the team asked on 2026-10-21 that it be designed as a first version for a real hospital, with security and isolation of hospital information as primary goals. That priority is a team statement in conversation, not yet a recorded decision; this note assumes it.

## Recommendation

Build **one modular-monolith core with facades separated by trust zone**. The core is one codebase, one version, and one SQL Server database. It is deployed in several process roles: a patient API, the hospital application, and background workers. A separate public portal sits in front of the patient API and holds no database credentials. Each process gets its own minimal database login. Every critical operation stays a single database transaction inside the core.

Microservices are rejected for this version. A single deployable that checks the network route by route is also rejected, because the security priority demands a stronger boundary. The main open point is where the core runs in a real installation (P-10). That choice changes availability, cost, and who operates the system, not the architecture's shape.

## Decision drivers

| Driver | Source | Consequence for the architecture |
| --- | --- | --- |
| Staff functions are reachable only on site, inside the hospital network, never through remote access or a remote-access VPN; patient functions stay on the Internet | D-03, D-09, D-41; RNF-03; RN-21 | Two entry points in different trust zones; the staff application is not routable from the Internet or from the public zone |
| Authentication and authorization are enforced on the server for every request, even with a known identifier | RNF-04 | The core authorizes every patient request itself; the portal is an untrusted client |
| Consultation closure is one atomic transaction across the prescription with its medication and service lines, scheduling, and history (D-55; D-56; D-77) | D-30; RN-45; SPEC-002/CA-15, SPEC-002/CA-16 | One database and one transactional core; no saga for closure |
| Sales, payment verification against expiration, booking, and staff account creation also cross modules | SPEC-002 step 7; D-24; RN-02/RN-03; D-27 | Same: single-transaction use cases inside the core |
| The system sends no e-mail; the patient receives the final prescription printed when the consultation closes, and downloads the appointment receipt as a PDF in the portal; the doctor views and downloads as PDF only the prescriptions the doctor issued | D-52 (in part); D-76; D-142; RN-67 (withdrawn) | No e-mail outbox or provider; the PDF is rendered on request from the data frozen at closure |
| A payment counts only with evidence verified on the server; the academic payment is simulated | RF-07; D-24; D-38 | Payment verification lives in the core; the simulator behaves as an external party |
| Data scopes differ by audience: no clinical content for the cashier, no results for reception, read-all except the consultation in progress for the administrator | RN-14; RN-31; RN-53; RN-58 | Authorization and data projections are enforced in the core, never only in a user interface |
| Audit logs are insert-only | RN-17; RN-44 | Database permissions and triggers, written in the same transaction |
| SQL Server is mandatory; the second rubric grades scripts, views, functions, connection, and appointment insertion | RNF-01; `06-source-requirements.md` | Invariants that need atomicity live in the database; a single relational schema |
| Team of at most four students | `06-source-requirements.md` | Operable with one repository, one pipeline per zone, and container tooling |
| Load, availability targets, and recovery targets are unknown | RNF-09, RNF-10 | Design for safe growth; do not optimize for an invented scale |
| Spanish interfaces, patient interface usable on mobile, staff on a computer | RNF-02; RNF-07 | Server-rendered pages with progressive enhancement; the autosave states of D-30 need client script |

## Options evaluated

| Option | Description | Verdict | Main reason |
| --- | --- | --- | --- |
| Single deployable with per-route network checks | One application serves patients and staff; each route is classified (option D of `11-hospital-network-access.md`) | Rejected | Staff code and a broad database login sit in an Internet-facing process; one misclassified route leaks a protected function |
| Two applications, portal connected to SQL Server with a restricted login | Portal and hospital application share the database, each with its own login | Rejected | The database cannot verify which patient is asking, so a compromised portal reads every patient's results; it also places a database credential and a TDS route in the public zone |
| **Modular core with trust-zone facades** | Public portal → private patient API → database; hospital application and workers on the same core | **Recommended** | Keeps ACID and one source of truth, and limits a portal compromise to the sessions active during the compromise |
| Patient API exposed directly behind a reverse proxy, with no separate portal | The core's patient process renders the portal itself | Fallback only | Cheaper, but the largest attack surface (page rendering, uploads, interface dependencies) then runs in a process that holds a database login |
| Microservices by domain | One service and one database per capability | Rejected | Turns D-30 closure, sales, and payment verification into sagas; loses foreign keys and cross-domain views; disproportionate for the team |
| Two systems with a replicated portal store | The portal keeps its own copy of patient data, synchronized by messages | Reserved | Only if the real topology forbids any connection into the core's zone; adds synchronization and staleness |

## Recommended architecture

### Components and responsibilities

| Component | Zone | Responsibility | Never does | Database access |
| --- | --- | --- | --- | --- |
| Public edge | Public | TLS, request limits, rate limiting, bot filtering in front of the portal | Business logic | None |
| `portal-web` | Public (DMZ) | Spanish patient and guardian interface, mobile first; keeps only an opaque session reference in a host-only cookie; calls `patient-api` over mutual TLS; relays payment notifications unchanged to the core | Hold database credentials, staff code, password hashes, or durable patient data; decide who the patient is | None |
| `patient-api` | Application (private) | Patient and guardian use cases only; patient sign-in and server-side sessions; derives the subject from the session; authorizes own and linked-minor data (RN-55); one transaction per call; verifies payment events; streams PDFs | Serve staff use cases; take a patient identifier from the caller as authority; decide network position | `EXECUTE` on patient procedures and audience views only |
| `hospital-web` | Application (private), reachable only from staff segments | Interfaces and use cases of doctors, reception, cashier, and administrator; staff sign-in with the institutional identifier (D-27); network check on every request (RNF-03); consultation autosave and closure (D-30) | Accept forwarded addresses from the portal or the public zone; be reachable from the Internet | `EXECUTE` on staff procedures and views |
| `worker-scheduling` | Application (private), no Internet egress | Expiration (RN-06), the unresolved-appointment queue (D-24), the automatic No-show of consultations (RN-63; D-131), the automatic Realizado and No acudió of services (RN-39; D-83), simulated refund execution (D-38) | Read clinical content | Its own login, scheduling and payment procedures |
| `worker-documents` | Application (private), no Internet egress | Simulated result generation (RN-53; one generic template, D-122); it sends no e-mail (D-76) | Send e-mail (D-76) | Its own login: write result rows |
| Payment simulator | Outside the trust zones (academic only) | Plays the external provider: shows the simulated payment page and sends a signed notification (D-38) | Write to the database | None |
| SQL Server | Data (private) | Single source of truth: schema, procedures, views, functions, audit | Accept connections from the public zone or the Internet | Separate logins per process; a separate migration identity |

A guardian is a patient-role account (D-34), so guardian access goes through `patient-api` as well. Technicians have no account (D-33) and appear only inside `hospital-web`.

### Code organization

- One repository and one core version. The core holds the eight modules suggested in the 2026-10-21 analysis: catalogs, accounts and people, scheduling, clinical, services, check-in, cashier and pharmacy, and online payments. Its dependency graph has no cycles.
- Three entry points compose the core: `patient-api`, `hospital-web`, and the workers. Each mounts only the use cases of its role, so an unmounted use case does not exist in that process.
- `portal-web` depends only on the published contract of `patient-api` (schemas and a generated client). A check in continuous integration rejects any import of core modules from the portal.
- Business rules exist once, in the core: prices, valid slots, refund bands, clinical windows, and authorization. The portal only validates formats and hides actions the user cannot take; the core decides.

### Trust zones and allowed flows

| From | To | Allowed | Notes |
| --- | --- | --- | --- |
| Internet | Public edge → `portal-web` | HTTPS | The only inbound path from the Internet |
| `portal-web` | `patient-api` | HTTPS with mutual TLS, one port | Allow-listed portal addresses only; no public DNS name |
| Staff segments of the hospital network | Internal edge → `hospital-web` | HTTPS | Guest Wi-Fi, remote-access pools, and the public zone are excluded (D-41) |
| `patient-api`, `hospital-web`, workers | SQL Server | TDS with encryption, one login each | Nothing else reaches the database |
| Payment provider or simulator | Public edge → relay → core inbox | HTTPS | The core verifies the signature; the relay only forwards |
| Anything | Anything else | Denied | Default deny in both directions, including the portal's outbound traffic |

The portal is never a trusted proxy for `hospital-web`, and the public zone never counts as a hospital network. Otherwise a compromised portal could relay requests that look like on-site traffic, which would defeat RNF-03 and D-41.

### Identity, sessions, and authorization

- **Patients and guardians** sign in with their registered e-mail (D-27) on the portal. `patient-api` verifies the password and creates a server-side session (the deferred `user_session` table in `07-data-model.md`). The portal holds only the session's opaque identifier, so it cannot mint or extend sessions. Optional second factor for patients and password recovery need a specification; SPEC-004 leaves recovery out of scope.
- **Staff** sign in only in `hospital-web` with the institutional identifier and password, from a staff segment (D-27; D-41). The portal has no staff sign-in. That splits UI-C01 into two screens and makes the P-10 question about testing staff passwords from outside moot.
- **Administrator**: reads all hospital data except a consultation in progress (D-35; RN-58), so it is the highest-value account. A mandatory second factor is proposed for it; its reads are not logged in the academic version (D-120).
- **Doctors, reception, cashier**: a second factor is proposed for evaluation against usability on shared workstations. Short idle timeouts with fast re-authentication preserve both security and clinical flow; the session values in the project plan are proposals.
- **No single sign-on across zones**: separate cookies, session stores, and audiences. A person who is both staff and patient keeps two accounts, since each account has exactly one role (D-71).
- **Authorization lives only in the core**: role plus data scope (the D-24 clinical window, the assigned doctor, RN-14, RN-31, RN-55, RN-58), applied in `patient-api` and `hospital-web` and backed by database permissions.

### Data and transactions

- **One database per environment**, one SQL Server schema per core module, and permissions granted per schema. Application logins get `EXECUTE` on procedures and `SELECT` on audience views, never direct table access. This changes `07-data-model.md`, which today names tables without schemas.
- **Every use case is one transaction**, in one call. Booking, payment verification, expiration, cancellation with entitlement, autosave with a revision check, consultation closure, sale finalization, and staff account creation each run as a single procedure call with `SET XACT_ABORT ON`, a canonical lock order, and the audit insert in the same transaction (RN-17). They use one database time read after the locks are taken, and deadlock retries are bounded.
- **Idempotency** becomes mandatory across the portal-to-core boundary: an operation key per booking, payment, refund, and sale, so a retry after a lost response returns the original result. This promotes the deferred `operation_request` table.
- **Inbox and outbox**: `payment_provider_event` is the inbox, and `refund_request` and result generation are outboxes. Workers claim rows with locking hints that skip rows other workers hold, and every handler is idempotent.
- **PDFs** (prescriptions, results): proposed inside SQL Server for this version, to keep one backup and transactional consistency with their rows; a private object store is the alternative. They are always streamed through the core and are never exposed through public storage links.
- **Encryption**: TLS everywhere, encrypted connections to SQL Server, and encrypted storage and backups. Which features apply depends on the SQL Server edition and version, still open.

### Cross-zone operations

| Operation | Flow |
| --- | --- |
| Availability | The portal asks `patient-api` for free slots by specialty, doctor, and range; the core computes them (`fn_doctor_slots`, proposed). The portal may cache them for seconds; the final check happens at confirmation. Rate-limited per session and address |
| Booking | One command with an operation key: appointment, payment reference with its items, and audit in one transaction (RN-02, RN-03, RN-47; RF-05, RF-06); the reply carries the folio and the reference. Reception books the same use case through `hospital-web` |
| Simulated payment | The patient is sent to the simulator, which sends a signed event through the relay to the core's inbox. The core verifies the signature and applies status 1 → 2 within the D-24 deadline. The portal only polls the status (RF-07; D-38) |
| Own results and services | The core takes the patient from the session, checks ownership or the guardian link, and streams the PDF without caching. Under D-45 (2026-10-22) the guardian sees a linked minor's results until the former minor's adult account exists, and none afterwards |
| Prescriptions and receipts | The portal lets the patient open and download the appointment receipt as a PDF; the patient no longer views or downloads the prescription in the portal and receives it printed at closure (D-52 in part; D-76; D-142; RN-67 withdrawn; UI-P04; UI-P05); no delivery status exists |
| Cancellation and refunds | The core computes the entitlement (RN-07, RN-59; services are not cancelable, D-78); the portal shows it. Refund execution goes through the outbox, simulated (D-38) |
| Incomplete-consultation choice | The patient's choice is a `patient-api` command: the refund choice creates the refund in the same operation, with no administrator validation (D-79), and the follow-up choice is the booking of the free appointment, which reception may also make in `hospital-web` on the patient's behalf (D-80) |

### Security controls by layer

| Layer | Controls | Threat addressed |
| --- | --- | --- |
| Public edge | TLS, request size limits, rate limits, bot and credential-stuffing protection | Automation, denial of service, password guessing |
| `portal-web` | No core code, no database credentials, CSRF protection, output escaping, content security policy, `no-store` on personal pages, dependency scanning | Code execution or injection in the portal reaching hospital data |
| Portal ↔ core link | Mutual TLS, allow-listed addresses, closed list of use cases, schema validation, per-session rate limits | Lateral movement from a compromised portal |
| `patient-api` | Subject derived from the server-side session, ownership checks on every object, opaque identifiers in responses, payment-signature verification | Insecure direct object references, forged payments, session forgery |
| `hospital-web` | Per-request network check using the connection address and only internal trusted proxies; role and scope policies; short sessions; second factor for the administrator | Remote use of staff functions, privilege misuse, stolen sessions |
| Workers | Separate logins by sensitivity, outbound allow-list, no inbound ports | A worker compromise spreading or leaking data |
| SQL Server | No public network access, logins per process with `EXECUTE` only, insert-only audit with blocking triggers, no concatenated dynamic SQL, cross-database ownership chaining and `TRUSTWORTHY` off, a separate migration identity, encrypted backups | Data theft, privilege escalation, audit tampering |
| Operations | Separate pipelines, secrets, and administrator identities per zone; secret rotation; host-level separation in production | One stolen credential deploying or reading everything |
| Monitoring | Logs without clinical content, correlation identifiers, alerts on enumeration, on authorization failures, on staff requests from outside, and on bulk administrator reads (P-10; D-120 logs no administrator reads in the academic version) | Undetected abuse |

Abuse cases the design must withstand, to be turned into tests:

| Scenario | Outcome in this architecture |
| --- | --- |
| Remote code execution in `portal-web` | The attacker sees the traffic of sessions active during the compromise and the passwords typed then; it cannot reach the database, staff functions, or other patients' data |
| A logged-in patient changes an identifier in a request | Rejected by the ownership check in the core (RNF-04) |
| Forged payment notification | Rejected by signature verification in the core; no status change |
| Forged `X-Forwarded-For` toward `hospital-web` from outside | No route from outside; if one existed, the connection address decides (RNF-03) |
| Compromised staff workstation or insider | Limited by role and scope, audited (RN-17); the administrator's read-all access is the largest residual risk, and its reads are not logged in the academic version (D-120) |
| Stolen backup | Encrypted backups; key custody to be decided |
| Flood of availability queries | Edge and per-session limits; short cache; the database stays protected for clinical work |

### Usability

- **Portal**: Spanish, mobile first (RNF-02), server-rendered so it works on modest phones and slow links, accessibility proposed at WCAG 2.2 AA. A double submission of a booking or payment is harmless because of operation keys. When the core is unreachable, the portal says so plainly and promises nothing about the operation's state, and the patient can check it later.
- **Hospital application**: desktop and keyboard first, with the autosave states and conflict handling of D-30 and the network-required screen UI-C03. Session timeouts are tuned to shared consultation-room and reception computers.
- **Two sign-in screens** replace the single UI-C01: patients never see a staff login, and staff never type passwords into an Internet-facing page.

### Scalability and availability

| Part | Scales independently? | Note |
| --- | --- | --- |
| `portal-web` | Yes, stateless | More instances only help while the core and the database keep up |
| `patient-api`, `hospital-web` | Yes, stateless (sessions in the database) | Same database bottleneck |
| Workers | Yes, per job type | Claiming with row locks lets several instances share an outbox |
| SQL Server | No: one primary for writes | Scale up first; indexes, the deferred `slot_reservation` table, and a readable secondary for administrator reports when the edition allows |
| Hot rows (doctor and slot locks), sequences, schema, contract | No | They stay coupled by design, which is the cost of ACID |

Which component carries the most load is unknown. Consultation autosave writes every 3 to 30 seconds per open consultation (RN-45), and administrator reads can be heavy (RN-58), so the hospital side may outweigh the portal in database work. The portal mostly carries hostile traffic, which the edge absorbs.

| Failure | Effect | Response |
| --- | --- | --- |
| `portal-web` or `patient-api` down | No online booking or payment; hospital work continues, and reception can book on behalf | Clear message; redundancy where needed |
| `hospital-web` down | Clinical and front-desk work stops | Redundant instances; a written downtime procedure for clinical care (not yet in the documents) |
| SQL Server down | Everything stops | High availability per edition; recovery targets RNF-09 |
| `worker-scheduling` down | Expiration is still enforced at booking and availability reads (`03-business-rules.md`) | Catch up on restart |
| `worker-documents` down | Results are delayed; closure and the doctor's prescription downloads are unaffected | Catch up on restart |
| Portal-to-core link lost | Requests time out; some may have committed | Operation keys and status queries |

Growth path, only when the revisit triggers below fire: a reporting store fed from the database for administrator analytics; an integration worker for laboratory, imaging, or insurer systems; an object store for documents; and a decision on tenancy if several hospitals join. Scheduling, clinical, services, and cashier stay together while their transactions stay atomic.

### Observability and operations

- A correlation identifier travels from the edge through the portal, the core, and the procedure call.
- Logs are structured and never carry clinical content, passwords, or tokens; the audit tables are not logs.
- Metrics: latency per use case, lock waits and deadlocks, outbox and expiration lag, authorization failures, and rejected network checks.
- Health checks per process; backups with a restore test before RNF-09 is called verified.
- Schema changes are applied in expand-then-contract steps, so the portal, the core, and the workers never need a lockstep release.

## Topologies

### Academic demonstration

- One x86-64 host, because SQL Server is not supported under emulation on Apple Silicon, as the project plan notes. The host runs containers on three networks: `dmz` (edge, `portal-web`, payment simulator), `app` (`patient-api`, `hospital-web`, workers), and `data` (SQL Server Developer).
- `hospital-web` is published only on the interface of the lab network, which plays the hospital network as in `11-hospital-network-access.md`. The portal is published on a second interface or subnet.
- Five database logins and one migration identity, created by the migration scripts.
- Demonstrations, besides the network test script of `11-hospital-network-access.md`:
    - from inside the portal container, SQL Server and `hospital-web` are unreachable;
    - `patient-api` without a session answers 401, and patient A asking for patient B's data answers 403;
    - an unsigned payment event is rejected;
    - closure still succeeds while `worker-documents` is stopped, and the doctor can still view and download the prescription the doctor issued.
- Limit: containers sharing one kernel are not production isolation; say so when presenting.

### Real installation

| Placement | Description | Strengths | Weaknesses |
| --- | --- | --- | --- |
| Hospital-hosted core (option A of `11-hospital-network-access.md`) | Core, workers, and SQL Server in the hospital's data center; portal in the hospital's DMZ, published through its Internet links; encrypted off-site backups | Clinical work survives an Internet outage; data stays on premises; the strongest D-41 enforcement | The hospital operates servers, power, patching, and backups around the clock; the portal depends on the hospital's links |
| Cloud-hosted core (options B or C) | Three private subnets in a cloud network; staff reach `hospital-web` through a site-to-site tunnel or an egress allow-list | Managed infrastructure and easier redundancy | A hospital Internet outage stops clinical work, unless there are redundant links and a downtime procedure |
| Split (core on premises, portal in the cloud) | The portal reaches the core through an outbound connector opened from inside | No inbound opening into the hospital | Most complex; justified only when policy forbids both other placements |

Leaning: the hospital-hosted core when the hospital has or will contract round-the-clock IT operations, because clinical continuity outweighs portal availability. Otherwise, the cloud-hosted core with redundant links and a written downtime procedure. This choice belongs to the owner under P-10.

## Separation matrix

| Separation | Recommended state |
| --- | --- |
| Code | One core and one version; the portal is a separate package that may import only the patient-API contract |
| Processes | `portal-web`, `patient-api`, `hospital-web`, `worker-scheduling`, `worker-documents` |
| Network | Public, application, and data zones, plus staff segments; default deny; flows as in the table above |
| Credentials | No database login for the portal; one login per core process; separate certificates, secrets, cookies, and session stores per zone |
| Data | One database and one source of truth; the portal stores no domain data |
| Deployment | The portal and the core are released independently through a backward-compatible contract; the core's processes are released together |
| Failures | Separated between processes and zones; the database and the hospital's connectivity remain shared failure points |

## What this architecture is and is not

- It is a **modular-monolith core with trust-zone facades**: decomposed by trust boundary, not by business domain, with one source of truth. "Hybrid" is too vague; "macroservices" and "distributed modular monolith" imply a split by domain that does not happen here.
- It is not microservices. A worker stays part of the monolith while it shares the core's code, version, and database and owns no data of its own. It would become a microservice, or a piece of a distributed monolith, if it got its own repository or release cycle while still writing core tables.
- The core remains transactional while four conditions hold: one call is one transaction; processes do not call each other except portal to `patient-api`; the core is one version; and nothing outside the core writes to the database.

## Consequences

### For existing documents

- `00-context.md`: the accepted points become D-* decisions, and the sub-questions of P-10 they answer are marked resolved; the rest of P-10 stays open.
- `02-requirements.md`: RNF-03 gains the rule that the public zone never counts as on site and that the portal is never a trusted proxy. The research note's proposal that the database is never reachable from the Internet becomes a requirement if accepted.
- `04-view-design.md` and SPEC-004: UI-C01 splits into a patient sign-in in the portal and a staff sign-in in the hospital application.
- `03-business-rules.md`: the network column of the permissions matrix keeps "Public" for patient functions, now served through the portal and `patient-api`.
- `07-data-model.md`: one schema per module; `user_session` and `operation_request` move from deferred to required; PDF storage is decided.
- `09-roadmap.md`: `08-architecture.md` no longer waits for the stack; it is written from the accepted decisions, and the stack follows.
- A brief in `briefs/` commissions the architecture and topology diagrams through Claude Design.

### Costs and risks

- More moving parts for a team of at most four people: five processes, five logins, certificates, two pipelines. Container tooling keeps this manageable; Kubernetes, a message broker, and a service mesh are not needed.
- Schedule: the second assessment grades appointment insertion from the application (30%). A walking skeleton through every zone must come first so the architecture does not delay that deliverable.
- Production cost: SQL Server licensing (the Developer edition is not for production), hosting or hardware, and operations staff, none of them priced here.
- Contract drift between the portal and the core; mitigated by a generated client and contract tests.

## Revisit triggers

| Signal | Proposed threshold, to be agreed | Action |
| --- | --- | --- |
| Several teams with their own backlogs | More than one team, or pull requests blocked by another team more than 20% of the time | Consider extracting the module with the fewest incoming dependencies |
| Database saturation | Sustained CPU above 70%, or deadlocks above 1% of bookings | Indexes, `slot_reservation`, a readable secondary; not microservices |
| Portal traffic degrades staff work | Staff p95 latency up 50% during portal peaks | Tighter limits, a read path for availability, per-process resources |
| A legal duty to separate clinical data physically | Any confirmed regulation | Two systems with a contract |
| External integrations with their own service levels | Two or more real systems (laboratory, imaging, insurers, a live payment provider) | An integration worker or gateway |
| The owner relaxes D-30 toward eventual consistency | A recorded decision | Re-evaluate splitting cashier and services |
| Several hospitals | A recorded decision | Tenancy design |

## Decisions for the project owner

1. Adopt the modular-monolith core with trust-zone facades. Recommended: yes.
2. Portal access to data only through `patient-api`, with no database login. Recommended: yes.
3. Patient sign-in and sessions in the core, with an external identity provider considered later. Recommended: yes.
4. `patient-api` as a process separate from `hospital-web`. Recommended: yes.
5. Workers split by data sensitivity (scheduling and documents). Recommended: yes.
6. Payment verification in the core, with the simulator as an external party. Recommended: yes.
7. PDF storage: SQL Server for this version, or a private object store. Recommended: SQL Server.
8. Real placement under P-10: hospital-hosted or cloud-hosted core. Recommended: hospital-hosted if round-the-clock IT operations exist.
9. Second factor: mandatory for the administrator; evaluated for other staff against usability. Recommended: yes.
10. The doctor's non-clinical functions served by `hospital-web` until P-10 decides otherwise. Recommended: yes. *D-122 (2026-11-30) keeps every doctor function on site, which this recommendation already assumes.*
11. Separate pipelines, secrets, and administrator identities per zone. Recommended: yes.
12. SQL Server edition, high availability, and recovery targets (RNF-09). Needs figures from the owner.
13. A written downtime procedure for clinical care. Needs the owner.
14. Stack, chosen afterwards against these criteria: a mature SQL Server driver with transactions and row versioning, server-side sessions, mutual TLS, separate builds per deployable from one repository, server rendering with light client script, testability against a real SQL Server, and the team's skills. Node with TypeScript and ASP.NET Core both fit; the choice stays in P-10.

## Next steps

1. The owner reviews this note and answers the decisions above; the accepted answers are recorded as D-* in `00-context.md`, with the matching P-10 sub-questions closed.
2. A threat model and data classification per zone, which turns the abuse cases above into acceptance criteria.
3. `08-architecture.md` written from the accepted decisions, together with the document changes listed under Consequences and their Spanish mirrors, followed by a brief for the architecture diagram.
4. Stack and database host chosen against the criteria in decision 14.
5. A walking skeleton: the repository with its four deployables and the dependency rule in continuous integration, three container networks, five logins and migrations, patient sign-in plus availability through the portal, staff sign-in plus the network check, and the security demonstrations listed above.
6. SPEC-001 end to end through both facades, then the simulated payment, SPEC-004, and SPEC-002, each with its acceptance criteria as tests.

## Repository sources

`00-context.md` (D-03, D-09, D-24, D-27, D-30, D-31, D-33, D-34, D-35, D-36, D-38, D-40, D-41, D-52, D-76, D-83, D-142; P-02, P-10, P-12, P-30, P-31), `02-requirements.md` (RF-05, RF-06, RF-07; RNF-01–RNF-04, RNF-07, RNF-09, RNF-10), `03-business-rules.md` (RN-02, RN-03, RN-06, RN-07, RN-14, RN-17, RN-21, RN-31, RN-39, RN-44, RN-45, RN-47, RN-48, RN-49, RN-53, RN-55, RN-58, RN-59, RN-67 (withdrawn)), `04-view-design.md` (UI-C01, UI-C03, UI-P05), `07-data-model.md`, `11-hospital-network-access.md`, `06-source-requirements.md`, the specifications SPEC-001, SPEC-002, and SPEC-004, and `../plans/2026-10-16-project-plan.md` for the proposals it cites as proposals.
