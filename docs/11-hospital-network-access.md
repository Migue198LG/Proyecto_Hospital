# Hospital network access

Status: research note, 2026-10-21; note on D-122 added 2026-11-30. Not a decision: it informs D-41 and the open question P-10; no provider, stack, database host, or infrastructure is chosen.

This note studies how the rule that protected staff functions work only on site, inside the hospital network, could be enforced, and what each option assumes and costs. Product names are examples taken from official documentation, never selections. A number in brackets, such as [3], points to the Sources table; statements without one are this note's own analysis. Nothing described here is implemented, and the recommendations are proposals.

## Requirement recap

| Element | Status | Basis |
| --- | --- | --- |
| Receptionist, cashier, and administrator access, and the doctor's clinical consultation functions (patient and clinical data, medical record, consultation recording, prescriptions), work only while the user is physically connected within the hospital network | Confirmed | D-03/D-09, refined by D-41; RNF-03; RN-21 |
| Those functions are not reachable from outside through remote access, remote desktop, or a remote-access VPN; a VPN is not proof of physical presence | Confirmed | D-41 |
| Patient-facing functions stay reachable from the Internet with authentication and authorization | Confirmed | D-41 |
| Authentication and role-based authorization are enforced on the server for every page and API request; network position never grants a permission by itself | Confirmed | RNF-04; RN-21; D-41 |
| An IP allow-list, when used, holds the hospital network's own addresses, never a shared remote-VPN address pool | Confirmed | D-41 |
| Production design, provider, topology, stack, database host, the network policy for the doctor's non-clinical functions (schedule, profile, cancellation requests; resolved by D-122, 2026-11-30: on site only), and behavior when the connection is lost | Open | P-10 |

RNF-03, RNF-11, and RN-21 were aligned with D-41 in their owner documents on 2026-10-21; this note does not define or change them.

## Why a VPN is not proof of presence

A remote-access VPN exists to extend a private network to people who are somewhere else. Microsoft describes Azure's point-to-site connection as one that "lets you connect to your virtual network from a remote location, such as from a conference or from home" [17]; AWS Client VPN lets users "access your resources from any location" [22]; NIST SP 800-46 Rev. 2 covers remote access technologies used "to perform work from external locations" [2]. Once connected, the remote device holds an address inside the private network, so a check that only asks "does the request come from a hospital address?" admits it. NIST SP 800-207 states that zero trust grants no implicit trust "based solely on their physical or network location" [1]. Network position is therefore one more condition on top of authentication and authorization, never a replacement for them, and the design must make sure that the addresses it accepts can only be held by devices that are on site.

### Pitfalls to design against

| Pitfall | Why it defeats an on-site check | Design response |
| --- | --- | --- |
| The hospital's own remote-access VPN or remote-desktop service | Full-tunnel VPN clients and remote-desktop sessions to an on-site computer leave through the hospital's public address and can sit on internal subnets, so they look on site | Do not let any remote-access VPN pool route to the staff application; give such a pool its own subnet, deny it at the firewall and in the server-side check, and make it leave through a different public address; do not allow remote desktop from outside into staff workstations |
| Guest or patient Wi-Fi sharing the egress address | For a hosted application, every guest device appears to come from the hospital | Separate the staff segment (VLAN, staff SSID) from guest Wi-Fi and send guest traffic through a different public address or line; never allow-list an address that guest traffic uses |
| Staff Wi-Fi reachable outside the walls | Radio coverage can extend to parking areas or neighboring buildings | Staff Wi-Fi uses per-user or per-device authentication (IEEE 802.1X [29]) and coverage is checked on site; the hospital decides whether its grounds count as on site |
| Spoofable forwarding headers | A client can send its own `X-Forwarded-For`; if the server can be reached directly, "no part" of that list is trustworthy [3]; RFC 7239 says `Forwarded` "cannot be relied upon to be correct" [4] | Use the TCP peer address unless it is a configured trusted proxy, then take the rightmost entry not added by a trusted proxy (trusted-proxy list or hop count) [3][5][6]; block direct access to the origin so the proxy cannot be bypassed [10] |
| NAT and shared or changing ISP addresses | Carrier-grade NAT shares one public IPv4 address "among several subscribers" [7]; a dynamic address can change and later belong to someone else | Allow-list only static addresses assigned exclusively to the hospital, confirmed by the ISP; re-verify after any ISP change or failover; never list a carrier, cloud, or VPN-provider range |
| IPv6 | A dual-stack client may arrive over IPv6 when only the IPv4 egress is listed; hosts generate temporary randomized addresses that change over time [8] | List the hospital's IPv6 prefix, never individual host addresses, or publish the staff entry point on IPv4 only; some services keep IPv4 and IPv6 entries in separate sets [13] |
| DNS and certificate exposure | DNS records are public [10], and publicly trusted TLS certificates are recorded in public append-only Certificate Transparency logs [9], so a staff host name is discoverable | Treat hiding as no control; prefer internal-only DNS for an internal staff name, and rely on the network and server checks |
| Direct database exposure | A publicly reachable SQL Server bypasses every application control | The database accepts connections only from the application servers on private addresses and is never published to the Internet; on a managed service, disabling public network access leaves only private endpoints [32] |
| Alternate entry points | Management sites, private endpoints, or health probes may skip a rule: Azure keeps separate rules for the main site and the advanced tools site, and private-endpoint traffic is not subject to access restrictions [11] | Inventory every entry point and apply deny-by-default to each |

