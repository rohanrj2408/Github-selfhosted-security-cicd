# GitHub Actions CI/CD — Self-Hosted Runners + Security Scanning

An advanced GitHub Actions setup around a small containerised service:

- **EC2 self-hosted runners** (provisioned with Terraform) for the build and
  deploy jobs
- **Layered security scanning** — CodeQL (SAST), Trivy (image + filesystem),
  Gitleaks (secrets), and pip-audit (dependency CVEs), all reporting into the
  GitHub **Security** tab
- **Environment-specific deployments** (dev / staging / production) on every push,
  using GitHub Environments, OIDC to AWS, ECR, and SSM

The app itself — a tiny FastAPI "slugifier" — is just something real for the
pipeline to build, scan, and ship.

[![CI](https://github.com/dnyaneshwar2408/gha-selfhosted-security-cicd/actions/workflows/ci.yml/badge.svg)](https://github.com/dnyaneshwar2408/gha-selfhosted-security-cicd/actions/workflows/ci.yml)
[![CodeQL](https://github.com/dnyaneshwar2408/gha-selfhosted-security-cicd/actions/workflows/codeql.yml/badge.svg)](https://github.com/dnyaneshwar2408/gha-selfhosted-security-cicd/actions/workflows/codeql.yml)

> Replace `dnyaneshwar2408/gha-selfhosted-security-cicd` in the badges with your repo.

## Workflows

| Workflow      | Runs on        | Does                                                        |
|---------------|----------------|-------------------------------------------------------------|
| `ci.yml`      | hosted + self  | lint, test, pip-audit, Dockerfile lint; build + Trivy image scan on the self-hosted runner |
| `security.yml`| hosted         | Trivy filesystem scan + Gitleaks secret scan                |
| `codeql.yml`  | hosted         | CodeQL SAST (push/PR + weekly)                              |
| `cd.yml`      | self-hosted    | environment-specific deploy via OIDC → ECR → SSM            |

Everything that doesn't need infrastructure runs on GitHub-hosted runners, so a
fresh clone goes green immediately. The build/scan-image and deploy jobs are
gated behind the `SELF_HOSTED_ENABLED` repo variable, so they don't sit queued
until you've actually stood up a runner.

## A note on supply-chain safety

Trivy is installed from its pinned `v0.71.2` release instead of the
`aquasecurity/trivy-action` wrapper — that action's tags were force-pushed to
malicious commits in a **March 2026 supply-chain attack**, so this repo doesn't
take a dependency on it. Dependabot is configured to keep the remaining
first-party actions patched.

## Layout

```
.
├── app/                        # FastAPI service + tests + Dockerfile
├── .github/
│   ├── workflows/              # ci, cd, codeql, security
│   └── dependabot.yml
├── infra/runner/               # Terraform: the EC2 self-hosted runner
└── docs/RUNNER_SETUP.md        # full wiring guide
```

## Quickstart

Push it and watch the hosted jobs run:

```bash
git init
git add .
git commit -m "GitHub Actions CI/CD with self-hosted runners and security scanning"
git branch -M main
git remote add origin https://github.com/<your-username>/gha-selfhosted-security-cicd.git
git push -u origin main
```

Then follow **[docs/RUNNER_SETUP.md](docs/RUNNER_SETUP.md)** to provision the EC2
runner (`infra/runner`), flip `SELF_HOSTED_ENABLED=true`, and wire the AWS OIDC
role, ECR repo, and GitHub Environments for deploys.

## The app on its own

```bash
cd app
pip install -r requirements-dev.txt
pytest                       # 9 tests
uvicorn app.main:app --reload
curl -X POST localhost:8000/slugify -H 'Content-Type: application/json' \
  -d '{"text":"Deploy on every push!"}'
# {"original":"Deploy on every push!","slug":"deploy-on-every-push"}
```

## Versions

- Actions pinned to current majors: `checkout@v6`, `setup-python@v6`,
  `codeql-action@v3`, `configure-aws-credentials@v4`, `amazon-ecr-login@v2`,
  `hadolint-action@v3.1.0`.
- Trivy `v0.71.2` (pinned install). Terraform `>= 1.6`, AWS provider `~> 6.0`.
- Python deps pinned in `app/requirements*.txt`.

## License

MIT — see [LICENSE](LICENSE).
