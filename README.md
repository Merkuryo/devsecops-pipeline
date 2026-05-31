# 🛡️ DevSecOps Pipeline

A complete, production-quality DevSecOps pipeline using **100% free/open-source tools**, integrated via GitHub Actions. Security is shifted left — every commit runs through 9 automated stages before reaching production.

[![DevSecOps Pipeline](https://github.com/your-org/devsecops-pipeline/actions/workflows/devsecops.yml/badge.svg)](https://github.com/your-org/devsecops-pipeline/actions/workflows/devsecops.yml)
[![Hadolint](https://img.shields.io/badge/linted%20by-hadolint-brightgreen)](https://github.com/hadolint/hadolint)
[![Semgrep](https://img.shields.io/badge/SAST-Semgrep-blue)](https://semgrep.dev)
[![Trivy](https://img.shields.io/badge/scanning-Trivy-orange)](https://github.com/aquasecurity/trivy)
[![Checkov](https://img.shields.io/badge/IaC-Checkov-yellow)](https://www.checkov.io)
[![OWASP ZAP](https://img.shields.io/badge/DAST-OWASP%20ZAP-red)](https://www.zaproxy.org)
[![License: MIT](https://img.shields.io/badge/License-MIT-lightgrey)](LICENSE)

---

## What is DevSecOps?

**DevSecOps** integrates security practices into every phase of the software development lifecycle — not just at the end. Rather than security being a gate before release, it becomes a continuous, automated property of the pipeline itself.

Key principles:
- **Shift Left** — catch vulnerabilities during development, not in production
- **Automation** — security checks run on every commit, not just at scheduled audits
- **Visibility** — all findings are reported, classified, and tracked in one place
- **Fail Fast** — critical issues block merges; lower severity issues are reported without blocking

---

## Pipeline Architecture

```
  Push / Pull Request
         │
         ▼
┌────────────────────────────────────────────────────────────────────┐
│                        DevSecOps Pipeline                          │
│                                                                    │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌──────────────────┐  │
│  │ Stage 1  │  │ Stage 2  │  │ Stage 3  │  │    Stage 4       │  │
│  │   LINT   │  │   SAST   │  │ SECRETS  │  │      SCA         │  │
│  │          │  │          │  │          │  │                  │  │
│  │Hadolint  │  │ Semgrep  │  │ Gitleaks │  │  Trivy (FS)      │  │
│  │yamllint  │  │          │  │          │  │  Trivy (IaC)     │  │
│  │ShellCheck│  │          │  │          │  │                  │  │
│  └────┬─────┘  └────┬─────┘  └────┬─────┘  └───────┬──────────┘  │
│       │             │             │                 │             │
│       └─────────────┴─────────────┴─────────────────┘             │
│                               │                                    │
│                               ▼  (all must pass)                  │
│                        ┌──────────┐                               │
│                        │ Stage 5  │                               │
│                        │  BUILD   │                               │
│                        │          │                               │
│                        │ Docker   │                               │
│                        │  Build   │                               │
│                        └────┬─────┘                               │
│                             │                                     │
│              ┌──────────────┼──────────────┐                      │
│              ▼              ▼              ▼                      │
│        ┌──────────┐  ┌──────────┐  ┌──────────┐                  │
│        │ Stage 6  │  │ Stage 7  │  │ Stage 8  │                  │
│        │CONTAINER │  │   IAC    │  │   DAST   │                  │
│        │  SCAN    │  │   SCAN   │  │          │                  │
│        │          │  │          │  │ OWASP    │                  │
│        │  Trivy   │  │ Checkov  │  │   ZAP    │                  │
│        │ (image)  │  │          │  │(main only│                  │
│        └────┬─────┘  └────┬─────┘  └────┬─────┘                  │
│             └──────────────┴─────────────┘                        │
│                               │                                    │
│                               ▼                                    │
│                        ┌──────────┐                               │
│                        │ Stage 9  │                               │
│                        │  REPORT  │                               │
│                        │          │                               │
│                        │ Security │                               │
│                        │  Report  │                               │
│                        └──────────┘                               │
└────────────────────────────────────────────────────────────────────┘
```

---

## Tools Reference

### Stage 1 — Lint

| Tool | What it checks | Config file |
|------|---------------|-------------|
| [Hadolint](https://github.com/hadolint/hadolint) | Dockerfile best practices (USER, COPY vs ADD, pinned tags) | inline or `.hadolint.yaml` |
| [yamllint](https://github.com/adrienverge/yamllint) | YAML syntax, indentation, line length, truthy values | `.yamllint.yml` |
| [ShellCheck](https://www.shellcheck.net/) | Shell script bugs, portability, quoting issues | inline annotations |

**Configure Hadolint** (`.hadolint.yaml`):
```yaml
failure-threshold: error
ignore:
  - DL3008  # Pin versions in apt get install
  - DL3009  # Delete the apt-get lists after installing
trustedRegistries:
  - gcr.io
  - ghcr.io
```

**Configure yamllint** (`.yamllint.yml`):
```yaml
extends: default
rules:
  line-length:
    max: 150
    level: warning
```

### Stage 2 — SAST (Static Application Security Testing)

| Tool | What it checks | Config file |
|------|---------------|-------------|
| [Semgrep](https://semgrep.dev) | Code patterns: OWASP Top 10, secrets, injections, hardcoded creds | `semgrep.yml` |

Semgrep uses **rulesets** — no install required, rules are fetched at runtime:
- `p/default` — general best practices
- `p/secrets` — API keys, tokens, credentials
- `p/owasp-top-ten` — SQL injection, XSS, path traversal, etc.

**Configure Semgrep** (`semgrep.yml`) — add custom rules:
```yaml
rules:
  - id: my-custom-rule
    pattern: dangerous_function($X)
    message: "Do not use dangerous_function"
    severity: ERROR
    languages: [python]
```

### Stage 3 — Secrets Scanning

| Tool | What it checks | Config file |
|------|---------------|-------------|
| [Gitleaks](https://github.com/gitleaks/gitleaks) | Secrets in entire git history (API keys, tokens, passwords) | `.gitleaks.toml` |

Gitleaks scans with `--full-history`, meaning it catches secrets even if they were deleted in a later commit. Configure allowlists in `.gitleaks.toml`:
```toml
[allowlist]
  description = "Allowlist for demo secrets"
  regexes = ['''DEMO-.*''']
  paths = ['''tests/fixtures/.*''']
```

### Stage 4 — SCA (Software Composition Analysis)

| Tool | What it checks | Config file |
|------|---------------|-------------|
| [Trivy (FS)](https://aquasecurity.github.io/trivy) | CVEs in package.json, requirements.txt, go.mod, etc. | `.trivyignore` |
| [Trivy (IaC)](https://aquasecurity.github.io/trivy) | Misconfigurations in Terraform, Helm, K8s manifests | `.trivyignore` |

Suppress known false positives in `.trivyignore`:
```
# CVE-2023-XXXXX - Not applicable, not using this feature
CVE-2023-XXXXX
```

### Stage 5 — Build

Docker image built with Buildx for caching. Image is pushed to GitHub Container Registry (GHCR) only on non-PR builds. The image tarball is passed as an artifact to downstream stages.

### Stage 6 — Container Scan

| Tool | What it checks | Config file |
|------|---------------|-------------|
| [Trivy (image)](https://aquasecurity.github.io/trivy) | OS packages, language dependencies inside the built image | `.trivyignore` |

Scans at `CRITICAL` severity and blocks the pipeline on findings.

### Stage 7 — IaC Security (Infrastructure as Code)

| Tool | What it checks | Config file |
|------|---------------|-------------|
| [Checkov](https://www.checkov.io) | 1000+ Terraform/CloudFormation/K8s security policies | `.checkov.yaml` |

**Configure Checkov** (`.checkov.yaml`):
```yaml
soft-fail: false
skip-check:
  - CKV_AWS_130  # Skip specific check IDs
check:
  - CRITICAL
  - HIGH
```

Run locally: `checkov -d terraform/ --config-file .checkov.yaml`

### Stage 8 — DAST (Dynamic Application Security Testing)

| Tool | What it checks | Config file |
|------|---------------|-------------|
| [OWASP ZAP](https://www.zaproxy.org) | Runtime vulnerabilities: XSS, injection, headers, auth | `.zap-rules.tsv` |

ZAP spins up the actual application and attacks it. Only runs on `main` branch. Suppress false positives in `.zap-rules.tsv`:
```
10021	IGNORE	(X-Content-Type-Options Header Missing)
```

Rule format: `<rule-id>\t<action>\t(description)`
Actions: `IGNORE`, `WARN`, `FAIL`

### Stage 9 — Security Report

Python script (`scripts/generate-report.py`) aggregates all SARIF outputs into a single Markdown report, published as:
- **GitHub Step Summary** (visible in the Actions run UI)
- **Workflow artifact** (`security-report` — retained 30 days)

---

## Security Findings Classification

| Severity | Action | Examples |
|----------|--------|---------|
| **CRITICAL** | 🔴 **Blocks pipeline** | Hardcoded secrets, known CRITICAL CVEs, SQL injection |
| **HIGH** | 🟠 **Reported, blocks on accumulation** | Missing auth checks, HIGH CVEs, dangerous functions |
| **MEDIUM** | 🟡 **Reported only** | Missing security headers, deprecated patterns |
| **LOW / INFO** | ⚪ **Informational** | Style issues, minor misconfigurations |

The security gate logic in `scripts/generate-report.py`:
- Any `error`-level SARIF finding → `BLOCKED`
- Any failed pipeline stage → `BLOCKED`
- All stages pass, no critical findings → `APPROVED`

---

## Adding This Pipeline to Your Project

### Step 1 — Copy the workflow

```bash
mkdir -p .github/workflows
cp devsecops-pipeline/.github/workflows/devsecops.yml .github/workflows/
```

### Step 2 — Copy configuration files

```bash
cp devsecops-pipeline/.yamllint.yml .
cp devsecops-pipeline/.checkov.yaml .
cp devsecops-pipeline/semgrep.yml .
cp devsecops-pipeline/.zap-rules.tsv .
cp devsecops-pipeline/scripts/generate-report.py scripts/
```

### Step 3 — Update paths in the workflow

Edit `.github/workflows/devsecops.yml` and update:
- `dockerfile: sample-app/Dockerfile` → your Dockerfile path
- `scan-ref: sample-app/` → your app directory
- `scan-ref: terraform/` → your IaC directory
- `target: 'http://localhost:3000'` → your app's port/path

### Step 4 — Enable GitHub Advanced Security (free for public repos)

In your repo: **Settings → Code security → Code scanning** → Enable.

This allows SARIF results to appear in the **Security tab** of your repository.

### Step 5 — (Optional) Add Gitleaks license for private repos

For private repos, Gitleaks requires a license key. Add it as:
```
Settings → Secrets and variables → Actions → New repository secret
Name: GITLEAKS_LICENSE
Value: <your-license-key>
```

For public repos, the `GITLEAKS_LICENSE` secret can be omitted.

---

## Badge Examples

Copy-paste these into your own project's README (replace `your-org/your-repo`):

```markdown
[![DevSecOps Pipeline](https://github.com/your-org/your-repo/actions/workflows/devsecops.yml/badge.svg)](https://github.com/your-org/your-repo/actions/workflows/devsecops.yml)

[![Hadolint](https://img.shields.io/badge/linted%20by-hadolint-brightgreen)](https://github.com/hadolint/hadolint)

[![Semgrep](https://img.shields.io/badge/SAST-Semgrep-blue)](https://semgrep.dev)

[![Gitleaks](https://img.shields.io/badge/secrets-Gitleaks-orange)](https://github.com/gitleaks/gitleaks)

[![Trivy](https://img.shields.io/badge/scanning-Trivy-orange)](https://github.com/aquasecurity/trivy)

[![Checkov](https://img.shields.io/badge/IaC-Checkov-yellow)](https://www.checkov.io)

[![OWASP ZAP](https://img.shields.io/badge/DAST-OWASP%20ZAP-red)](https://www.zaproxy.org)

[![Security: DevSecOps](https://img.shields.io/badge/security-devsecops-blueviolet)](https://github.com/your-org/your-repo/security)
```

---

## Repository Structure

```
devsecops-pipeline/
├── .github/
│   └── workflows/
│       └── devsecops.yml        # Main pipeline (9 stages)
├── sample-app/
│   ├── Dockerfile               # Demo app (intentional issues for demo)
│   ├── package.json
│   └── src/
│       └── app.js               # Node.js HTTP server
├── terraform/
│   ├── main.tf                  # AWS resources (demo issues for Checkov)
│   └── variables.tf
├── scripts/
│   ├── generate-report.py       # Consolidates SARIF → Markdown report
│   └── lint.sh                  # Run all linters locally
├── semgrep.yml                  # Custom Semgrep rules
├── .checkov.yaml                # Checkov configuration
├── .yamllint.yml                # yamllint configuration
├── .zap-rules.tsv               # OWASP ZAP suppression rules
└── README.md
```

---

## Running Tools Locally

### Prerequisites

```bash
# macOS
brew install hadolint shellcheck

# Python tools
pip install yamllint checkov semgrep

# Gitleaks
brew install gitleaks  # or: go install github.com/gitleaks/gitleaks/v8@latest

# Trivy
brew install trivy  # or: https://aquasecurity.github.io/trivy/latest/getting-started/installation/
```

### Run linters

```bash
bash scripts/lint.sh
```

### Run Semgrep SAST

```bash
semgrep scan --config semgrep.yml --config p/owasp-top-ten .
```

### Run Trivy

```bash
# Dependency scan
trivy fs sample-app/ --severity CRITICAL,HIGH

# IaC scan
trivy config terraform/

# Container scan (requires built image)
docker build -t myapp sample-app/
trivy image myapp --severity CRITICAL
```

### Run Checkov

```bash
checkov -d terraform/ --config-file .checkov.yaml
```

### Run Gitleaks

```bash
gitleaks detect --source=. --log-opts="--full-history" --verbose
```

---

## Cost

**All tools used in this pipeline are free and open-source:**

| Tool | License | Cost |
|------|---------|------|
| Hadolint | GPL-3.0 | Free |
| yamllint | MIT | Free |
| ShellCheck | GPL-3.0 | Free |
| Semgrep OSS | LGPL-2.1 | Free |
| Gitleaks | MIT | Free (OSS repos), paid license for private |
| Trivy | Apache-2.0 | Free |
| Checkov | Apache-2.0 | Free |
| OWASP ZAP | Apache-2.0 | Free |
| GitHub Actions | — | Free for public repos; 2000 min/mo for private |

---

## Contributing

1. Fork this repository
2. Create a feature branch: `git checkout -b feature/add-new-scanner`
3. Make your changes — the pipeline will validate them automatically
4. Open a pull request

---

## License

MIT © 2024 — See [LICENSE](LICENSE) for details.
