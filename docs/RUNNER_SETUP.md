# Setup Guide

The workflows run green on a fresh push without any of this — the test, audit,
Dockerfile-lint, CodeQL, and Trivy/secret-scan jobs all run on GitHub-hosted
runners. The **build/scan-image** and **deploy** jobs are gated behind a repo
variable so they don't sit queued until you've actually provisioned a runner.

Turn the advanced parts on in two phases.

## Phase 1 — the self-hosted runner

1. **Provision it** (from `infra/runner`):
   ```bash
   cd infra/runner
   cp terraform.tfvars.example terraform.tfvars
   # edit: github_owner, github_repo, and a FRESH github_runner_token
   terraform init
   terraform apply
   ```
   The instance installs Docker, downloads the latest Actions runner, and
   registers itself with the labels `build,deploy`. Within a minute it shows up
   under *Settings → Actions → Runners* as online.

2. **Flip the gate** — add a repository **variable** (Settings → Secrets and
   variables → Actions → Variables):
   ```
   SELF_HOSTED_ENABLED = true
   ```
   Now the `build-and-scan` (CI) and `deploy` (CD) jobs will schedule onto your
   runner.

To get a token without the UI:
```bash
gh api -X POST repos/<owner>/<repo>/actions/runners/registration-token --jq .token
```

## Phase 2 — environment-specific deploys

The CD workflow assumes an AWS role via OIDC, pushes to ECR, and rolls the
container out to EC2 via SSM. Wire these up once:

1. **OIDC provider + role** — add GitHub's OIDC provider to IAM
   (`token.actions.githubusercontent.com`) and create a role its workflows can
   assume. The role needs ECR push and `ssm:SendCommand` permissions, with a
   trust policy scoped to your repo.

2. **ECR repository** — create one (e.g. `slugifier`).

3. **Target instances** — tag the EC2 hosts that should receive each environment
   with `Role=app-dev` / `Role=app-staging` / `Role=app-production`, and give
   them the SSM agent + an instance role with `AmazonSSMManagedInstanceCore`.

4. **GitHub Environments** — create `dev`, `staging`, and `production` (Settings →
   Environments). On `production`, add **Required reviewers** so prod deploys
   pause for approval. For each environment set these **variables**:

   | Variable              | Example                                             |
   |-----------------------|-----------------------------------------------------|
   | `AWS_REGION`          | `ap-south-1`                                         |
   | `AWS_DEPLOY_ROLE_ARN` | `arn:aws:iam::<acct>:role/github-deploy`             |
   | `ECR_REPOSITORY`      | `slugifier`                                          |

## How deploys trigger

- **Push to `main`** → deploys to **dev** automatically.
- **Actions → CD → Run workflow** → pick `dev`, `staging`, or `production`.
  Production waits on its required-reviewer approval before the deploy job runs.

## Notes on the security scanning

- **Trivy** is installed from its pinned `v0.71.2` release rather than via the
  `trivy-action` wrapper, whose tags were force-pushed to malicious commits in a
  March 2026 supply-chain attack. Results upload to the **Security** tab as SARIF.
- **CodeQL** runs SAST on the Python code, on every push/PR and weekly.
- **Gitleaks** scans the full git history for secrets.
- **pip-audit** checks dependencies against known CVEs.
- **Dependabot** keeps the Actions, pip, Docker, and Terraform dependencies
  patched.
