# Security Assessment Report

## Executive Summary

Synthetic report for tests. Contact: owner@example.test

# Authentication Exploitation Evidence

## Successfully Exploited Vulnerabilities

### AUTH-VULN-01: Sign-in has no attempt limit

- **Vulnerable location:** `POST /api/auth/login` (src/auth/login.js:12)
- **Severity:** High
- **Overview:** unlimited guesses (CWE-307)

```
# this comment line is inside a code block, not a heading
### NOT-VULN-99: also not a finding
curl -X POST https://app.example.test/api/auth/login
```

# Authorization Exploitation Evidence

### AUTHZ-VULN-01: Orders readable by any user

- **Vulnerable location:** GET /api/orders/{id} on 10.1.2.3, see /srv/app/orders.js
- **Severity:** Critical
