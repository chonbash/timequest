# 14 — Deployment & Operations Feasibility

**Workstream:** K — Deployment
**Status:** DESK RESEARCH COMPLETE / NAS PoCs BLOCKED
**Date:** 2026-11-30
**Researcher role:** Deployment Researcher
**Evidence range:** EVD-1000…EVD-1049 (this report uses EVD-1000…EVD-1004 plus environment recon)

**Constraint from the brief:** the Synology / Docker Compose / Nginx infrastructure is an available
resource, not a mandatory architecture. This report therefore evaluates *whether it suffices*, not
*how to use it*.

**Unknowns that gate this workstream:** NAS model, DSM version, CPU/RAM, Docker support, storage
(`OQ-009`); external server provider/OS/TLS/SSH (`OQ-010`); router, CGNAT, IPv6 (`OQ-011`, `OQ-012`);
budget (`OQ-023`).

---

## 1. Verdict

| Question | Status | Answer |
|---|---|---|
| Can the control plane run on the Synology in Docker Compose? | `CONDITIONAL` | Plausibly yes for a small family workload (a few users, a few devices, low write rate). Gated on `OQ-009`: an ARM/low-RAM DS model may not run a relational DB plus an LLM comfortably. No PoC was possible. |
| Is a cloud dependency required? | `CONDITIONAL` | No for the control plane. **Yes** for iOS push: APNs is the only way to wake an app reliably, and it requires an Apple Developer account. Without push, policy application is child-app-launch-bound anyway (see 05), so the loss is smaller than it looks. |
| Can remote access work without exposing the NAS? | `DOCUMENTED` (pattern) | Yes — outbound tunnel (WireGuard/Tailscale-class) or a reverse proxy on the external Nginx. Outbound-only avoids port-forwarding and CGNAT. |
| Are backups and restore feasible? | `READY` | A compose-based stack can be dumped to a single archive; DEP-POC-002 is runnable locally without the NAS. |
| Is a single home node acceptable? | `CONDITIONAL` | For a family, yes with caveats: power loss, disk failure, ISP outage and household moves all stop enforcement. The device-side lease bounds the damage (that is exactly what TIME-POC-005 models). |
| Is local LLM on the NAS feasible? | `UNKNOWN` | Hardware unknown; DEP-POC-003 blocked. Assume external API for MVP. |
| Are operating costs bounded? | `CONDITIONAL` | Dominated by fixed costs: Apple Developer Program ($99/yr, verified), domain/TLS, optional LLM usage. Hardware is sunk. No per-device fees. |

---

## 2. Simplest viable shapes (compared, not chosen)

| Shape | What it is | Pros | Cons | When it is enough |
|---|---|---|---|---|
| S1 — single compose stack on the NAS | one app container + one DB container + reverse proxy | one host, one backup, one upgrade path | single point of failure; NAS sleeps; DSM updates | MVP for one family |
| S2 — control plane on the external Nginx host, data on NAS | app on VPS, DB/backups at home over tunnel | survives home outage; stable TLS/uptime | two trust domains, tunnel dependency, cost | if remote reliability matters |
| S3 — serverless/managed DB | hosted app + managed Postgres | least maintenance | recurring cost, data leaves home | if the owner dislikes ops |

Anti-recommendation for Phase 0: microservices, Kubernetes, a message broker, or multiple databases.
There is no requirement in this study that needs them, and each adds a failure mode a household must
debug at night.

**Storage choice** (deliberately not decided here): the workload is a small append-only ledger plus a
handful of tables. A single relational database is sufficient; the SQLite-vs-Postgres question depends
on concurrent writers and backup mechanics, and belongs in an ADR after the MVP scope is fixed.

---

## 3. Access, secrets, backup, monitoring

| Concern | Feasible approach | Constraint |
|---|---|---|
| Remote access | Outbound tunnel to the NAS; external Nginx terminates TLS and proxies | No raw port-forward of DSM or the app; CGNAT makes inbound impossible anyway |
| Authentication | Parent: password + second factor/passkey. Devices: per-device keys, revocable | Device keys must live in the platform keystore, not a config file |
| Secrets | `.env.example` in repo, real values only on the host; Docker secrets or file permissions 600 | `REQ-084`; rotation path for device keys and LLM tokens |
| Backup | Nightly logical dump + config archive, encrypted, copied offsite; retention 7/30/90 | A backup that has never been restored is not a backup (DEP-POC-002) |
| Monitoring | Container healthchecks, uptime probe from outside, alert to parent on: policy delivery failure, lease without check-in, disk >80% | Must not collect child content (`REQ-083`) |
| Updates | Pinned image tags, staged upgrade, rollback to previous tag, DB migration reversible | Family-operated: an upgrade must never require a developer at 22:00 |
| Push | APNs for iOS (needs Apple Developer + a key), web push/websocket for the parent UI | FCM not needed unless an Android app exists; e-mail as fallback |

---

## 4. Cost model (order of magnitude, explicit assumptions)

| Item | Assumption | Annual |
|---|---|---|
| Apple Developer Program | required for any iOS distribution/entitlement | $99 (verified price, EVD-1003) |
| Domain + TLS | TLS via Let's Encrypt | ~$10–20 |
| LLM API | a few cents/child/month at MVP volume (§12) | <$20 |
| Electricity / NAS | sunk hardware, ~10–20 W | ~$20–40 |
| External VPS (only if S2) | smallest instance | $50–120 |
| **Total (S1)** | | **≈ $130–180/yr** |
| **Total (S2)** | | **≈ $180–300/yr** |

Excluded: the owner's time, which the study treats as the dominant real cost (see 16).

---

## 5. Failure behaviour (operationally)

| Failure | Expected behaviour | Requirement |
|---|---|---|
| NAS off / power cut | Devices keep the last bounded lease; no new time; parent notified on recovery | REQ-023/024 |
| ISP outage | Same as above; remote parent actions queue | REQ-022 |
| Disk full | Ledger writes fail closed; no silent credit loss; alert | REQ-083 |
| Bad upgrade | Roll back tag + restore dump; documented runbook | REQ-085 |
| Certificate expiry | Health probe alerts before expiry | REQ-086 |
| Compromised NAS | Revoke all device credentials, rotate keys, restore from clean backup | REQ-076 |

---

## 6. PoC status

| ID | Status | Precondition |
|---|---|---|
| DEP-POC-001 | BLOCKED | NAS model/DSM/Docker details (`OQ-009`); needs owner access |
| DEP-POC-002 | READY | Runs locally with Docker: deploy stack, seed ledger, dump, destroy, restore, verify balance equality |
| DEP-POC-003 | BLOCKED | NAS CPU/RAM/GPU unknown; local model quality target undefined |

---

## 7. Implications for build / buy / integrate

1. The existing infrastructure is **sufficient for an MVP** if the NAS has ≥2 GB free RAM and the app is
   a single container. That is a cheap assumption to test, and it is the owner's first unblocking action.
2. **Do not make the cloud mandatory.** Every mandatory cloud dependency becomes a monthly cost and a
   privacy question, and the product's value does not require one.
3. **Push is the only genuinely cloud-bound piece** on iOS, and the iOS design does not depend on it for
   correctness — only for latency.
4. **Operational simplicity is a security feature** in a household: fewer moving parts means the
   parent can actually restore it.