## Options compared

| Option | How "on site only" is enforced | Main assumptions | Main trade-offs | Indicative cost |
| --- | --- | --- | --- | --- |
| A. On-premises, LAN-only staff application | The staff application has internal addresses only; firewall and VLAN rules admit only staff segments | The hospital hosts and operates servers; staff and guest segments are separated | Strongest reachability guarantee; the hospital carries operations, backups, patching, and availability; the patient portal needs its own public exposure | Hardware, power, and staff time, not quantified; open-source firewalls have no license fee [27][28] |
| B. Hosted application with a hospital egress allow-list | An edge rule and a server-side check admit only the hospital's static public addresses | Static addresses used only by the hospital's staff segment; remote-access and guest traffic leave through other addresses; the proxy chain is known | Quick to add; depends on addresses the ISP controls; the origin must not be reachable around the edge | Edge rules are often included in the platform [12][16]; the static ISP address cost is unknown |
| C. Site-to-site VPN to a private cloud network | The staff application listens only on private addresses reachable through the tunnel from the hospital gateway | The hospital has an IPsec-capable gateway; no remote-access VPN has a route to the staff application | No public staff endpoint; one more gateway and tunnel to operate and pay for | Per-hour gateway or tunnel charges (see Costs) |
| D. Split exposure with per-route enforcement | A public patient entry point and a private staff entry point; the same backend checks network position on every protected route and API | The route classification is complete and kept current | Required by A–C whenever one backend serves both audiences; a misclassified route leaks a function | Design and test effort |

### Option A: on-premises, LAN-only staff application

The staff application and the database run on hospital servers with internal addresses; there is no public DNS name, port forwarding, or NAT rule toward them. The firewall lets the staff VLANs (reception, cash desk, administration, consulting rooms) reach the staff application and denies guest Wi-Fi, any remote-access VPN pool, and other segments. IEEE 802.1X port-based network access control [29] can restrict wired ports and staff Wi-Fi to authenticated users or devices, so plugging a device into a waiting-room socket does not place it on the staff segment. The application still checks the source address against the configured staff subnets and trusts forwarding headers only from the internal reverse proxy. If the patient portal shares the backend, it is published through a separate reverse proxy that exposes patient routes only (option D).

To configure and verify at the hospital: the VLAN and addressing plan, firewall rules and their default deny, the absence of port forwarding, isolation or absence of remote-access VPN and remote desktop, guest isolation, the database on a server segment reachable only from the application servers, backups, and power and physical protection of the servers.

### Option B: hosted application with a hospital egress allow-list

The application runs on a hosting platform, and staff routes accept only requests whose real source is one of the hospital's static public addresses. Typical edge controls, given as examples only: Azure App Service access restrictions accept IPv4 and IPv6 allow and deny rules, deny unmatched traffic once a rule exists, and keep a separate rule set for the advanced tools site [11]; AWS security groups act as a virtual firewall at no additional charge [12], and AWS WAF IP sets hold IPv4 or IPv6 CIDR ranges [13]; Google Cloud Armor supports IPv4 and IPv6 allowlist and denylist rules with a default rule whose action is deny unless changed [15]; Cloudflare IP Access rules are available on all plans, and Cloudflare recommends custom rules with IP lists instead [16].

