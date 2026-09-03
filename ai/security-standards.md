# Security Standards

## Secrets & Configuration

- No secrets, connection strings, or API keys in source control.
- Use user-secrets or environment variables locally; use Kubernetes secrets in deployed environments.
- No environment-specific URLs or credentials hardcoded in code or config files.

## Authentication & Authorization

- Use OAuth 2.0 / OpenID Connect for authentication.
- Validate JWT issuer, audience, signature, and expiry on every request.
- Enforce authorization server-side; never trust client-supplied roles or claims.
- Apply least privilege: grant the minimum scopes/roles needed for each operation.

## Input Validation

- Validate all user input using FluentValidation.
- Reject unexpected or unknown fields rather than silently ignoring them.
- Treat all external input as untrusted, including query params, headers, and message payloads.

## API Security

- Return standard ProblemDetails for errors; never leak stack traces or internal exception details.
- Enforce HTTPS for all endpoints.
- Configure CORS with an explicit allow-list; never combine a wildcard origin with credentials.
- Apply rate limiting on public-facing endpoints.

## Data Protection

- Use parameterized queries only; never build SQL via string concatenation.
- Encrypt sensitive data at rest where required.
- Never log PII, credentials, or tokens.

## Logging

- Use structured logging only; never interpolate untrusted input directly into log messages.
- Log security-relevant events (authentication failures, authorization denials) for audit purposes.

## Dependency & Container Security

- Keep dependencies patched; run vulnerability scanning in CI.
- Run containers as a non-root user.
- Use minimal, pinned base images to reduce attack surface.

## Messaging & Caching

- Authenticate and authorize Kafka producers and consumers; do not place unencrypted sensitive data in message payloads.
- Do not cache sensitive data in Redis without encryption and an explicit expiry.

## Frontend (Vue)

- No secrets or API keys in frontend code or committed `.env` files.
- Avoid `v-html`; if unavoidable, sanitize the input first to prevent XSS.
- Prefer httpOnly cookies over localStorage for storing tokens.

## Baseline

- Follow OWASP ASVS / OWASP Top 10 as the baseline checklist for security reviews.
