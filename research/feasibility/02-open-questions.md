# 02 — Open Questions Register

**Status:** DRAFT
**Date:** 2026-11-30
**Rule:** Questions are asked only where the answer changes a conclusion, a PoC, or a hard
constraint. "Nice to know" items stay in the parking lot.

## Priority definitions

- **P0** — answer can change product viability or a mandatory PoC.
- **P1** — answer changes device coverage or MVP scope.
- **P2** — answer changes cost, UX, or operations, not viability.

## Register

| ID | Pri | Question | Why it matters | Blocks | Owner answer needed |
|---|---|---|---|---|---|
| OQ-001 | P0 | Which jurisdiction(s) govern the family, the server, and the children's data? | Applicable child-privacy, data-localisation, consent, and retention rules; platform terms; lawful basis | Legal section, data model, hosting | Yes |
| OQ-002 | P0 | Exact iPhone models and iOS versions for both children. | Family Controls availability, Screen Time behaviour, installation method, MDM options | iOS PoCs, capability status | Yes |
| OQ-003 | P0 | Is there physical access to each device, and does the owner permit test installations and account changes? | Without it no real-device PoC can run; no VERIFIED status | All device PoCs | Yes |
| OQ-004 | P0 | Do the children have local administrator/root rights, jailbreak, or unrestricted ability to change OS settings? | Determines whether local enforcement can be protected; changes threat model | Windows/macOS/iOS design, risk | Yes |
| OQ-005 | P0 | Windows editions and versions (Home/Pro/Enterprise/Edu; 10/11) for both PCs. | AppLocker/WDAC/GPO/ Family Safety capabilities differ by edition | Windows PoCs and matrix | Yes |
| OQ-006 | P0 | Apple Account regions, family-sharing setup, child account ages, and who holds the Screen Time passcode. | Family Controls authorization, child accounts, regional availability, parental gate | iOS feasibility, legal | Yes |
| OQ-007 | P0 | Does the owner have (or will obtain) a paid Apple Developer Program membership, and is the Family Controls entitlement request acceptable? | Entitlement and distribution are gating for any custom iOS app | iOS P0 hypotheses | Yes |
| OQ-008 | P0 | Is the intended iOS distribution family-only (Ad Hoc/TestFlight/development), unlisted, or public App Store? | Changes cost, expiry, review, and whether a custom iOS app is sustainable | CAP-022, Option C/D | Yes |
| OQ-009 | P1 | Synology model, DSM version, CPU/RAM, Docker/Compose support, and available storage. | Determines whether control plane, DB, and local LLM can run at home | Deployment, local LLM | Yes |
| OQ-010 | P1 | External Nginx server: provider, OS, public IP, TLS, SSH access, and whether inbound ports are possible. | Remote access architecture; whether a relay/tunnel is needed | Deployment, CAP-014 | Yes |
| OQ-011 | P1 | Home router model/firmware; support for DNS override, DHCP reservations, VLAN, firewall rules, API. | Network control feasibility and secondary enforcement | Network PoCs | Yes |
| OQ-012 | P1 | ISP connection: IPv4/IPv6, CGNAT, dynamic IP, ability to run a VPN/tunnel. | Remote access and network policy from outside | Deployment, network | Yes |
| OQ-013 | P1 | Smart TV manufacturers, models, platforms, firmware versions, and whether user profiles exist. | Tizen/webOS/Android TV/tvOS branch; per-user identity | TV report/PoCs | Yes |
| OQ-014 | P1 | Console platforms/generations (PS4/PS5, Xbox One/Series, Switch/Switch 2), accounts, regions, subscriptions. | Which parental-control APIs/apps exist; online/offline behaviour | Console report/PoCs | Yes |
| OQ-015 | P1 | Current parental-control products/subscriptions in use (Apple Screen Time, Microsoft Family Safety, Google Family Link, Qustodio, etc.). | Starting state, conflicts, cost, migration | Market, options | Yes |
| OQ-016 | P1 | Is the family willing to use supervised devices/MDM (including possible device wipe) for stronger enforcement? | MDM is the only strong anti-removal path on Apple/Windows; huge UX/privacy trade-off | iOS/macOS/Windows options | Yes |
| OQ-017 | P1 | Is a single parent allowed to approve all overrides, or are there other caregivers? | Auth model, emergency access, audit | Requirements/architecture | Yes |
| OQ-018 | P1 | What is the acceptable manual burden (e.g., parent approves TV/console sessions)? | Determines whether Model D/Hybrid is acceptable | Time model, MVP | Yes |
| OQ-019 | P1 | Which communication apps/emergency functions must always remain available? | Hard constraint CAP-019; allowlist design | Policy model | Yes |
| OQ-020 | P1 | Which educational resources must remain accessible during entertainment lockdown? | CAP-018; risk of blocking schoolwork | Policy model, network | Yes |
| OQ-021 | P1 | Desired curriculum subjects, language, level, and whether school curriculum must be followed. | Education feasibility and content licensing | AI education, MVP | Yes |
| OQ-022 | P1 | Is voice interaction / oral English a must, should, or could? | Adds microphone/privacy/child-safety scope | Education scope | Yes |
| OQ-023 | P1 | Acceptable budget for Apple Developer, LLM API, bought products, and hardware. | Build vs Buy; local vs cloud LLM | Options, deployment | Yes |
| OQ-024 | P1 | Acceptable data retention and monitoring visibility for the parent (summary vs detailed app list). | Privacy minimisation; child dignity; legal | Privacy model, UX | Yes |
| OQ-025 | P1 | What does "single balance" mean: one number globally, or a global cap plus per-device sub-limits? | Time model and enforceability | HYP-011, CAP-015/016 | Yes |
| OQ-026 | P1 | What is the maximum daily entertainment cap, and can earned time exceed it? | Invariant design; health/safety | Policy model | Yes |
| OQ-027 | P1 | Are devices expected to work offline for long periods (travel, outages)? If so, how long? | Lease length, offline risk, clock trust | Time model, PoCs | Yes |
| OQ-028 | P1 | Is the child allowed to install apps/games independently, or is a parent approval required? | Attack surface; App Store restrictions | Threat model | Yes |
| OQ-029 | P2 | Are there accessibility needs (vision, hearing, neurodiversity) that affect UI and notifications? | UX/accessibility | MVP UX | Later |
| OQ-030 | P2 | Preferred notification channels (push, email, Telegram, Home Assistant). | Operations/UX | Notifications | Later |
| OQ-031 | P2 | Is Home Assistant already deployed, and which integrations are in use? | Reuse vs build; network/TV automation | Deployment/TV | Yes |
| OQ-032 | P2 | Is there an existing backup target and monitoring stack? | Operations | Deployment | Later |
| OQ-033 | P2 | Should the system support guests/other family members on shared devices? | Shared-device identity | CAP-017/030 | Later |
| OQ-034 | P2 | What is the acceptable latency for applying a policy (seconds, minutes, next unlock)? | Architecture, push vs polling | Time model | Later |
| OQ-035 | P2 | What happens on a disputed educational result — who can override, and is the audit visible to the child? | Fairness/UX; dispute workflow | CAP-039 | Later |

## Questions deliberately not asked yet

- Exact database, language, framework, cloud provider: these are architecture decisions, not
  feasibility inputs, and the brief forbids choosing a stack before the study.
- Exact visual design: out of scope for Phase 0.
- Exact price of a future product: no product/pricing decision yet.

## Owner answer batch 1 (requested)

The following answers unblock the largest amount of work. They can be answered incrementally; the
study continues on independent workstreams meanwhile.

1. OQ-001 jurisdiction.
2. OQ-002/005/013/014 exact device models, OS versions, TV platforms, console generations.
3. OQ-003 permission and physical access for PoCs.
4. OQ-004 admin rights on child devices.
5. OQ-007/008 Apple Developer membership and intended iOS distribution.
6. OQ-009/010/011/012 infrastructure details.
7. OQ-018/025/026/027 acceptable manual burden, meaning of single balance, daily cap, offline window.
8. OQ-019/020 emergency and educational allowlists.

## Parking lot

- Multi-parent / caregiver roles.
- Sibling shared-device fairness.
- School-issued device management.
- Public API for third parties.
- International travel / region switching.
- Long-term data archive and child access rights at age of majority.