The edge rule is not enough on its own, because an edge can be bypassed or misconfigured. The server repeats the check on every protected request with the same configured list, deriving the client address as described in the pitfalls table. An edge rule that matches on a forwarded header inherits that header's weakness: AWS warns that "attackers might alter the contents of the header" [14], so matching on the connection's own source address is preferable. The origin accepts traffic only from its edge [10].

To configure and verify at the hospital: the ISP confirms in writing that the addresses are static and exclusive to the hospital (no carrier-grade NAT); guest Wi-Fi and any remote-access VPN leave through other addresses; backup lines and their addresses are known; there is a procedure to update the list when an address changes. If any remote-access VPN leaves through a listed address, this option is invalid until that is corrected.

### Option C: site-to-site VPN to a private cloud network

A site-to-site IPsec tunnel joins the hospital gateway to a private cloud network, and the staff application listens only on private addresses there (internal load balancer or private endpoint), with no public staff endpoint. Examples: Azure VPN Gateway site-to-site connections [17]; AWS Site-to-Site VPN, where each connection includes two tunnels [20]; Google Cloud HA VPN, which supports only site-to-site connectivity and "does not support client-to-gateway scenarios" [23]; or a self-managed gateway with strongSwan [26] or WireGuard [25], for example on pfSense [27] or OPNsense [28]. When the tunnel carries the hospital's internal addresses without NAT, the server-side check can list the staff subnets themselves, which excludes guest Wi-Fi even if it shares the hospital's public address.

#### Remote-access products that are not acceptable

The same vendors offer remote-access products: Azure point-to-site [17], AWS Client VPN [22], mesh or overlay networks that connect devices "across different networks" [30], and zero-trust access services that authenticate each user by identity and context [31]. They are built to work wherever the user is, so none of them may route to, or be allow-listed for, protected functions under D-41. Whether hospital IT needs any off-site path to administer servers is a separate production question (P-10); if one exists, it must have no route to protected functions and its addresses must be excluded from every allow-list.

### Option D: split exposure with per-route enforcement

One backend publishes two entry points: a public host name for the patient portal and patient APIs, and a private or allow-listed host name for staff functions. A route classification in configuration marks every page and API as patient, protected, or system, and unclassified routes are denied by default. The network check runs on every protected request, including direct API calls, consultation autosave requests (D-30), downloads, and background requests, not only when pages load; RNF-03 already requires rejecting direct API requests. Because the check repeats on every request, a session opened on site stops working for protected functions as soon as its requests arrive from outside, for example after a laptop switches to a phone hotspot. The shared sign-in of RF-01 needs one design point: RNF-11 currently reports missing network access after the credential is verified, which would let an outsider test staff passwords; because staff identifiers and patient e-mails have different formats, the server could reject a staff identifier coming from outside before any account lookup without revealing whether the account exists. That choice is recorded as open in P-10. Since D-122 (2026-11-30) the doctor's schedule, profile, and cancellation requests are on site only, like the clinical functions.

## Academic demonstration approach

Status: Proposed. This is a classroom demonstration of hospital-network-only enforcement, not a production design, and it still depends on the stack and hosting choice (P-10).

1. Stand-in network: the lab network, or a dedicated router in the classroom, plays the hospital network. On the demonstration day, record its private subnet (application on the LAN) or its public egress address (hosted application). If the lab's public address is shared by the whole campus, everyone on campus counts as on site in the demonstration; say so when presenting.
2. Configuration, never hard-coded: an allow-list of CIDR entries (for example, `192.168.50.0/24` for the lab LAN, or the measured public address as `/32`); a trusted-proxy setting that lists only the platform's proxy addresses or hop count, as the ASP.NET Core [5] and Express [6] documentation describe; and the route classification of option D.
3. Server-side middleware for every protected page and API, in this order: derive the client address (the TCP peer unless it is a trusted proxy, otherwise the rightmost untrusted forwarded entry); reject an address outside the list with HTTP 403 and the Spanish message "Disponible solo desde la red del hospital", reading no staff or clinical data; then authenticate; then authorize by role. Patient routes skip the network check but keep authentication and authorization.
4. Hosted variant: an optional edge rule with the same list shows defense in depth. LAN-only variant (no hosting cost): the patient portal cannot be shown from the Internet, so the rejection is demonstrated from a second subnet if the router supports one, or by changing the configured list.
5. Test script, recorded as text (network, account, request, response code):

