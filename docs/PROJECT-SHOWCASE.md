# Keycloak Custom Authentication SPI — Project Showcase

**Portfolio document** (no source code).  
Combines the client runbook, technical overview, and DevOps handoff into one reference.

---

## Executive summary

Delivered a **Keycloak 26.7.0 custom Authentication SPI** that delegates browser login to an **external identity UI** (PicSure-style), validates a **signed callback** (HMAC + state), and completes **OIDC Authorization Code + PKCE** for **two independent demo applications**.

| Item | Detail |
|------|--------|
| **Problem** | Enterprise apps need Keycloak as OIDC broker, but login UI must live outside Keycloak |
| **Solution** | Custom Java SPI in the browser authentication flow |
| **Security** | State binding, HMAC-SHA256 signed payload, timestamp max-age, constant-time compare |
| **Stack** | Keycloak 26.7, Java 17, Maven, Node.js, PostgreSQL, Docker Compose |
| **Outcome** | Working POC with automated realm setup, per-app browser flows, acceptance tests |

![Architecture diagram](../screenshots/architecture.png)

---

## What was built

### 1. Custom Keycloak Authentication SPI

- Provider ID: `picsure-external-authenticator`
- **authenticate()** — redirects browser to external login with `state` + Keycloak-generated callback URL
- **action() / callback** — validates `picsure_state` + `picsure_result`, resolves user, completes session
- Configurable: external base URL, HMAC secret, result max age

### 2. External login integration (Mock PicSure)

Stand-in for a real external identity service. Integration boundary:

- Keycloak SPI **starts** external login and **resumes** the same auth session
- External service **only** verifies user and returns signed result
- Keycloak remains the **OIDC authorization server** (no separate token-release API)

### 3. Multi-app OIDC demo

| App | Port | Client | Test user | Role |
|-----|------|--------|-----------|------|
| Demo App 1 | 3001 | `demo-app-1` | `demo.user1` | `demoapp1role` |
| Demo App 2 | 3002 | `demo-app-2` | `demo.user2` | `demoapp2role` |

Each client has its own **browser authentication flow** bound in Keycloak. Wrong user is denied after external login.

### 4. Automated Keycloak setup

Realm `picsure-demo` provisioned via script:

- Clients, users, realm roles
- Flow **PicSure External Browser** (SPI = REQUIRED)
- Per-client flows: **PicSure Demo App 1 Browser**, **PicSure Demo App 2 Browser**
- Client authentication flow stays **`clients`** (built-in) — critical for token endpoint

### 5. Docker deployment stack

| Service | Role |
|---------|------|
| PostgreSQL 16 | Keycloak persistence |
| Keycloak 26.7.0 | OIDC server + custom SPI JAR |
| Mock PicSure | External login UI (:8090) |
| Demo App 1 & 2 | OIDC relying parties |

---

## Authentication flow (step by step)

```text
1. User opens Demo App → clicks "Sign in with Keycloak"
2. Demo App → OIDC Authorization Code (+ PKCE) → Keycloak
3. Keycloak custom SPI stores state in auth session
4. SPI redirects browser → External Login /login?state=…&callback=…
5. User authenticates on external UI
6. External service → Keycloak login-actions URL with picsure_state + picsure_result
7. SPI validates: state match, HMAC signature, timestamp, username exists
8. SPI calls success() on auth session
9. Keycloak issues OIDC authorization code → Demo App /callback
10. Demo App exchanges code for tokens → profile page with claims
```

### Callback security model

| Control | Purpose |
|---------|---------|
| Random `state` in auth session | Binds callback to in-flight login |
| `picsure_result` = base64url(JSON).HMAC-SHA256 | Proves result from trusted external service |
| Timestamp + max age | Limits replay window |
| Keycloak-generated action URL | Standard flow integrity |

**Token lifecycle:** Keycloak owns auth session and OIDC code/token issuance. SPI does **not** issue tokens.

---

## Keycloak configuration reference

