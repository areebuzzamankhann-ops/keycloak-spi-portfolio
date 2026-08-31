# Custom Keycloak Authentication SPI — Portfolio

Public portfolio overview of an enterprise **Keycloak Authentication SPI** project.  
**Source code is proprietary and not published here.**

## What was built

A custom Keycloak **Authentication SPI** (Java/Maven) that delegates browser login to an **external identity UI** while Keycloak remains the OIDC broker for multiple applications.

| Capability | Summary |
|---|---|
| External login delegation | Browser auth flow redirects to external login service |
| Secure callback | HMAC-signed result + state validation + replay protection |
| Multi-app OIDC | Authorization Code flow for 2 independent OIDC clients |
| Ops-ready demo | Docker Compose stack with automated realm setup |

## Architecture

```text
┌─────────────┐     ┌──────────────────────────────────────┐     ┌──────────────────┐
│  Demo App   │────▶│  Keycloak 26.x                       │────▶│ External Login   │
│  (OIDC RP)  │     │  Custom Authentication SPI           │     │ UI (PicSure-style)│
└─────────────┘     │  • redirect on authenticate()        │     └────────┬─────────┘
       ▲              │  • validate callback + HMAC        │              │
       │              │  • complete auth session             │◀─────────────┘
       │              └──────────────────────────────────────┘   signed callback
       └────────────── OIDC Authorization Code + tokens
```

**Flow (high level):**

1. User opens Demo App → redirected to Keycloak.
2. Custom SPI redirects to external login (not a Keycloak theme).
3. User authenticates externally; service returns signed result to Keycloak callback URL.
4. SPI validates signature and state, resolves user, completes session.
5. Keycloak issues OIDC code → Demo App exchanges for tokens.

See [docs/architecture.md](docs/architecture.md) for more detail.

## Tech stack

- **Keycloak 26.7** — custom `Authenticator` + `AuthenticatorFactory`
- **Java 17 / Maven** — SPI provider JAR
- **OAuth 2.0 / OpenID Connect** — Authorization Code, PKCE-ready clients
- **Node.js** — external login mock + OIDC demo applications
- **PostgreSQL + Docker Compose** — local/production-style deployment

## Related IAM experience

Beyond this SPI project:

- Keycloak ↔ **Temenos Infinity** (fintech IAM integration)
- **Oracle IAM** callback-based identity services
- SSO across **Entra ID, Okta, Auth0, AWS Cognito, Google**
- WordPress multi-site OAuth SSO

## Screenshots

Demo flow screenshots: [`screenshots/`](screenshots/) *(add PNGs when ready)*

## Availability

- **Architecture review & demo:** available on request (Upwork / consultation)
- **Custom SPI development:** Keycloak authenticators, identity providers, protocol mappers
- **Source code:** proprietary — shared only under contract / NDA

## Contact

Freelance IAM & Keycloak specialist — available on Upwork.

**Upwork:** [Areeb U.](https://www.upwork.com/freelancers/~01e51660459cb845b7)

---

*This repository is a portfolio summary only. It does not contain implementation source code.*