| Case | Network | Account | Request | Expected |
| --- | --- | --- | --- | --- |
| On-site staff | Lab network | Receptionist | Reception page and its API | Allowed |
| Off-site staff | Phone hotspot (mobile data) | Receptionist | Same page | Rejected with "Disponible solo desde la red del hospital" |
| Off-site direct API call | Phone hotspot | Cashier | A sales API called directly | HTTP 403, no data |
| Forged header | Phone hotspot | Doctor | Clinical API with `X-Forwarded-For` set to the lab address | Rejected |
| Patient portal | Phone hotspot | Patient | Patient appointments | Allowed |
| Network grants nothing | Lab network | Patient | A staff API | Rejected by role authorization |
| Session moves off site | Lab, then hotspot | Doctor | Next autosave after switching networks | Rejected; the consultation shows a failed save (D-30) |

6. Limits: the demonstration shows that the server-side check works in one setting. It does not prove a hospital's topology, isolation of remote-access VPNs, IPv6 handling, or the stability of ISP addresses.

## Production design (undecided)

Status: Open (P-10). A real hospital would need to decide and verify at least the following; this note chooses none of them.

1. Where the staff application and the SQL Server database run (option A, B, or C) and how the patient portal is exposed (option D).
2. Which segments count as the hospital network (wired staff VLANs, staff Wi-Fi, consulting rooms) and which are excluded (guest Wi-Fi, remote-access pools, remote-desktop gateways, partner links).
3. Whether the hospital has static IPv4 addresses and an IPv6 prefix exclusive to it, how many lines and failover addresses exist, and whether guest traffic shares them.
4. Whether any remote-access VPN or remote desktop exists today, and how it is kept away from protected functions.
5. Which proxies, load balancers, or CDN sit in front of the application, which of them are trusted, and how direct access to the origin and the database is blocked.
6. The IPv6 policy for the staff entry point, and internal versus public DNS for the staff host name.
7. The network policy for the doctor's schedule, profile, and cancellation requests (*resolved by D-122, 2026-11-30: on site only*).
8. Behavior when a device leaves the hospital network during an operation: autosave fails visibly and closure stays blocked (D-30); session timeout and logout rules are still open.
9. Whether rejected off-site attempts on protected routes are recorded in the audit log, and with what data.
10. Verification: an external test from outside networks before go-live and after every network change, a periodic review of the allow-list, and an inventory of every entry point.
11. Applicable Mexican health-information and personal-data regulations; this note did not research them.

## Costs

Figures come from official pages or the official price API on 2026-10-21, are retail list prices in USD unless stated, exclude taxes, discounts, and data transfer, and can change. Monthly figures are derived as hourly price times 730 hours, the convention Azure's pricing page states [18].

| Item | Official figure | Caveats | Source |
| --- | --- | --- | --- |
| Azure VPN Gateway, VpnGw1AZ | USD 0.21 per gateway-hour in Mexico Central, East US, and South Central US (about USD 153 per month, derived); the API's non-USD reference price is MXN 3.7495 per hour | Site-to-site tunnels 1–10 are included; additional connections are metered at USD 0.015 per hour; egress to the hospital is billed at Internet data-transfer rates [17]; Microsoft says the non-zone-redundant VpnGw1–5 "should not be used to create new VPN gateways" [17] | [18][19] |
| Azure VPN Gateway, Basic | USD 0.036 per gateway-hour (same regions) | 100 Mbps, no BGP, no zone redundancy [17] | [19] |
| AWS Site-to-Site VPN | USD 0.05 per connection-hour for a 1.25 Gbps connection in US East (Ohio) (about USD 36.50 per month, derived); each connection includes two tunnels [20] | Other regions may differ; data transfer out is billed at EC2 rates | [21] |
| Google Cloud HA VPN | USD 0.05 per tunnel-hour with the page's default location (Iowa, us-central1); the 99.99% availability configuration needs two tunnels (about USD 73 per month, derived) | The Mexico (northamerica-south1) price was not readable in the fetched page; egress to a non-Google gateway is billed at Internet data-transfer rates; an unused external IP is charged | [24] |
| Self-managed gateway software | No license fee: WireGuard kernel components GPLv2 [25]; strongSwan GPLv2 with commercial licenses available [26]; pfSense, described as "a free open source customized distribution of FreeBSD", repository under Apache 2.0 [27]; OPNsense core under the BSD 2-Clause license [28] | Hardware, cloud VMs, support, and staff time are not included and were not priced | [25]–[28] |
| Edge allow-list features | AWS security groups: "no additional charge" [12]; Cloudflare IP Access rules available on Free, Pro, Business, and Enterprise plans [16] | Azure access restrictions and Google Cloud Armor pricing were not checked | [12][16] |
| Static ISP address | Unknown | ISP-specific; the hospital must request a quote, including a separate address for guest traffic if needed | — |

