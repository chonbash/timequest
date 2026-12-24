# 01 — Project Context

**Status:** DRAFT
**Date:** 2026-11-30
**Rule:** This document contains only facts supplied by the owner or observed in the repository.
Anything inferred is marked `ASM-###` and must be validated.

## 1. Problem statement

Children exceed a reasonable amount of entertainment screen time (YouTube, TikTok, social media,
computer games), which distracts them from education. Existing parental controls can restrict
individual devices, but the owner wants to investigate a single system for managing entertainment
time with an educational motivation loop.

The product concept is a hypothesis, not a committed design:

1. Each child has a base daily entertainment allowance.
2. Additional time can be earned by completing age/level-appropriate educational work.
3. Entertainment time is a single balance owned by the child, not by a device.
4. When the balance is exhausted, entertainment is restricted.
5. After a successful educational block, extra time is credited.
6. The child activates the extra time on a chosen device.
7. When the allowed time ends, the restriction is restored automatically.

## 2. Users

| Person | Age | Role | Notes |
|---|---:|---|---|
| Ребёнок 1 | 15 | Child | Device fleet: iPhone, Windows, MacBook, Smart TV, console |
| Ребёнок 2 | 12 | Child | Device fleet: iPhone, Windows, Smart TV, console |
| Родитель | — | Parent / Administrator | Single parent/administrator named in the brief; other caregivers not specified |

`ASM-01`: the parent is the only administrator at MVP. Multi-parent support is an open question, not
a requirement.

`ASM-02`: the children live in the same household and use a shared home network, but this is not
confirmed for every device at every time.

`ASM-03`: the children do not have administrator/root rights on their devices by default. This is
unknown and critical; see `OQ-004`, `OQ-005`.

## 3. Declared device fleet

| Platform | Ребёнок 1 | Ребёнок 2 | Exact model / OS | Management state |
|---|---|---|---|---|
| iPhone | Yes | Yes | UNKNOWN | UNKNOWN |
| Windows PC | Yes | Yes | UNKNOWN (edition/version) | UNKNOWN |
| MacBook | Yes | No | UNKNOWN | UNKNOWN |
| Smart TV | Yes | Yes | UNKNOWN (platform/model) | UNKNOWN |
| Gaming console | Yes | Yes | UNKNOWN (platform/generation) | UNKNOWN |

The brief explicitly says the following are unknown at the start:

- exact device models;
- OS versions;
- TV manufacturers/models;
- console manufacturers/models;
- home router model and capabilities;
- current family-account settings;
- whether children have administrative rights;
- regional restrictions of individual services.

This study must not invent these parameters. Platform findings are therefore expressed as
conditional branches, and PoCs that require a specific device are `BLOCKED` until the owner
confirms the device.

## 4. Existing infrastructure

| Resource | Status | Constraints |
|---|---|---|
| Synology NAS | Available | Model, DSM version, CPU/RAM, Docker support, disk capacity: UNKNOWN |
| Docker Compose | Available | Exact Docker/Compose version on NAS: UNKNOWN |
| External server with Nginx | Available | Provider, OS, TLS, public IP, access model: UNKNOWN |
| LLM via OpenAI-compatible API | Available | Provider, model, data-processing terms, budget: UNKNOWN |
| OpenCode | Available | Version/config: UNKNOWN |
| BMAD Method | Installed v6.12.4, module `bmm` | Observed in `_bmad/_config/manifest.yaml` |
| Home network | Available | Router, ISP, IPv4/IPv6, CGNAT, VLAN: UNKNOWN |
| Apple Developer Program | UNKNOWN | No signing identities on research workstation |
| Microsoft family accounts | UNKNOWN | Account type/region: UNKNOWN |
| Console subscriptions/accounts | UNKNOWN | Platform and region: UNKNOWN |

The infrastructure is an available resource, **not** a mandatory architectural constraint. The study
may conclude that a cloud service, a different host, or a bought product is more rational.

## 5. Repository facts (recon 2026-11-30)

- Repository root: `timequest` monorepo.
- Git branch `main`, ahead of `origin/main` by 2 commits; working tree has modifications to
  `AGENTS.md` and `README.md` made before this study.
- Top-level areas exist as empty scaffolds: `apps/{backend,web,ios,macos,windows}`,
  `packages/{contracts,policies,schemas,test-fixtures}`,
  `integrations/{home-assistant,network,smart-tv,consoles}`,
  `infrastructure/{docker,nginx,monitoring}`, `tests/{e2e,integration,resilience,security}`,
  `research/{feasibility,evidence,poc}`.
