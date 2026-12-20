<p align="center">
  <a href="https://jade.hyperlative.ai">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="assets/jadecheck-logo-dark.svg">
      <img src="assets/jadecheck-logo-light.svg" alt="JadeCheck" width="340">
    </picture>
  </a>
</p>

<p align="center">
  <a href="https://hyperlative.ai">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="assets/by-hyperlative-dark.svg">
      <img src="assets/by-hyperlative-light.svg" alt="by Hyperlative" height="20">
    </picture>
  </a>
</p>

<h3 align="center">Quantum-vulnerable cryptography, marked on the line where it lives.</h3>

<p align="center">
  <a href="https://github.com/marketplace/actions/jadecheck"><img src="https://img.shields.io/badge/GitHub_Marketplace-JadeCheck-1F5E3B?logo=github&logoColor=F4F1EA" alt="GitHub Marketplace: JadeCheck"></a>
  <a href="https://github.com/hyperlativeai/jade-check/tree/v1"><img src="https://img.shields.io/badge/uses-jade--check%40v1-0E0D0C" alt="Version v1"></a>
  <a href="#plan"><img src="https://img.shields.io/badge/free_plan-10_checks-1F5E3B" alt="Free plan: 10 checks"></a>
  <a href="#runners"><img src="https://img.shields.io/badge/runners-Linux_%7C_macOS-0E0D0C" alt="Runners: Linux and macOS"></a>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/hero-dark.svg">
    <img src="assets/hero-light.svg" alt="JadeCheck scans a pull request, marks an RSA-2048 key on line 10 with a suggested fix, then shows the ML-KEM-768 change as already post-quantum" width="100%">
  </picture>
</p>

JadeCheck finds quantum-vulnerable and weak cryptography in your pull requests, such as RSA, ECC, MD5, SHA-1 and short
keys. It comments on the pull request, marks each finding on its line, and can block the merge.