## Sources

All sources were checked on 2026-10-21. Vendor pages are cited only for what they say about their own products.

| # | Title | Publisher | URL | Checked | Supports |
| --- | --- | --- | --- | --- | --- |
| 1 | SP 800-207, Zero Trust Architecture | NIST | https://csrc.nist.gov/pubs/sp/800/207/final | 2026-10-21 | No implicit trust from physical or network location |
| 2 | SP 800-46 Rev. 2, Guide to Enterprise Telework, Remote Access, and BYOD Security | NIST | https://csrc.nist.gov/pubs/sp/800/46/r2/final | 2026-10-21 | Remote access serves work from external locations |
| 3 | X-Forwarded-For | MDN Web Docs (Mozilla) | https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/X-Forwarded-For | 2026-10-21 | Header spoofing; trusted proxy count or list; rightmost selection |
| 4 | RFC 7239, Forwarded HTTP Extension | IETF | https://www.rfc-editor.org/rfc/rfc7239.html | 2026-10-21 | `Forwarded` cannot be relied upon |
| 5 | Configure ASP.NET Core to work with proxy servers and load balancers | Microsoft Learn | https://learn.microsoft.com/en-us/aspnet/core/host-and-deploy/proxy-load-balancer | 2026-10-21 | Known proxies and networks; default trust of loopback only; ForwardLimit |
| 6 | Express behind proxies | Express (OpenJS Foundation) | https://expressjs.com/en/guide/behind-proxies.html | 2026-10-21 | `trust proxy` by address, subnet, or hop count |
| 7 | RFC 6888, Common Requirements for Carrier-Grade NATs | IETF | https://www.rfc-editor.org/rfc/rfc6888.html | 2026-10-21 | One IPv4 address shared among subscribers |
| 8 | RFC 8981, Temporary Address Extensions for SLAAC in IPv6 | IETF | https://www.rfc-editor.org/rfc/rfc8981.html | 2026-10-21 | Temporary IPv6 addresses change over time |
| 9 | How CT works | Certificate Transparency project | https://certificate.transparency.dev/howctworks/ | 2026-10-21 | Certificates are logged in public append-only logs |
| 10 | Protect your origin server | Cloudflare | https://developers.cloudflare.com/fundamentals/security/protect-your-origin-server/ | 2026-10-21 | DNS records are public; origin protection |
| 11 | App Service access restrictions | Microsoft Learn | https://learn.microsoft.com/en-us/azure/app-service/overview-access-restrictions | 2026-10-21 | IPv4/IPv6 rules, unmatched rule, scm site, private-endpoint exception |
| 12 | Control traffic to your AWS resources using security groups | AWS | https://docs.aws.amazon.com/vpc/latest/userguide/vpc-security-groups.html | 2026-10-21 | Virtual firewall; no additional charge |
| 13 | Creating and managing an IP set in AWS WAF | AWS | https://docs.aws.amazon.com/waf/latest/developerguide/waf-ip-set-managing.html | 2026-10-21 | IPv4 and IPv6 CIDR; IP version chosen per set |
| 14 | Using forwarded IP addresses in AWS WAF | AWS | https://docs.aws.amazon.com/waf/latest/developerguide/waf-rule-statement-forwarded-ip-address.html | 2026-10-21 | Attackers may alter forwarded headers |
| 15 | Security policy overview (Cloud Armor) | Google Cloud | https://docs.cloud.google.com/armor/docs/security-policy-overview | 2026-10-21 | IPv4/IPv6 allowlists and denylists; default rule (page updated 2026-10-14) |
| 16 | IP Access rules | Cloudflare | https://developers.cloudflare.com/waf/tools/ip-access-rules/ | 2026-10-21 | Plans; custom rules recommended |
| 17 | About Azure VPN Gateway | Microsoft Learn | https://learn.microsoft.com/en-us/azure/vpn-gateway/vpn-gateway-about-vpngateways | 2026-10-21 | Site-to-site vs. point-to-site; SKUs; billing components |
| 18 | VPN Gateway pricing | Microsoft Azure | https://azure.microsoft.com/en-us/pricing/details/vpn-gateway/ | 2026-10-21 | Tunnel inclusion, 730-hour month, estimates only; price cells did not render in the fetch (uncertain), so figures come from [19] |
| 19 | Azure Retail Prices REST API, queried for VPN Gateway | Microsoft | https://learn.microsoft.com/en-us/rest/api/cost-management/retail-prices/azure-retail-prices | 2026-10-21 | Retail hourly prices by region; non-USD prices for reference only |
| 20 | What is AWS Site-to-Site VPN? | AWS | https://docs.aws.amazon.com/vpn/latest/s2svpn/VPC_VPN.html | 2026-10-21 | Two tunnels per connection; billed per connection-hour |
| 21 | AWS VPN pricing | AWS | https://aws.amazon.com/vpn/pricing/ | 2026-10-21 | USD 0.05 per hour, US East (Ohio) |
| 22 | What is AWS Client VPN? | AWS | https://docs.aws.amazon.com/vpn/latest/clientvpn-admin/what-is.html | 2026-10-21 | Remote access from any location |
| 23 | Cloud VPN overview | Google Cloud | https://docs.cloud.google.com/network-connectivity/docs/vpn/concepts/overview | 2026-10-21 | Site-to-site only; HA VPN SLA (page updated 2026-10-13) |
| 24 | Cloud VPN pricing | Google Cloud | https://cloud.google.com/vpn/pricing | 2026-10-21 | USD 0.05 per tunnel-hour (us-central1); Mexico price not read (uncertain) |
| 25 | WireGuard | WireGuard project | https://www.wireguard.com/ | 2026-10-21 | GPLv2 kernel components; cross-platform |
| 26 | strongSwan | strongSwan project | https://www.strongswan.org/ | 2026-10-21 | IPsec/IKE implementation; GPLv2 |
| 27 | pfSense documentation and repository license | Netgate | https://docs.netgate.com/pfsense/en/latest/general/index.html; https://github.com/pfsense/pfsense/blob/master/LICENSE | 2026-10-21 | Free open-source firewall; Apache 2.0 repository license; Netgate notes bundled components carry several licenses |
| 28 | OPNsense introduction and core license | OPNsense project | https://docs.opnsense.org/intro.html; https://github.com/opnsense/core/blob/master/LICENSE | 2026-10-21 | Open-source firewall with IPsec and OpenVPN; BSD 2-Clause |
| 29 | IEEE 802.1X-2020, Port-Based Network Access Control | IEEE | https://standards.ieee.org/ieee/802.1X/7345/ | 2026-10-21 | Restricting LAN ports to authenticated devices |
| 30 | What is Tailscale? | Tailscale (secondary, vendor) | https://tailscale.com/kb/1151/what-is-tailscale | 2026-10-21 | Example of a mesh network across different networks |
| 31 | Cloudflare One | Cloudflare (secondary, vendor) | https://developers.cloudflare.com/cloudflare-one/ | 2026-10-21 | Example of zero-trust access by identity and context |
| 32 | Connectivity settings, Azure SQL Database | Microsoft Learn | https://learn.microsoft.com/en-us/azure/azure-sql/database/connectivity-settings | 2026-10-21 | Public network access disabled leaves only private endpoints |

## What this note does not decide

This note chooses no provider, VPN or firewall product, hosting model, stack, database host, ISP, or production topology; those stay open in P-10. It does not answer the behavior on connection loss (P-10), and the network policy for the doctor's non-clinical functions was decided later by D-122; does not change the wording of RNF-03, RNF-11, or RN-21, and does not claim that any control exists or has been tested.
