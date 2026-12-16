# Jade check

Finds quantum-vulnerable and weak cryptography in your pull requests, such as RSA, ECC, MD5, SHA-1 and short keys.
It comments on the pull request, marks each finding on its line, and can block the merge.

**Rule checks run on the GitHub runner, and your code stays there.** Findings from the free check are rule checks. The
Jade model's deeper review is opt-in (`deep-scan: "true"`) and sends only the pull request's changed files, never files
that look like secrets. See
[What Jade receives](#what-jade-receives) for the exact list.

Readiness assessment and guidance only.

## Set up in 3 steps

1. Sign in at [jade.hyperlative.ai](https://jade.hyperlative.ai), open **Settings, GitHub check**, and create your Jade key.
2. In your repository, open **Settings, Secrets and variables, Actions**, and add it as a secret named `JADE_KEY`.
3. Add this file as `.github/workflows/jade-check.yml`:

```yaml
name: Jade check
on:
  pull_request:
  push:
    branches: [main]

permissions:
  contents: read
  pull-requests: write   # one Jade comment on each pull request

jobs:
  jade:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v5
        with:
          fetch-depth: 0   # lets Jade check only the files a pull request changes
      - uses: Hyper-lative/jade-check@v1
        with:
          jade-key: ${{ secrets.JADE_KEY }}
```

Open a pull request and the Jade check runs.

## What you get

- **A comment on the pull request** with each rule-check finding, where it is and how to fix it. Jade edits the same comment on
  every push, so the pull request does not fill up with comments.
- **Notes on the changed lines** and a summary on the run page.
- **A failed check** when a finding is at or above `fail-on` (default `high`). Make the check required in branch
  protection to block the merge.
- **Your results in Jade**: each push to the default branch saves the repository's grade to your Jade account.

## What Jade receives

| When | What is sent to Jade | Never sent |
|---|---|---|
| Every run (key check) | Your Jade key, the repository name (`owner/repo`), the jade-cli version | Code, file names |
| Pushes to the default branch (saves the result to your Jade account) | The CBOM: the repository name; for each algorithm found its name, key size, library, protocol, usage, severity, whether it is quantum-vulnerable, how often it occurs, and **file paths with line numbers**; for libraries the package name, version, post-quantum support and manifest file paths; for certificates the subject, issuer, validity dates, key and signature algorithm and file path; private key files by location only (never opened) | File contents, code |
| Only with `deep-scan: "true"`, on pull requests | The **full contents of the pull request's changed files** (at most 25 files, 3.5 MB together), to be reviewed by the Jade model. They are scanned in a temporary folder and deleted at once; the comment and run summary list exactly which files were sent, and name any changed files left out because they look like secrets | Files that did not change; changed files that look like secrets: key and keystore files, `.env` and credentials files, Terraform state, and files that hold a private key or a well-known access token (the rule checks still cover them on the runner) |

The secret-file check is a safeguard, not a full secret scanner: a password typed into ordinary code is not recognised.

The pull request comment and line notes are written to GitHub with GitHub's own job token, which Jade never receives.

## GitHub permissions

| Permission | Why |
|---|---|
| `contents: read` | To check out the code on the runner |
| `pull-requests: write` | To post one Jade comment and edit it on each push |
| `security-events: write` | Only if you turn on `upload-sarif` (Security tab) |

## Plan

The free plan includes 10 checks. After that the check passes with a notice and does not scan, so a pull request is
never blocked by the plan. Paid plans are coming soon.

## Options

| Input | Default | What it does |
|---|---|---|
| `jade-key` | (required) | Your Jade key, from a secret. |
| `fail-on` | `high`, or `fail-on` in `.jade.yml` | Fail at this severity or above: `critical`, `high`, `medium`, `low`, `info` or `none`. |
| `changed-only` | `true` | On pull requests, report only on the files the pull request changes. |
| `path` | `.` | Folder to scan. |
| `pr-comment` | `true` | Post the Jade comment on the pull request. |
| `deep-scan` | `false` | Also send the pull request's changed files to the Jade API for the Jade model's review (see above). |
| `upload-sarif` | `false` | Also send results to the Security tab (public repositories, or GitHub Advanced Security; needs `security-events: write`). |

Outputs: `findings`, `failed`, `sarif`, `cbom` and `grade`.

## Team settings: `.jade.yml`

Put this file at the root of the scanned folder:

```yaml
fail-on: high            # critical, high, medium, low, info or none
ignore:                  # folders or files Jade does not report on
  - tests/
  - "**/vendor/**"
accept:                  # findings your team has reviewed and accepted
  - rule: py.hashlib.weak       # the rule shown next to each finding
    file: app/cache.py          # optional
    reason: Cache key, not used for security
```

Accepted findings and ignored paths are counted in the comment, so nothing is hidden silently.

## Run it on your computer

Download the program for your computer from `bin/`: `jade-cli-macos-arm64` (Mac with Apple silicon),
`jade-cli-linux-x64` or `jade-cli-linux-arm64`. Nothing else to install.

```bash
chmod +x jade-cli-macos-arm64
xattr -d com.apple.quarantine jade-cli-macos-arm64   # Mac only, if macOS says it cannot check the app
./jade-cli-macos-arm64 login                 # paste your Jade key once
./jade-cli-macos-arm64 scan ./my-service     # a table of findings, worst first
```

## Runners

GitHub-hosted Linux runners (`ubuntu-latest`, `ubuntu-24.04-arm`) and Apple silicon macOS runners. Windows runners
are not supported yet.

## Support

Questions: reach out through [jade.hyperlative.ai](https://jade.hyperlative.ai).

© 2026 Hyperlative. All rights reserved.
