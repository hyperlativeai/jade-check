<p align="center">
  <a href="https://hyperlative.ai">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="assets/wardo/hero-dark.jpg">
      <source media="(prefers-color-scheme: light)" srcset="assets/wardo/hero-light.jpg">
      <img src="assets/wardo/hero-dark.jpg" alt="Wardo Check by Hyperlative. Find every weak lock. Before quantum does. An example finding: RSA key generation in Go, marked on line 10 of gateway/session.go, with the suggested move to ML-KEM-768 or ML-DSA-65." width="100%">
    </picture>
  </a>
</p>

<p align="center">
  <a href="https://github.com/marketplace/actions/wardo-check"><img src="https://img.shields.io/badge/GitHub_Marketplace-v1.1.0-2f838b?logo=github&logoColor=faf6ed" alt="GitHub Marketplace: v1.1.0"></a>
  <a href="https://github.com/hyperlativeai/wardo-check/tree/v1"><img src="https://img.shields.io/badge/version-v1-2a271e" alt="Version v1"></a>
  <a href="#plan"><img src="https://img.shields.io/badge/free_plan-10_checks-6d8248" alt="Free plan: 10 checks"></a>
  <a href="#runners"><img src="https://img.shields.io/badge/runners-Linux_%7C_macOS-2a271e" alt="Runners: Linux and macOS"></a>
</p>

<h3 align="center">Quantum-vulnerable cryptography, marked on the line where it lives.</h3>

**Wardo Check** is the GitHub Action for Wardo, the cryptography scanner by Hyperlative. It finds quantum-vulnerable and
weak cryptography in your pull requests, such as RSA, ECC, MD5, SHA-1 and short keys. It comments on the pull request,
marks each finding on its line, and can block the merge.

