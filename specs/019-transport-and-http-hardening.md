# SPEC-019 — Transport and HTTP hardening

Status: draft. Owner: to be assigned.

## Need and scope

The second assessment builds only the encrypted database connection, least-privilege access (D-51), and the hospital-network check on staff routes (D-41). The owner deferred the rest of the transport and HTTP protection to the final submission (M9; `docs/09-roadmap.md`, "Deferred to the final submission"). This spec defines it so that, at the final submission, the browser-to-server channel is encrypted, the server verifies the SQL Server certificate, responses carry a complete set of security headers, oversized and abusive requests are rejected, and no response reveals internal details.

In scope:

- HTTPS between the browser and the server (the termination mechanism is an open choice, see "Open questions").
- Validation of the SQL Server certificate (`DB_TRUST_SERVER_CERTIFICATE=false`).
- Security headers (some already exist in `app/server/index.ts`).
- Request size limits and slow-request timeouts.
- Rate limiting on booking and a generic per-address limiter; the sign-in throttle is owned by SPEC-009 and this spec only applies its outcome as 429 `RATE_LIMITED`.
- The error-detail policy.

Out of scope: session cookie flags, session lifetimes, password hashing, and login procedures (SPEC-009 and P-10); encryption at rest and secrets (SPEC-020); the closing scan and audit (SPEC-021); the production network design and provider, and a real payment provider (P-10, P-01). This spec does not decide any open choice; where a value is needed it is listed as an open question.

## References