| Setting | Value |
|---------|--------|
| Realm | `picsure-demo` |
| Browser flow (default) | `PicSure External Browser` |
| Demo App 1 browser flow | `PicSure Demo App 1 Browser` |
| Demo App 2 browser flow | `PicSure Demo App 2 Browser` |
| Client authentication flow | `clients` (built-in) |
| PicSure Base URL | External login service URL |
| SPI provider | `picsure-external-authenticator` |

### Critical rule

**Never** bind a PicSure browser flow as **Client authentication flow**.  
That causes `unauthorized_client` at the token endpoint.

---

## Acceptance tests (delivery criteria)

### Test A — Demo App 1

1. Incognito window → `http://localhost:3001`
2. **Sign in with Keycloak**
3. External login page → select **demo.user1** → Continue
4. Profile page shows OIDC claims (sub, email, roles)

### Test B — Demo App 2

1. **Separate** incognito window → `http://localhost:3002`
2. Sign in → select **demo.user2**
3. Profile loads independently (teal-themed UI)

Both tests must pass before client handoff.

---

## Service URLs (POC)

| Service | URL |
|---------|-----|
| Demo App 1 | http://localhost:3001 |
| Demo App 2 | http://localhost:3002 |
| External login (mock) | http://localhost:8090 |
| Keycloak Admin | http://localhost:8080/admin |

---

## Deployment overview

### Prerequisites

- Docker Desktop (8 GB+ RAM recommended)
- Free ports: **8080**, **8090**, **3001**, **3002**
- `.env` from `.env.example` with all secrets set (never commit `.env`)

### Quick start (client package)

1. Unzip delivery package
2. Create `.env` from `.env.example` (or run `START-DEMO.bat` to auto-fill POC values)
3. `docker compose up --build -d`
4. Run `setup-keycloak.ps1` (included in `START-DEMO.bat`)
5. Run acceptance tests A & B

### Verify stack

```text
docker compose ps
→ postgres, keycloak, mock-picsure, demo-app-1, demo-app-2 = running
```

---

## Troubleshooting (common issues)

| Symptom | Resolution |
|---------|------------|
| Keycloak login form instead of external UI | Re-run setup script; check browser flow binding |
| `unauthorized_client` at /callback | Client auth flow must be `clients`, not PicSure flow |
| `picsureConfigMissing` | PicSure Base URL not on authenticator — re-run setup |
| Invalid user after external login | HMAC secret mismatch between `.env` and Keycloak config |
| Login failed at demo /callback | Client secrets in `.env` must match Keycloak clients |
| Port already in use | `docker compose down`; stop conflicting services |

### Full reset

```text
docker compose down -v
docker compose up --build -d
setup-keycloak.ps1
```

---

## Future integration path

To replace Mock PicSure with a **real external identity product**:

1. Keep the **same Keycloak SPI contract** (redirect + signed callback)
2. Keep the **same callback destination** (Keycloak login-actions URL)
3. Keep **OIDC clients unchanged**
4. Swap only the external login service implementation

No generic release-token API required.

---

## Deliverables (typical engagement)

| Deliverable | Description |
|-------------|-------------|
| Custom SPI JAR | Java Authentication provider + factory |
| Realm automation | Script or export for clients, flows, roles |
| Integration contract | External login redirect + callback API spec |
| Docker / runbook | Compose stack or deployment notes |
| Acceptance checklist | Test A/B style verification |
| Documentation | Client run instructions + DevOps handoff |

---

## Prototype limitations

- HTTP localhost only — not production-hardened
- Keycloak `start-dev` mode in POC
- Mock external login — not production PicSure
- Secrets in local `.env` for demo only

---

## Related IAM experience

- **Keycloak ↔ Temenos Infinity** — fintech platform IAM integration
- **Oracle IAM** — callback-based identity service integration
- **Enterprise SSO** — Entra ID, Okta, Auth0, AWS Cognito, Google
- **WordPress OAuth SSO** — multi-site single sign-on

---

## Contact

**Freelance IAM & Keycloak SPI specialist**

- Upwork: [Areeb U.](https://www.upwork.com/freelancers/~01e51660459cb845b7)
- Portfolio repo: [keycloak-spi-portfolio](https://github.com/areebuzzamankhann-ops/keycloak-spi-portfolio)

*Source code is proprietary. Architecture, demo, and documentation available on request.*
