# Security Policy

## Supported Versions

| Version | Supported |
|---|---|
| 2.5.x | ✅ Active support |
| 2.4.x | ✅ Security fixes only |
| < 2.4 | ❌ End of life |

## Reporting a Vulnerability

**Please do NOT report security vulnerabilities via public GitHub issues.**

### Responsible Disclosure Process

1. **Email**: security@fraudshield.ai with subject `[SECURITY] <brief description>`
2. **PGP**: Encrypt with our public key (available at `/security/pgp-key.asc`)
3. **Include**:
   - Description of the vulnerability
   - Steps to reproduce
   - Potential impact
   - Suggested fix (if you have one)

### Response Timeline

| Phase | Timeline |
|---|---|
| Acknowledgment | Within 24 hours |
| Initial assessment | Within 72 hours |
| Fix development | Within 7–14 days |
| Public disclosure | 90 days after report |

### Scope

**In scope:**
- Authentication and authorization bypass
- SQL injection in any endpoint
- JWT token forgery or bypass
- Remote code execution
- Data exposure (PII, transaction data)
- Fraud detection bypass techniques
- RBAC escalation
- Audit log tampering

**Out of scope:**
- Denial of service (requires prior approval)
- Social engineering
- Physical security
- Third-party dependencies (report to maintainers)
- Issues in `develop` branch only

### Bug Bounty

We offer recognition in our `SECURITY_HALL_OF_FAME.md` for valid reports. For enterprise deployments, contact us about formal bounty programs.

## Security Architecture

### Current Security Controls

- **Authentication**: JWT (HS256/RS256) with short-lived access tokens (15 min)
- **Authorization**: Role-Based Access Control (RBAC) with 4 permission levels
- **Encryption at rest**: AES-256 for sensitive database fields
- **Encryption in transit**: TLS 1.3 enforced on all external endpoints
- **Secrets management**: Environment variables + HashiCorp Vault in production
- **Input validation**: Pydantic v2 with strict type checking on all API inputs
- **SQL injection prevention**: SQLAlchemy ORM with parameterized queries
- **Rate limiting**: Per-IP and per-user rate limiting on all endpoints
- **Audit logging**: Tamper-evident HMAC-signed audit logs
- **Dependency scanning**: Automated with `safety` and Trivy in CI/CD
- **SAST**: Bandit static analysis in every PR

### Known Limitations (Accepted Risk)

1. The synthetic dataset generator uses `random.seed()` which is not cryptographically secure — this is intentional as it's only used for test data.
2. JWT tokens are not revocable mid-session (by design for performance) — logout invalidates the refresh token only.
3. The Jupyter notebook service in the Docker Compose stack uses a simple token and should **not** be exposed to the internet.

## Compliance

This platform is designed to support compliance with:
- **PCI-DSS 4.0**: Cardholder data protection, access controls, audit logging
- **RBI Guidelines**: Transaction monitoring, fraud reporting requirements
- **GDPR**: Data minimization, right to explanation (via XAI module), audit trails
- **SOC 2 Type II**: Access controls, availability, confidentiality