- `docs/{adr,api,architecture,operations}` exists but contains no research documents.
- `_bmad-output/` is empty except `.gitkeep`.
- BMAD v6.12.4 is installed; `_bmad/` is installer-managed and must not be edited manually.
- Project conventions (from `AGENTS.md`): do not change files outside the task; architecture
  decisions go to `docs/adr/`; BMAD artefacts go to `_bmad-output/`; project documentation is in
  Russian; BMAD agent/document language is English.
- `Makefile` has only placeholder `init/up/down/logs/test/lint/clean` targets; there is no
  implementation to build or test yet.

Implication: there is no existing product code or architecture to preserve. The study can define
constraints freely, but must not create production components.

## 6. Research workstation facts

Observed on 2026-11-30:

| Item | Value |
|---|---|
| OS | macOS 26.5.1 (arm64) |
| Xcode | 26.6 (17F113) |
| Swift | 6.3.3 |
| Node | 26.11.1 |
| pnpm | 12.4.2 |
| Python | 3.9.6 (system); `uv` 0.12.17 |
| Docker | 29.9.3; Compose v5.7.1 |
| Code-signing identities | 0 valid |
| Connected iOS devices | none |
| Simulator runtimes | none listed |
| Windows/TV/console hardware | none attached |
| Internet access | HTTPS to Apple/Microsoft/GitHub documentation works |

These facts constrain only this research environment, not the family's real devices.

## 7. Product hypotheses to test

The following are hypotheses, not requirements:

- H-Product-1: a single balance across devices is meaningful and enforceable.
- H-Product-2: children will accept an earn-to-play loop if it is fair and transparent.
- H-Product-3: additional time can be granted and expired automatically without parent action.
- H-Product-4: the parent is willing to use manual approvals for devices that cannot be automated.
- H-Product-5: education can be verified well enough to avoid rewarding wrong answers.
- H-Product-6: the family's privacy/legal constraints permit the necessary data collection.
- H-Product-7: the existing Synology/Nginx infrastructure is sufficient for MVP operations.
- H-Product-8: a bought product plus a thin educational layer is not sufficient for the core value.

## 8. Explicit assumptions

| ID | Assumption | Validation |
|---|---|---|
| ASM-01 | One parent/administrator at MVP | Owner confirmation |
| ASM-02 | Devices are used primarily at home but not exclusively | Owner confirmation |
| ASM-03 | Children are standard users, not local administrators | OQ-004 / device audit |
| ASM-04 | Parents can physically access each device for initial setup | OQ-003 |
| ASM-05 | Family accounts can be created/used in the applicable region | OQ-006 |
| ASM-06 | The family accepts a visible, explainable control system | Owner confirmation |
| ASM-07 | No covert monitoring is acceptable | Stated in brief; treated as hard constraint |
| ASM-08 | iOS distribution to family devices is legally and technically possible | OQ-007 / PoC IOS-POC-009 |
| ASM-09 | The home network is not behind a restrictive CGNAT that blocks inbound access; a tunnel or relay may be needed | OQ-009 |
| ASM-10 | The household has a stable internet connection but outages are possible | Owner confirmation |

Assumptions must not silently become facts. Any conclusion that depends on an assumption is marked
`CONDITIONAL`.

## 9. Boundaries

### In scope for the product concept

- Entertainment-time accounting and enforcement.
- Educational task delivery, answer checking, and reward crediting.
- Parent administration, override, and reporting.
- Device enrollment and policy distribution.
- Privacy, safety, and security controls.
- Operations on the family's infrastructure.

### Explicitly out of scope for Phase 0

- Choosing the final programming language, database, broker, or cloud.
- Building production apps or deploying them to the family.
- Buying products on the owner's behalf.
- Legal advice.
- Full content filtering of all internet traffic.
- Surveillance of private messages, camera, microphone, or screen.

## 10. Known constraints from the brief

1. Do not assume a custom platform is necessary.
2. Do not assume iOS and macOS behave the same.
3. Do not use marketing claims as technical proof.
4. Do not use DNS filtering as full application control.
5. Do not use internet-off as game-time control.
6. Do not use power-off as parental control.
7. Do not claim absolute bypass resistance.
8. Do not force-kill processes in a way that risks user data without investigating safer methods.
9. Do not use unofficial APIs as the sole basis for a P0 capability.
10. Do not start BMAD automatically after Phase 0.

## 11. Jurisdiction and legal context

The research workstation time zone is Europe/Moscow, and the owner communicates in Russian. This
suggests, but does not prove, a Russian Federation jurisdiction. Legal/privacy analysis is therefore
flagged as `UNKNOWN` pending `OQ-001`. The study must not assert GDPR/COPPA/152-FZ applicability
without confirmation. Where platform terms matter (Apple, Microsoft, Sony, Nintendo, Google), the
terms are analysed regardless of jurisdiction, because they bind the account holder.