> [!NOTE]
> **Rule checks run on the GitHub runner, and your code stays there.** Findings from the free check are rule checks.
> The Wardo model's deeper review is opt-in (`deep-scan: "true"`) and sends only the pull request's changed files,
> never files that look like secrets. See [What Wardo receives](#what-wardo-receives) for the exact list.

<p align="center"><b>Readiness assessment and guidance only.</b></p>

<br>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/wardo/strip-1-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="assets/wardo/strip-1-light.svg">
  <img src="assets/wardo/strip-1-dark.svg" alt="" width="100%">
</picture>

## Set up in 3 steps

1. Sign in at [hyperlative.ai](https://hyperlative.ai), open **Settings, GitHub check**, and create your Wardo key.
2. In your repository, open **Settings, Secrets and variables, Actions**, and add the key as a secret named `WARDO_KEY`.
3. Add this file as `.github/workflows/wardo-check.yml`:

```yaml
name: Wardo Check
on:
  pull_request:
  push:
    branches: [main]

permissions:
  contents: read
  pull-requests: write   # one Wardo comment on each pull request

jobs:
  wardo:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v5
        with:
          fetch-depth: 0   # lets Wardo check only the files a pull request changes
      - uses: hyperlativeai/wardo-check@v1
        with:
          wardo-key: ${{ secrets.WARDO_KEY }}
```

Open a pull request and Wardo Check runs.

> [!TIP]
> The secret can have any name; `WARDO_KEY` is a suggestion.

> [!NOTE]
> **Coming from JadeCheck?** Nothing breaks and nothing needs to change. `uses: hyperlativeai/jade-check@v1` keeps
> working, because GitHub sends the old repository name to this one. The `jade-key` input is still accepted (when both
> are set, `wardo-key` is used), and `.jade.yml` is still read when there is no `.wardo.yml`. The programs
> `bin/jade-cli-*` remain as links to `bin/wardo-cli-*`. Move to the new names whenever it suits you. Messages printed
> by the command-line program itself may still use the earlier name in this version.

<br>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/wardo/strip-2-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="assets/wardo/strip-2-light.svg">
  <img src="assets/wardo/strip-2-dark.svg" alt="" width="100%">
</picture>

## How it looks

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/wardo/check-card-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="assets/wardo/check-card-light.svg">
    <img src="assets/wardo/check-card-dark.svg" alt="Animated example of a pull request comment from Wardo Check on a sample repository. The check runs, two findings appear, and the check turns green. Final state: rule checks found 2 findings in the changed files, none at or above high, so the check passed. A Medium finding, RSA key generation (Go), rule go.rsa.generate, at gateway/session.go line 10, with the fix: plan the move to ML-KEM-768 for key establishment or ML-DSA-65 for signatures, and as an interim step use at least 3072-bit keys. A Low finding, Weak hash (Go), rule go.weakhash, at gateway/session.go line 13, with the fix: use SHA-256 or SHA3-256." width="100%">
  </picture>
</p>
<p align="center"><b>One comment, notes on the lines.</b> Each finding with its severity, rule, location and suggested fix,
edited on every push.</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/wardo/scan-loop-dark.gif">
    <source media="(prefers-color-scheme: light)" srcset="assets/wardo/scan-loop-light.gif">
    <img src="assets/wardo/scan-loop-dark.gif" alt="Animation: a scan line passes over the collage while a file is scanned, then a sample readiness grade appears: B, Good, 84 out of 100." width="720">
  </picture>
</p>
<p align="center"><b>Your grade in Wardo.</b> A readiness grade from A to F, with a score out of 100.</p>

<p align="center"><sub>Illustrations use a sample repository and sample values. The findings shown use the rule checks' own
wording.</sub></p>

<br>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/wardo/strip-3-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="assets/wardo/strip-3-light.svg">
  <img src="assets/wardo/strip-3-dark.svg" alt="" width="100%">
</picture>

## What you get

<table>
  <tr>
    <td width="50%" valign="top">
      <picture><source media="(prefers-color-scheme: dark)" srcset="assets/wardo/icons/comment-dark.svg"><img src="assets/wardo/icons/comment-light.svg" width="44" alt=""></picture><br>
      <b>A comment on the pull request</b><br>
      Each rule-check finding, where it is and how to fix it. Wardo edits the same comment on every push, so the pull
      request does not fill up with comments.
    </td>
    <td width="50%" valign="top">
      <picture><source media="(prefers-color-scheme: dark)" srcset="assets/wardo/icons/line-dark.svg"><img src="assets/wardo/icons/line-light.svg" width="44" alt=""></picture><br>
      <b>Notes on the changed lines</b><br>
      Each finding is marked on its line, and the run page carries a summary.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <picture><source media="(prefers-color-scheme: dark)" srcset="assets/wardo/icons/merge-dark.svg"><img src="assets/wardo/icons/merge-light.svg" width="44" alt=""></picture><br>
      <b>A failed check</b><br>
      When a finding is at or above <code>fail-on</code> (default <code>high</code>). Make the check required in branch
      protection to block the merge.
    </td>
    <td width="50%" valign="top">
      <picture><source media="(prefers-color-scheme: dark)" srcset="assets/wardo/icons/grade-dark.svg"><img src="assets/wardo/icons/grade-light.svg" width="44" alt=""></picture><br>
      <b>Your results in Wardo</b><br>
      Each push to the default branch saves the repository's grade to your Wardo account.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <picture><source media="(prefers-color-scheme: dark)" srcset="assets/wardo/icons/runner-dark.svg"><img src="assets/wardo/icons/runner-light.svg" width="44" alt=""></picture><br>
      <b>Rule checks on the runner</b><br>
      Rule checks run on the GitHub runner, and your code stays there. The Wardo model's deeper review is opt-in.
    </td>
    <td width="50%" valign="top">
      <picture><source media="(prefers-color-scheme: dark)" srcset="assets/wardo/icons/cli-dark.svg"><img src="assets/wardo/icons/cli-light.svg" width="44" alt=""></picture><br>
      <b>The same check on your computer</b><br>
      A command-line program for Mac with Apple silicon and for Linux. Nothing else to install.
    </td>
  </tr>
</table>

<br>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/wardo/strip-4-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="assets/wardo/strip-4-light.svg">
  <img src="assets/wardo/strip-4-dark.svg" alt="" width="100%">
</picture>

## What Wardo receives

| When | What is sent to Wardo | Never sent |
|---|---|---|
| Every run (key check) | Your Wardo key, the repository name (`owner/repo`), the version of the command-line program | Code, file names |
| Pushes to the default branch (saves the result to your Wardo account) | The CBOM: the repository name; for each algorithm found its name, key size, library, protocol, usage, severity, whether it is quantum-vulnerable, how often it occurs, and **file paths with line numbers**; for libraries the package name, version, post-quantum support and manifest file paths; for certificates the subject, issuer, validity dates, key and signature algorithm and file path; private key files by location only (never opened) | File contents, code |
| Only with `deep-scan: "true"`, on pull requests | The **full contents of the pull request's changed files** (at most 25 files, 3.5 MB together), to be reviewed by the Wardo model. They are scanned in a temporary folder and deleted at once; the comment and run summary list exactly which files were sent, and name any changed files left out because they look like secrets | Files that did not change; changed files that look like secrets: key and keystore files, `.env` and credentials files, Terraform state, and files that hold a private key or a well-known access token (the rule checks still cover them on the runner) |

> [!IMPORTANT]
> The secret-file check is a safeguard, not a full secret scanner: a password typed into ordinary code is not
> recognised.

The pull request comment and line notes are written to GitHub with GitHub's own job token, which Wardo never receives.

### GitHub permissions

| Permission | Why |
|---|---|
| `contents: read` | To check out the code on the runner |
| `pull-requests: write` | To post one Wardo comment and edit it on each push |
| `security-events: write` | Only if you turn on `upload-sarif` (Security tab) |

<br>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/wardo/strip-5-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="assets/wardo/strip-5-light.svg">
  <img src="assets/wardo/strip-5-dark.svg" alt="" width="100%">
</picture>

## Plan and options

### Plan

The free plan includes 10 checks. After that the check passes with a notice and does not scan, so a pull request is
never blocked by the plan. Paid plans are coming soon.

### Options

| Input | Default | What it does |
|---|---|---|
| `wardo-key` | (required) | Your Wardo key, from a secret. The earlier name `jade-key` is still accepted. |
| `fail-on` | `high`, or `fail-on` in `.wardo.yml` | Fail at this severity or above: `critical`, `high`, `medium`, `low`, `info` or `none`. |
| `changed-only` | `true` | On pull requests, report only on the files the pull request changes. |
| `path` | `.` | Folder to scan. |
| `pr-comment` | `true` | Post the Wardo comment on the pull request. |
| `deep-scan` | `false` | Also send the pull request's changed files to the Wardo API for the Wardo model's review (see above). |
| `upload-sarif` | `false` | Also send results to the Security tab (public repositories, or GitHub Advanced Security; needs `security-events: write`). |

Outputs: `findings`, `failed`, `sarif`, `cbom` and `grade`.

### Team settings: `.wardo.yml`

Put this file at the root of the scanned folder. A `.jade.yml` from JadeCheck is still read when there is no
`.wardo.yml`; rename it whenever it suits you.

```yaml
fail-on: high            # critical, high, medium, low, info or none
ignore:                  # folders or files Wardo does not report on
  - tests/
  - "**/vendor/**"
accept:                  # findings your team has reviewed and accepted
  - rule: py.hashlib.weak       # the rule shown next to each finding
    file: app/cache.py          # optional
    reason: Cache key, not used for security
```

Accepted findings and ignored paths are counted in the comment, so nothing is hidden silently.

<br>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/wardo/strip-6-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="assets/wardo/strip-6-light.svg">
  <img src="assets/wardo/strip-6-dark.svg" alt="" width="100%">
</picture>

## Run it on your computer

Download the program for your computer from [`bin/`](bin/): `wardo-cli-macos-arm64` (Mac with Apple silicon),
`wardo-cli-linux-x64` or `wardo-cli-linux-arm64`. Nothing else to install. Checksums are in
[`bin/SHA256SUMS`](bin/SHA256SUMS).

```bash
chmod +x wardo-cli-macos-arm64
xattr -d com.apple.quarantine wardo-cli-macos-arm64   # Mac only, if macOS says it cannot check the app
./wardo-cli-macos-arm64 login                 # paste your Wardo key once
./wardo-cli-macos-arm64 scan ./my-service     # a table of findings, worst first
```

### Runners

GitHub-hosted Linux runners (`ubuntu-latest`, `ubuntu-24.04-arm`) and Apple silicon macOS runners. Windows runners
are not supported yet.

### Support

Questions: reach out through [hyperlative.ai](https://hyperlative.ai).

<br>

<p align="center">
  <a href="https://hyperlative.ai">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="assets/hyperlative-lockup-paper.svg">
      <img src="assets/hyperlative-lockup-ink.svg" alt="Hyperlative" height="22">
    </picture>
  </a>
</p>

<p align="center"><sub>Wardo gives readiness assessment and guidance only. © 2026 Hyperlative. All rights reserved.</sub></p>
