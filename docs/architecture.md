# Architecture — Keycloak External Login SPI

> Portfolio documentation only. No proprietary source code is included in this repository.

## Problem

Enterprise applications need:

- Keycloak as the central **OIDC/SAML broker**
- Login UI hosted **outside** Keycloak (custom portal, PicSure, legacy system)
- Multiple relying parties sharing the same identity session model

A standard Keycloak login theme is not enough when the identity experience must live in a separate product.

## Solution

A **custom Authentication SPI** plugs into Keycloak's browser flow:

```text
authenticate()  →  redirect user to external login URL (state + callback params)
action()        →  handle return from external service
callback        →  verify HMAC signature, match state, resolve user, success()
```

## Security controls

| Control | Purpose |
|---|---|
| Random `state` in auth session | Binds callback to the in-flight login attempt |
| HMAC on callback payload | Proves result came from trusted external service |
| Max age / timestamp check | Limits replay window |
| Keycloak access code on callback URL | Standard flow integrity for `action()` handling |

## Keycloak configuration

| Item | Value |
|---|---|
| Browser flow | Custom flow with external authenticator as required step |
| Client auth flow | Built-in `clients` flow (not the custom authenticator) |
| SPI config | External base URL, HMAC secret, max result age |
| Clients | Two confidential OIDC clients (separate apps, shared realm) |

## Deployment topology (POC)

```text
┌────────────┐  ┌────────────┐  ┌─────────────┐  ┌──────────────┐
│ demo-app-1 │  │ demo-app-2 │  │  Keycloak   │  │ mock-external│
│  :3001     │  │  :3002     │  │  :8080      │  │  login :8090 │
└─────┬──────┘  └─────┬──────┘  └──────┬──────┘  └──────┬───────┘
      │               │                │                 │
      └───────────────┴────────────────┴─────────────────┘
                              │
                        ┌─────▼─────┐
                        │ PostgreSQL │
                        └───────────┘
```

## Deliverables (typical engagement)

1. Custom SPI JAR + factory registration
2. Realm / client / flow configuration (scripted or documented)
3. External service contract (redirect + callback API)
4. Integration test checklist (two apps, incognito isolation)
5. DevOps handoff notes

## What is not in this repo

- Java SPI source (`PicSureExternalAuthenticator`, factory, `pom.xml`)
- Docker Compose manifests
- Realm export / setup scripts
- HMAC secrets or environment configuration

These remain in a **private** repository and are delivered to clients under contract.
