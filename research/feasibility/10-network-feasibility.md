# 10 — Network Control Feasibility (DNS filtering, router policy, home automation)

**Workstream:** G — Network
**Status:** DESK RESEARCH COMPLETE / NET-POC-001/002 READY (not run) / NET-POC-003..005 BLOCKED
**Date:** 2026-11-30
**Researcher role:** Network Researcher (independent, Workstream G)
**Evidence range:** EVD-600…EVD-649 (this report uses EVD-600…EVD-621)
**Scope:** whether the home network can act as an enforcement layer for per-child entertainment
control — DNS filtering, per-device policy, time schedules, API automation — and what it provably
cannot do. Router model, firmware, ISP topology and CGNAT status are **UNKNOWN** (`OQ-011`); no
router is attached to the research workstation, so no router-level PoC runs here.

**Standing constraints from the brief:** *DNS filtering is not application control.* *Internet-off is
not game-time control.* HYP-015 ("network as primary enforcement") is already marked non-P0.

---

## 1. Executive verdict

| # | Question | Status | Conf. | One-line answer |
|---|---|---|---|---|
| Q1 | Can DNS filtering enforce a per-device entertainment policy? | `DOCUMENTED` | High | Only at **domain granularity**, and only for clients that actually use the resolver. It never sees apps, windows, users, or content. |
| Q2 | Can a router cut or throttle one device on a schedule via API? | `DOCUMENTED` (OpenWrt/OPNsense) / `UNKNOWN` (consumer mesh) | Medium | Yes on open firmware (ubus/uci/nftables, REST API); consumer mesh appliances generally expose **no documented public API**. |
| Q3 | Can the network distinguish educational YouTube from entertainment YouTube? | `UNSUPPORTED` | High | **No.** Same hosts, TLS-encrypted paths, shared CDN. Only "all of YouTube" or nothing. |
| Q4 | Can DoH/DoT be blocked so DNS policy cannot be bypassed? | `PARTIAL` | High | Only partially; blocking 853/known DoH IPs is leaky, breaks legitimate apps, and browsers/OS fall back or use Private Relay. |
| Q5 | Is per-device identity stable enough for policy? | `CONDITIONAL` | High | No, not by MAC alone: iOS/Android private Wi-Fi addresses and IPv6 privacy addressing break reservations. |
| Q6 | Can the network measure entertainment use for the wallet? | `PARTIAL` | High | DNS query counts and flow bytes are **not** foreground time and cannot be attributed to a child on a shared device. |
| Q7 | Is Home Assistant a viable control plane? | `DOCUMENTED` | Medium | As an **orchestrator/monitor** over AdGuard/Pi-hole/router integrations; it adds no enforcement the underlying device lacks. |
| Q8 | Can a child bypass the network layer? | `DOCUMENTED` | High | Yes, trivially: mobile data, VPN app, guest SSID, own hotspot, DoH, cached IPs. |
| Q9 | Does DNS filtering risk blocking education/communication? | `DOCUMENTED` | High | Yes — shared CDN/Google/identity domains make over-blocking likely; fail-open vs fail-closed is a product decision. |