> [!NOTE]
> **Rule checks run on the GitHub runner, and your code stays there.** Findings from the free check are rule checks.
> The Jade model's deeper review is opt-in (`deep-scan: "true"`) and sends only the pull request's changed files, never
> files that look like secrets. See [What Jade receives](#what-jade-receives) for the exact list.

<p align="center"><b>Readiness assessment and guidance only.</b></p>

<br>

## Set up in 3 steps

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/loop-setup-dark.gif">
    <img src="assets/loop-setup-light.gif" alt="The three set-up steps: create your Jade key, add it as the JADE_KEY secret, add the workflow file" width="720">
  </picture>
</p>

1. Sign in at [jade.hyperlative.ai](https://jade.hyperlative.ai), open **Settings, GitHub check**, and create your Jade key.
2. In your repository, open **Settings, Secrets and variables, Actions**, and add it as a secret named `JADE_KEY`.
3. Add this file as `.github/workflows/jade-check.yml`:

```yaml
name: JadeCheck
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
      - uses: hyperlativeai/jade-check@v1
        with:
          jade-key: ${{ secrets.JADE_KEY }}
```

Open a pull request and JadeCheck runs.

> [!TIP]
> **Pin actions to a full commit SHA.** A tag such as `v1` can be moved to other code; a commit SHA cannot. For
> supply-chain safety, pin JadeCheck and checkout to the commit of a release and keep the version in a comment:
>
> ```yaml
>       - uses: actions/checkout@fbc6f3992d24b796d5a048ff273f7fcc4a7b6c09 # v5.1.0
>       - uses: hyperlativeai/jade-check@7fa28b1fb4efe9f14bd4a8d1b2c2861dcffa4fa4 # v1.0.1
> ```
>
> `git ls-remote --tags https://github.com/hyperlativeai/jade-check` lists the commit of each release. Dependabot
> (`package-ecosystem: github-actions`) keeps pinned SHAs and their version comments up to date.

<br>

## How it looks

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/loop-comment-dark.gif">
    <img src="assets/loop-comment-light.gif" alt="The JadeCheck comment on a pull request, with each finding, where it is and how to fix it, and a note on the changed line" width="720">
  </picture>
</p>
<p align="center"><b>One comment, notes on the lines.</b> Each finding with where it is and how to fix it, edited on every push.</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/loop-grade-dark.gif">
    <img src="assets/loop-grade-light.gif" alt="A readiness grade dial settling on a sample grade" width="720">
  </picture>
</p>
<p align="center"><b>Your grade in Jade.</b> A readiness grade from A to F, with a score out of 100.</p>

<p align="center"><sub>Illustrations use a sample repository and sample values. Findings shown use the rule checks' own wording.</sub></p>

<br>

## What you get

<table>
  <tr>
    <td width="50%" valign="top">
      <img src="assets/icons/comment.svg" width="36" alt=""><br>
      <b>A comment on the pull request</b><br>
      Each rule-check finding, where it is and how to fix it. Jade edits the same comment on every push, so the pull
      request does not fill up with comments.
    </td>
    <td width="50%" valign="top">
      <img src="assets/icons/line.svg" width="36" alt=""><br>
      <b>Notes on the changed lines</b><br>
      Each finding is marked on its line, and the run page carries a summary.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <img src="assets/icons/merge.svg" width="36" alt=""><br>
      <b>A failed check</b><br>
      When a finding is at or above <code>fail-on</code> (default <code>high</code>). Make the check required in branch
      protection to block the merge.
    </td>
    <td width="50%" valign="top">
      <img src="assets/icons/grade.svg" width="36" alt=""><br>
      <b>Your results in Jade</b><br>
      Each push to the default branch saves the repository's grade to your Jade account.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <img src="assets/icons/runner.svg" width="36" alt=""><br>
      <b>Rule checks on the runner</b><br>
      Rule checks run on the GitHub runner, and your code stays there. The Jade model's deeper review is opt-in.
    </td>
    <td width="50%" valign="top">
      <img src="assets/icons/cli.svg" width="36" alt=""><br>
      <b>The same check on your computer</b><br>
      <code>jade-cli</code> for Mac with Apple silicon and for Linux. Nothing else to install.
    </td>
  </tr>
</table>

<br>

## What Jade receives

| When | What is sent to Jade | Never sent |
|---|---|---|
| Every run (key check) | Your Jade key, the repository name (`owner/repo`), the jade-cli version | Code, file names |
| Pushes to the default branch (saves the result to your Jade account) | The CBOM: the repository name; for each algorithm found its name, key size, library, protocol, usage, severity, whether it is quantum-vulnerable, how often it occurs, and **file paths with line numbers**; for libraries the package name, version, post-quantum support and manifest file paths; for certificates the subject, issuer, validity dates, key and signature algorithm and file path; private key files by location only (never opened) | File contents, code |
| Only with `deep-scan: "true"`, on pull requests | The **full contents of the pull request's changed files** (at most 25 files, 3.5 MB together), to be reviewed by the Jade model. They are scanned in a temporary folder and deleted at once; the comment and run summary list exactly which files were sent, and name any changed files left out because they look like secrets | Files that did not change; changed files that look like secrets: key and keystore files, `.env` and credentials files, Terraform state, and files that hold a private key or a well-known access token (the rule checks still cover them on the runner) |

> [!IMPORTANT]
> The secret-file check is a safeguard, not a full secret scanner: a password typed into ordinary code is not
> recognised.

The pull request comment and line notes are written to GitHub with GitHub's own job token, which Jade never receives.

## GitHub permissions

| Permission | Why |
|---|---|
| `contents: read` | To check out the code on the runner |
| `pull-requests: write` | To post one Jade comment and edit it on each push |
| `security-events: write` | Only if you turn on `upload-sarif` (Security tab) |

## Plan

The free plan includes 10 checks. After that the check passes with a notice and does not scan, so a pull request is
never blocked by the plan, whatever `on-error` says. Paid plans are coming soon.

## Options

| Input | Default | What it does |
|---|---|---|
| `jade-key` | (required) | Your Jade key, from a secret. |
| `fail-on` | `high`, or `fail-on` in `.jade.yml` | Fail at this severity or above: `critical`, `high`, `medium`, `low`, `info` or `none`. |
| `on-error` | `auto` | What happens when the check cannot run: `auto`, `pass` or `fail` (see [below](#when-the-check-cannot-run)). |
| `changed-only` | `true` | On pull requests, report only on the files the pull request changes. |
| `path` | `.` | Folder to scan. |
| `pr-comment` | `true` | Post the Jade comment on the pull request. |
| `deep-scan` | `false` | Also send the pull request's changed files to the Jade API for the Jade model's review (see above). |
| `upload-sarif` | `false` | Also send results to the Security tab (public repositories, or GitHub Advanced Security; needs `security-events: write`). |

Outputs: `findings`, `failed`, `sarif`, `cbom` and `grade`.

## When the check cannot run

If the Jade key check fails (no `JADE_KEY` secret, a wrong key, or Jade cannot be reached), or the runner is not
supported (see [Runners](#runners)), JadeCheck cannot scan. `on-error` decides what happens then:

| `on-error` | What happens |
|---|---|
| `auto` (default) | The check fails on pushes to the default branch. On pull requests and other branches it passes with a warning: pull requests from forks get no secrets, and failing them would block outside contributors. |
| `fail` | The check always fails. Use it when JadeCheck is a required check and pull requests come from branches of the same repository, or go through a merge queue. |
| `pass` | The check always passes with a warning, as before this option existed. |

The plan limit is not an error: with any `on-error`, the check is skipped with a notice (see [Plan](#plan)).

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

<br>

<p align="center">
  <a href="https://hyperlative.ai">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="assets/hyperlative-lockup-paper.svg">
      <img src="assets/hyperlative-lockup-ink.svg" alt="Hyperlative" height="22">
    </picture>
  </a>
</p>

<p align="center"><sub>Readiness assessment and guidance only. © 2026 Hyperlative. All rights reserved.</sub></p>