- Requirements: RNF-03 (network position, client address from the connection or the rightmost non-trusted proxy entry), RNF-04 (server-side authorization), RNF-06 (protected transport), RNF-11 (generic authentication failures; throttling or lockout "follows the technical design").
- Rules: RN-17 (audit logs are insert-only; rate-limit rejections are not required to be logged, see open question OQ-5). No PRN-* is accepted by this spec.
- Decisions: D-41 (hospital network; a VPN is not proof of presence), D-51 (SQL-first; identities limited to `EXECUTE`/`SELECT`), D-85 (stack and database host: local Docker for development, the presenter's own SQL Server 2019 or later for the demonstration), D-38 (payments are simulated).
- Open questions: P-10 (production network design, TLS termination, trusted proxies, session behavior), P-01 (production payment integration).
- Related specs: SPEC-009 (sessions and login; cookie flags and session lifetimes), SPEC-020 (data protection and secrets), SPEC-021 (final verification).
- Screens: no new screens; the existing Spanish error messages of `app/server/errors.ts` are reused. Rate-limit rejections need one Spanish message and a retry hint in the sign-in and booking screens (UI-* reference to be added with SPEC-009).

## Actors, permissions, and data

- Every client of the web application is affected, patient and staff alike; the controls are transport-level and grant no permission by themselves. Staff routes keep the hospital-network check first (D-41; RNF-03) and then the checks of SPEC-009.
- The client address used for rate limiting is derived exactly as for the network check (connection address, or the rightmost entry not added by a configured trusted proxy), never read directly from `X-Forwarded-For`.
- Data that must never appear in a response or a log: SQL error text, stack traces, connection strings, passwords, tokens, hashes, and the database login name.
- Configuration inputs (environment variables, never committed): `PORT`, `DB_TRUST_SERVER_CERTIFICATE`, `HOSPITAL_NETWORK_CIDRS`, `TRUSTED_PROXIES` (existing); planned names for the TLS and limit settings are listed in the technical plan.

## Behavior

1. **HTTPS.** In the final-submission configuration the server is reachable only over HTTPS. Plain HTTP either does not listen or answers a redirect to HTTPS; it never serves the API or the web application. When HTTPS is terminated in front of Node, `TRUSTED_PROXIES` must name the terminator so that the client address stays correct (RNF-03). The `Strict-Transport-Security` header is sent only on HTTPS responses.
2. **SQL Server certificate.** In the final-submission configuration the application connects with `encrypt: true` and `trustServerCertificate: false`, so a certificate that does not validate stops the connection (it surfaces as the existing `DB_UNAVAILABLE` response, never as a detailed error). `DB_TRUST_SERVER_CERTIFICATE` is parsed strictly: only the exact values `true` and `false` are accepted and anything else stops startup (today any value other than `false` means trust). The development container and the presenter's SQL Server may use a self-signed certificate; the validated setting is a documented final-submission option, not the demo default (see OQ-2).
3. **Headers.** Every response keeps `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy: no-referrer`, and no `X-Powered-By` (already built). To be added: `Strict-Transport-Security` (HTTPS only), `Content-Security-Policy` compatible with the Tailwind and TypeScript front end, `Cross-Origin-Opener-Policy`, `Permissions-Policy` that disables unused browser features, and `Cache-Control: no-store` on API responses. There is no CORS: the application is same-origin only.
4. **Size and time limits.** The JSON body limit is set explicitly (a small value suited to the largest legitimate request; the number is open, OQ-3). A larger body is rejected with 413 mapped to the generic `VALIDATION_ERROR`; unsupported content types and malformed JSON are rejected the same way (already mapped in `errors.ts`). Header and request timeouts stay as built (`headersTimeout`, `requestTimeout`) and are covered by a test.
5. **Rate limiting.** Two limiters run before any procedure call and keep their counters in server memory (single-process academic deployment):
   - a generic per-client-address limiter on API requests (maximum open); the sign-in throttle itself (attempts, window, per account or per address) is owned by SPEC-009, and this spec only answers its throttled outcome as 429 with the single error code `RATE_LIMITED`;
   - booking requests (`POST /api/appointments`), counted per authenticated subject once SPEC-009 exists and per client address before that.
   A limited request answers 429 with a `Retry-After` header and a generic Spanish message that does not reveal whether an account exists (RNF-11). Windows, maximums, and whether repeated failures also lock an account are open (OQ-4; sign-in throttling and lockout are SPEC-009's; RNF-11 and P-10 leave lockout open and lockout can be used to deny service to a named patient). A limit never replaces the server-side checks of booking (SPEC-001) or the database locks (RNF-05).
6. **Error-detail policy.** Clients receive only a code and a Spanish message from `ERROR_TABLE`. Unknown errors become `INTERNAL_ERROR` (500); database failures become `DB_UNAVAILABLE` (503); unknown API paths answer JSON `NOT_FOUND`. The real error is logged server-side without credentials or tokens. `GET /api/health` stays public and returns only `ok` and `db` status. A stack trace is never sent, in any environment.

## Acceptance criteria

- CA-01: Given the final-submission configuration, when a client requests any path over plain HTTP, then the server does not serve the content (connection refused or redirect to HTTPS) and no API response is returned over HTTP.
- CA-02: Given an HTTPS response, then it carries `Strict-Transport-Security`; given a plain-HTTP development run, then that header is absent.
- CA-03: Given `DB_TRUST_SERVER_CERTIFICATE=false` and a SQL Server whose certificate does not validate, when the server connects, then the connection fails, `/api/health` answers 503 with `db: "down"`, and no certificate or connection detail reaches the client.
- CA-04: Given `DB_TRUST_SERVER_CERTIFICATE=false` and a certificate that validates, when the server connects, then health answers 200 with `db: "up"`.
- CA-05: Given `DB_TRUST_SERVER_CERTIFICATE` set to any value other than `true` or `false` (for example `False ` or `0`), when the server starts, then startup stops with a message naming the variable.
- CA-06: Given any response, then it includes the headers listed in behavior 3 and no `X-Powered-By`; API responses include `Cache-Control: no-store`.
- CA-07: Given a request whose body exceeds the configured JSON limit, when it reaches the server, then it is rejected with 413 semantics mapped to `VALIDATION_ERROR`, no procedure is called, and the body is not echoed back.
- CA-08: Given a malformed JSON body or an unsupported content type, then the response is the generic `VALIDATION_ERROR` and contains no parser message.
- CA-09: Given a throttled outcome from the sign-in throttle of the sessions-and-login spec, when the sign-in route answers, then it is 429 with `Retry-After` and the code `RATE_LIMITED`, with the same generic message whether or not the account exists (RNF-11).
- CA-10: Given more API requests than the generic maximum from one client address within the window, then further requests from that address answer 429 `RATE_LIMITED`, and requests from a different address are not limited.
- CA-11: Given a forged `X-Forwarded-For` header from a client that is not a configured trusted proxy, when it sends repeated requests, then the limiter counts the connection address, not the forged value (RNF-03).
- CA-12: Given a subject that exceeds the booking request limit, when it posts another booking, then the answer is 429, no appointment is created, and after the window a valid booking succeeds; given two simultaneous bookings for the same slot below the limit, then exactly one succeeds as before (`SLOT_TAKEN`, RNF-05).
- CA-13: Given a staff route called from outside the hospital network, then the network check answers `OUTSIDE_HOSPITAL_NETWORK` before the limiter, the body parser, or any session lookup, and neither TLS nor a limit changes that result (D-41; RNF-03).
- CA-14: Given a stored procedure raising an unmapped SQL error, a pool timeout, or an unexpected exception, then the response contains only the code and message of `ERROR_TABLE` (500 or 503); the body contains no SQL text, object name, stack trace, server name, or login name.
- CA-15: Given a request for an unknown `/api` path, then it answers JSON `NOT_FOUND` and not the static application or an HTML error page.
- CA-16: Given a log file or console output from a failed sign-in, a failed database connection, and a rejected oversized body, then none contains a password, token, hash, or connection string.
- CA-17: Given a request that stays open past the request timeout, then the server closes it and releases its resources.

## Technical plan and tasks

Stack (D-85): Node.js, TypeScript, Express, and `mssql`. Existing objects: `app/server/index.ts` (header middleware, `express.json()`, health, final error handler, timeouts, `checkPrivileges`), `app/server/config.ts` (`DB_TRUST_SERVER_CERTIFICATE` read as `!== 'false'`), `app/server/db.ts` (`encrypt: true`, `trustServerCertificate` from config), `app/server/errors.ts` (`ERROR_TABLE`, `toApiError`), and `app/server/network.ts`. The database objects `espanol/DB/001`–`007` need no change in this spec. `app/` and `espanol/DB/` are not edited by this spec's authoring; the tasks below are planned work.

Planned tasks (names are proposals):

1. TLS: terminate HTTPS with Node's `https` server or with a reverse proxy in front of Node (open, OQ-1); add `TLS_CERT_FILE` and `TLS_KEY_FILE` (paths, never contents) or the proxy configuration; plain HTTP redirect or no listener; extend `config.ts` and `.env.example` with placeholders only.
2. Strict boolean parser for `DB_TRUST_SERVER_CERTIFICATE` in `config.ts`, like `parseUseMocks`; optional `DB_CA_FILE` to trust the presenter's self-signed certificate explicitly instead of disabling validation (option, OQ-2); a startup message that states whether validation is on.
3. Header middleware extended in `index.ts` or a new `app/server/security.ts`; either a maintained headers library or hand-written code (owner's choice, OQ-6).
4. `express.json({ limit })` and a limit for URL-encoded bodies; keep the existing mappings of `entity.too.large` and parse failures.
5. Rate-limit middleware `app/server/rateLimit.ts` with an in-memory store, applied to `POST /api/appointments` and as the generic per-address limiter (the sign-in route returns the SPEC-009 throttle outcome as 429 `RATE_LIMITED`); reuse the client-address function of `network.ts`; limits from environment variables with documented defaults once decided.
6. Error policy: keep `toApiError`; add a `429` entry such as `RATE_LIMITED` to `ERROR_TABLE` and to the shared contract; add tests that feed unmapped errors and assert the body.
7. Tests in the existing server test setup: one per criterion CA-01 to CA-17 that can run without a real certificate; CA-03 and CA-04 are verified manually against a real SQL Server and recorded in the verification section.
8. Documentation: a "Final-submission configuration" section in the server README; no secrets, no certificates, and no `.env` in the repository (SPEC-020).

No schema change is needed. Rate-limit rejections are counted in memory and, unless the owner decides otherwise (OQ-5), are not written to the audit logs, because inserting events through system operations is a proposal (RN-17).

Open questions for the owner (none is decided here):

- OQ-1: TLS termination, Node `https` or a reverse proxy; the production network design stays with P-10.
- OQ-2: Whether the final demonstration validates the presenter's self-signed SQL Server certificate (with a trusted CA file) or keeps trusting it as documented; the default for the demo stays `true`.
- OQ-3: The JSON body limit.
- OQ-4: Generic and booking rate-limit windows and maximums (sign-in throttling and lockout are SPEC-009's open question; RNF-11; P-10).
- OQ-5: Whether rate-limit rejections are audited.
- OQ-6: Headers library or hand-written code, and the exact Content-Security-Policy.

## Verification and result

Pending. When implemented, record each criterion with its evidence (automated test, manual check against a real certificate, or header capture), distinguish what ran against the real server from what was simulated, and note any deviation. The spec stays "draft" until the owner agrees the open questions; do not mark it verified while any criterion is unmet.