**Overall verdict (G):** the home network is a **secondary / defence-in-depth layer**, never primary.
It is the only layer that can say "this *device* is offline now" without an agent, and the only one
that covers an unmanaged device (a TV, a console, a friend's laptop). It cannot identify a child,
cannot identify an app, cannot separate educational from entertainment video, and is bypassed by
mobile data and VPNs. For TimeQuest it is useful for (a) coarse device-level curfew, (b) monitoring,
(c) education/communication allowlisting. It is **not** a substitute for per-platform enforcement
(`REQ-045..052`) and must not be sold as one.

---

## 2. Mechanism map

### 2.1 DNS filtering — what it actually enforces

| Product | Enforcement surface | Per-client policy | Policy API | Stats API | Verdict |
|---|---|---|---|---|---|
| **AdGuard Home** (self-hosted) | Resolution only (A/AAAA/HTTPS/CNAME chain); blocklists, safe-search enforcement, blocked-services presets, per-client settings identified by IP / MAC / ClientID | Yes: named clients with own blocklists, safe-search, blocked services, "ignore query log" | Admin REST-ish API (`/control/*`): confirmed `PUT /control/parental`, `PUT /control/safebrowsing`; filtering/query-log/clients endpoints exist in `openapi.yaml` but were not pinned verbatim in this pass → `PARTIAL` on exact paths | `/control/stats` with `num_blocked_filtering`, `top_clients`, `top_blocked_domains` (confirmed in OpenAPI schema) | **Secondary** for domain categories; **Monitoring** for stats |
| **Pi-hole** (FTL) | Resolution only; regex/denylist/allowlist, groups + clients (by IP/MAC/hostname) | Yes, via groups/clients | No documented v5 API; v6 exposes a REST API (`/api/...`) — version-dependent → `CONDITIONAL` | Query log + summary endpoints (version-dependent) | **Secondary**, ops-heavy |
| **NextDNS** (cloud) | Resolution over DoH/DoT/plain; profile-scoped parental categories, denylist/allowlist, block-page | Per **profile**, not per LAN device unless devices are registered (DoH subpath/device name/linked IP) | `https://api.nextdns.io`, `X-Api-Key`; profile resources incl. `settings/*`, `security/tlds`, `denylist`, `analytics/*`, `logs/stream` (confirmed on the API page) | `analytics/{status,domains,devices,protocols,queryTypes,reasons}`, `logs` | **Secondary**; best remote/off-LAN story, worst per-device identity |

Facts common to all three: they answer DNS. They do **not** see IP-literal connections, do not see
traffic inside a tunnel, do not terminate TLS, and cannot tell *which app* asked.

### 2.2 What DNS filtering provably cannot do

| Vector | Why DNS policy misses it | Mitigation / reality |
|---|---|---|
| IP-literal connections (`https://142.250.x.x`) | No name to resolve | Only L3 blocking; breaks shared hosting |
| **DoH/DoT to an external resolver** | Policy resolver is simply not consulted; query is HTTPS to :443 or TLS to :853 | Block 853 + known DoH IPs; leaky, breaks Firefox/Android "Private DNS" |
| **VPN tunnel** (WireGuard/OpenVPN app) | All names resolved inside the tunnel | Block VPN by IP/port/SNI is a losing game; iOS allows user-installed VPN apps |
| **QUIC / HTTP/3** | Cached A/AAAA + 0-RTT reuse; DNS may be skipped entirely | Block UDP/443 to force TCP fallback — a *reliability* lever, not a content lever |
| **Hardcoded IPs / embedded endpoints** | Smart-TV and game clients ship IPs or use non-DNS discovery | Nothing at DNS layer |
| **Shared CDN domains** (`googlevideo.com`, `cloudfront.net`, `akamaihd.net`) | Blocking hits unrelated services; not blocking leaves video reachable | Never block CDN apex domains |
| **CNAME cloaking** | Tracker served from `metrics.school.example` → CNAME to vendor | Requires CNAME-chain inspection (Pi-hole deep CNAME, AdGuard CNAME filtering); bypassable and rate-limited |
| **Same-domain content** (YouTube educational vs entertainment) | Path/query is inside TLS | Impossible without TLS interception (out of scope, legally/privacy hostile) |

### 2.3 Router-level enforcement and automation

| Platform | Mechanisms | What is documented | Limits |
|---|---|---|---|
| **OpenWrt** | `ubus` (RPC over ubus socket/HTTP), `uci` (config model), `fw4`/nftables, dnsmasq/odhcpd, cron | Per-device static lease (`dhcp` host entries), firewall zone/rule by IP or MAC, nftables sets, `ubus call` for hostapd/wireless state, `uci commit` for persistence | `fw4` base ruleset has **no time-match** primitive (nftables lacks iptables' `time` module) → schedules must be implemented by cron/ucode toggling rules or sets; verify per release → `CONDITIONAL` |
| **OPNsense / pfSense** | REST API with API key/secret; aliases; firewall rules; Kea/ISC DHCP reservations | Rule/alias CRUD and `apply` via API; per-interface schedules exist in the GUI (pfSense schedule objects) | API coverage differs by plugin/version; WAN behind CGNAT removes any inbound/remote control path |
| **Consumer mesh** (eero, Nest Wifi, Deco, Orbi, Asus) | Vendor app only | Parental controls are app-scoped profiles, often cloud-side; **no documented public API** for eero/Google Nest; TP-Link/Asus local APIs are community-reverse-engineered (`UNOFFICIAL`) | No SLA, breaks on firmware update; assume **no** automation (`UNKNOWN` until model known, `OQ-011`) |

### 2.4 Home Assistant

Documented capability (official AdGuard Home integration, EVD-604): sensors for queries/blocked
ratio/response time, and **switches** for Protection, Parental control, Safe browsing, Safe search;
polling every 10 s; query log must stay on for statistics. So HA can orchestrate "parental controls
on at 21:00" and read counters.

Limits: the integration toggles **instance-wide** features, not per-client policy; it cannot create
per-child DNS policies, cannot see which child is behind an IP, and any automation is only as good as
the underlying AdGuard/router API. Router integrations (`device_tracker`) give presence, not usage.
HA is a convenience glue layer with its own availability risk (single host, single power supply).

---

## 3. Requirement answers

| REQ | Question | Status | Answer |
|---|---|---|---|
| REQ-065 | Per-device internet policy as secondary control | `DOCUMENTED` (open firmware) / `UNKNOWN` (consumer) | Achievable as **on/off or category block**; "entertainment" cannot be expressed. |
| REQ-066 | Device-specific and reversible | `CONDITIONAL` | Reversible yes; identity is the weak point (MAC randomization, IPv6). Wrong-device changes are easy to make and hard to notice without a device inventory. |
| REQ-067 | DNS/HTTPS/QUIC limitations explicit | `DOCUMENTED` | Fully characterizable — see §2.2. Must appear in product claims and parent UI. |
| REQ-068 | Network statistics for monitoring | `PARTIAL` | Per-client query counts and blocked counts available (AdGuard `top_clients`); **not** time-in-app, not per-child on shared devices. |
| REQ-069 | Protect education/communication from false positives | `PARTIAL` | Needs an explicit allowlist (school SSO, LMS, messaging, emergency) and a fail policy; shared Google/Cloudflare domains make blanket rules unsafe. P0 risk. |
| REQ-061/062 | Bypass via VPN/mobile data/browser | `DOCUMENTED` | Not preventable at network layer; residual risk must be declared. |
| REQ-054 | Measured entertainment usage | `UNSUPPORTED` | Network layer cannot measure foreground app time. |

**The YouTube question — definitive answer.** YouTube is served from a small fixed set of hosts:
`youtube.com` / `m.youtube.com` / `youtu.be` (pages and InnerTube metadata via
`youtubei.googleapis.com`), static assets on `ytimg.com`, and **all media bytes from
`*.googlevideo.com`**. The page path and `?v=` parameter are inside TLS; `googlevideo.com` is shared
by every video on the platform and also serves non-YouTube Google media. A network layer can
therefore implement exactly two policies: **allow YouTube** or **block YouTube entirely**. There is
no DNS, SNI, IP, or flow-shape signal that separates a Khan-Academy-style lecture from a gaming
stream on the same host — doing so requires TLS interception, which is out of scope and would break
certificate-pinned clients. Consequence: network-level "education-only YouTube" is a **false product
promise**; education must be delivered through a separate first-party surface, not through YouTube.

---

## 4. Branching on unknowns

- **Router unknown (`OQ-011`)** decides §2.3: open firmware → APIs; ISP-locked gateway → app-only,
  possibly no per-device rules at all.
- **CGNAT / ISP router** may forbid gateway replacement and inbound remote management; custom DNS may
  still be configurable on the ISP box (not guaranteed).
- **IPv6**: an unfiltered IPv6 path leaks around the IPv4 ruleset; per-device rules must cover both.
- **Multiple APs / mesh**: roaming must preserve L2 identity or rules follow the wrong device.

---

## 5. PoC specifications

| ID | Hypothesis | REQ | Environment | Status | Success criterion |
|---|---|---|---|---|---|
| NET-POC-001 | DNS filtering blocks a chosen domain for one client while an allowlisted domain keeps working | REQ-065/069 | Local Docker (AdGuard Home) | **READY** (not executed) | Blocked domain NXDOMAIN/0.0.0.0 for tagged client; allowlisted domain resolves; other client unaffected |
| NET-POC-002 | DNS-layer limits (DoH bypass, IP literal, QUIC, shared CDN) are reproducible | REQ-067 | Local Docker (AdGuard Home + client container) | **READY** (not executed) | Each bypass vector demonstrated or documented as not reproducible in the lab |
| NET-POC-003 | A router can apply/remove per-device policy through an API | REQ-066 | Real router | **BLOCKED** — router model unknown | Policy applied and reverted by API call; device verified cut/restored |
| NET-POC-004 | An allowlist prevents education/communication breakage during lockdown | REQ-069 | Home network | **BLOCKED** — needs real router + real school/messaging services | School SSO/LMS/messaging work while entertainment blocked; no missed critical domain |
| NET-POC-005 | VPN/mobile-data bypass is demonstrable and bounded | REQ-061 | Home network + phone | **BLOCKED** — needs router + child-class device | Bypass reproduced with stock apps; residual risk statement written |

### NET-POC-001 — DNS enforcement and per-client scoping (READY, not run)
- **Hypothesis:** AdGuard Home blocks a domain for exactly one client and honours an allowlist.
- **Target:** Docker host (macOS/Linux), two client containers or two LAN hosts; AdGuard Home image.
- **Preconditions:** Docker; host port 53 free; no system resolver conflict (bind an alternate port
  and use `dig @127.0.0.1 -p <port>` for queries).
- **Mechanism:** AdGuard Home admin API — client objects keyed by IP/MAC/ClientID; filtering status;
  query log.
- **Minimal implementation:** compose file with `adguard/adguardhome`; setup wizard non-interactive;
  add client `child-device` with a fixed IP; add rule `||example-entertainment.test^` to that client
  only; add `@@||example-education.test^` allowlist.
- **Procedure:** `dig` both domains from client A and client B; compare answers; toggle rule via API;
  re-query; confirm latency and log entries.
- **Expected:** A gets blocked answer for the entertainment domain, resolves the allowlisted one; B
  resolves both.
- **Success:** deterministic per-client difference, reproducible after restart.
- **Negative scenarios:** spoofed client IP, client using DoH, client with stale cache.
- **Limitations:** `.test` domains prove policy mechanics only, not real-world domain behaviour.
- **Impact:** establishes the maximum fidelity of the DNS layer (per-device, per-domain).

### NET-POC-002 — Reproduce the DNS layer's blind spots (READY, not run)
- **Hypothesis:** DoH, IP-literal, QUIC and shared-CDN cases escape or distort DNS policy.
- **Target:** same lab; add a DoH client (`cloudflared`/`dnscrypt-proxy` or browser with secure DNS),
  `curl` to an IP-literal HTTPS endpoint, and an HTTP/3 client.
- **Procedure:** (1) point client at AdGuard, block a domain, verify block; (2) enable DoH in the
  client, re-test — expect the block to disappear; (3) `curl --resolve` to a literal IP; (4) attempt
  HTTP/3 with cached DNS; (5) block a CDN apex and observe collateral resolution failures.
- **Success:** each vector's behaviour recorded with command output; no claim of app-level control.
- **Negative scenarios:** this is the bypass catalogue used for the parent-facing risk disclosure.
- **Impact:** fixes the product wording: "network policy filters domains on participating devices".

### NET-POC-003..005 — see register; blocked on `OQ-011`
Exact missing precondition for all three: the actual router model/firmware and whether the ISP box
permits replacement or custom DNS. Do not fabricate results. If the router turns out to be a locked
consumer gateway, NET-POC-003/004 reduce to "unsupported by vendor API" and only 005 remains.

---

## 6. Bypass and failure modes

1. **Mobile data / hotspot.** A 12- or 15-year-old switches off Wi-Fi; nothing on the home network
   applies. This alone disqualifies network as primary (`REQ-061`).
2. **VPN app.** App-store VPNs need no jailbreak; iOS prompts once, then the tunnel persists. Blocking
   by port is defeated by 443-based tunnels.
3. **DoH/Private Relay.** Firefox and Chrome ship their own resolvers; Android "Private DNS" and iOS
   encrypted DNS bypass the LAN resolver; iCloud Private Relay (paid iCloud+) hides DNS for Safari.
   Blocking 853/known IPs is partial and user-hostile.
4. **IPv6 leak.** Router firewalls IPv4 but not IPv6; or advertises ISP DNS via RA → policy bypassed
   with no user action.
5. **DNS outage → fail-open or fail-closed.** If the resolver process dies, clients get SERVFAIL and
   the whole house looks "broken" (accidental fail-closed); if the router falls back to ISP DNS,
   every policy silently disappears (fail-open). Both must be chosen explicitly and tested; neither
   is a safe default for a child-safety product.
6. **Over-blocking education/communication.** Blocking `google.com`/`gstatic.com`/`cloudflare` breaks
   school SSO, Classroom, Meet, and password managers. Category feeds lag; a school portal can be
   misfiled. This is a P0 false-positive risk (`REQ-069`).
7. **Wrong-device attribution.** MAC randomization (iOS per-SSID address, "Rotating" option; Android
   per-network randomization) invalidates DHCP reservations; a re-randomized phone inherits the old
   device's policy or none. IPv6 SLAAC privacy addresses rotate independently of DHCP.
8. **Shared devices.** DNS sees an IP, not a child. Two children on one TV/console cannot be
   separated at this layer (`REQ-006`).
9. **Clock/timezone drift** on the router makes schedules fire at the wrong local hour (DST).
10. **ISP/CGNAT** may forbid router replacement or remote access, removing the automation path
    entirely; a cloud DNS profile (NextDNS) survives this but loses per-device granularity.

---

## 7. Evidence register

| ID | Source (URL) | Title / section | Status | Claim supported |
|---|---|---|---|---|
| EVD-600 | https://github.com/AdguardTeam/AdGuardHome/blob/master/openapi/openapi.yaml | AdGuard Home OpenAPI 1.0.0 | `DOCUMENTED` | Admin API surface; `PUT /control/parental`, `PUT /control/safebrowsing`; stats schema |
| EVD-601 | same, `components/schemas` (`num_blocked_filtering`, `top_clients`, `top_blocked_domains`) | Stats object | `DOCUMENTED` | Per-client/top-domain counters exist for monitoring |
| EVD-602 | https://github.com/AdguardTeam/AdGuardHome/wiki/API | API wiki (fetch blocked by anti-bot in this pass) | `UNKNOWN` | Exact client/filtering endpoints not verified verbatim |
| EVD-603 | https://nextdns.github.io/api/ | NextDNS API doc: `api.nextdns.io`, `X-Api-Key`, `/profiles/:profile/{settings,security/tlds,denylist,analytics,logs}` | `DOCUMENTED` | Profile-scoped policy + analytics + log streaming over HTTPS |
| EVD-604 | https://www.home-assistant.io/integrations/adguard/ | AdGuard Home integration: sensors, Protection/Parental/Safe-search switches, 10 s polling, query log required | `DOCUMENTED` | HA orchestrates instance-wide toggles, not per-client policy |
| EVD-605 | https://openwrt.org/docs/guide-user/firewall/firewall_configuration | OpenWrt firewall config (page bot-blocked; content not retrieved) | `UNKNOWN` | fw4 time-match behaviour unverified |
| EVD-606 | https://docs.opnsense.org/development/api.html | OPNsense API (not retrieved; 403 from extractor) | `UNKNOWN` | API key/secret model known from prior use, not re-verified |
| EVD-607 | https://developer.apple.com/documentation/networkextension | NetworkExtension / personal VPN on iOS | `DOCUMENTED` (position) | VPN apps are a supported user-installed capability |
| EVD-608 | https://support.apple.com/en-us/102509 | Use private Wi-Fi addresses on iPhone/iPad | `DOCUMENTED` (position) | Per-network randomized MAC; reservation-by-MAC assumption broken |
| EVD-609 | https://source.android.com/docs/core/connect/wifi-mac-randomization | Android MAC randomization | `DOCUMENTED` (position) | Per-network randomized MAC, user-changeable |
| EVD-610 | https://developers.google.com/youtube/v3/docs | YouTube Data API overview | `DOCUMENTED` | API is metadata/upload-scoped; playback hosts not separable by category |
| EVD-611 | https://datatracker.ietf.org/doc/html/rfc8484 | RFC 8484 DoH | `DOCUMENTED` | DoH is HTTPS to a resolver; indistinguishable from other TLS by port alone |
| EVD-612 | https://datatracker.ietf.org/doc/html/rfc4941 | RFC 4941 privacy extensions for SLAAC | `DOCUMENTED` | IPv6 interface IDs rotate → address-based policy unstable |
| EVD-613 | https://www.rfc-editor.org/rfc/rfc9000.html | RFC 9000 QUIC | `DOCUMENTED` | UDP transport, 0-RTT, multiplexed — DNS-independent after cache |

**Evidence quality note.** EVD-605/606 are placeholders for pages that could not be fetched in this
pass; claims that depend on them are marked `UNKNOWN`/`CONDITIONAL`, not `DOCUMENTED`. Nothing in
this report is `VERIFIED`; only a real-device PoC owner can promote a claim.

---

## 8. Limitations / UNKNOWNs

- Router model, firmware, API availability, VLAN support — `UNKNOWN` (`OQ-011`).
- ISP CGNAT status and whether the gateway may be replaced — `UNKNOWN`.
- Exact AdGuard Home client/filtering endpoint paths — not pinned (EVD-602).
- Pi-hole v6 API stability and per-client group API — `CONDITIONAL`, version-dependent.
- Whether the target school platforms use domains that collide with category feeds — `UNKNOWN`.
- Behaviour of iOS/Android under forced DNS (whether apps fall back to cellular on SERVFAIL) —
  `UNKNOWN` without device testing.

---

## 9. Implications for build / buy / integrate

- Treat network as an **optional secondary layer** in the product model: "device-level curfew and
  domain categories", explicitly separate from "entertainment time".
- Do **not** build a router-management product: the install base is fragmented (`OQ-011`), and
  consumer mesh offers no API. Integrate where an API exists (AdGuard Home, OPNsense) and degrade
  gracefully to "no network layer" elsewhere.
- Never represent network filtering as measuring or classifying entertainment. The wallet must be
  fed by per-platform usage (`REQ-054`), not by DNS.
- Publish the bypass list (§6) to parents as part of onboarding; it is a trust feature, not a
  weakness to hide.
- Fail policy must be a product setting with a safe default (deny-new-time, allow emergency
  communication), and must be tested as a first-class scenario.

## 10. What would change this verdict

- A documented consumer-mesh API (eero/Nest/Deco) with per-client schedule writes → lifts Q2 to
  `DOCUMENTED` and makes "device curfew" shippable.
- Evidence that the school/LMS stack resolves through a small, stable domain set → raises confidence
  in the allowlist (`REQ-069`).
- Per-device flow accounting via API → upgrades Q6 to "coarse usage signal", still not foreground time.
- TLS interception is excluded from this verdict and would need a legal/privacy review first.
