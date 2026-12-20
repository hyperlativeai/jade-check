#!/usr/bin/env bash
# Runs jade-cli for the Jade check action. Inputs come from the environment (action.yml). The code never leaves the runner:
# Jade only receives the key check (repository name) and, with an upload key on pushes, the CBOM.
set -uo pipefail

out="${RUNNER_TEMP:-/tmp}/jade"
mkdir -p "$out"
# Text inside a workflow command (::warning ...::text): % and line breaks escaped as GitHub requires, so the text
# stays in its one command and can never start another.
esc() { local s="$1" p='%' cr=$'\r' lf=$'\n'; s="${s//$p/%25}"; s="${s//$cr/%0D}"; printf '%s' "${s//$lf/%0A}"; }
summary() { [ -n "${GITHUB_STEP_SUMMARY:-}" ] && printf '%s\n' "$1" >> "$GITHUB_STEP_SUMMARY"; return 0; }

# on-error: what happens when the check cannot run and so would pass without scanning. fail: the step fails. pass: it
# passes with a warning. auto (default): it fails on a push to the default branch and passes with a warning anywhere
# else, because pull requests from forks get no secrets and must not be blocked. The plan limit is not an error: then
# the check is always skipped with a notice.
on_error="$(printf '%s' "${JADE_ON_ERROR:-auto}" | tr '[:upper:]' '[:lower:]')"
case "$on_error" in
  auto|pass|fail) ;;
  *) echo "::error title=Jade check did not run::$(esc "on-error must be auto, pass or fail, not \"$JADE_ON_ERROR\".")"
     exit 1 ;;
esac
# The default branch, from the event GitHub sends with the run (else DEFAULT_BRANCH from action.yml).
default_branch="$(python3 -c "import json,sys; print((json.load(open(sys.argv[1])).get('repository') or {}).get('default_branch') or '')" "${GITHUB_EVENT_PATH:-}" 2>/dev/null)"
default_branch="${default_branch:-${DEFAULT_BRANCH:-}}"
cannot_run() {
  local why=""
  if [ "$on_error" = fail ]; then
    why="on-error is fail"
  elif [ "$on_error" = auto ] && [ "${GITHUB_EVENT_NAME:-}" = push ] && [ -n "$default_branch" ] \
       && [ "${GITHUB_REF:-}" = "refs/heads/$default_branch" ]; then
    why="this is a push to the default branch (on-error: auto)"
  fi
  if [ -n "$why" ]; then
    echo "::error title=Jade check did not run::$(esc "$1 The check fails because $why.")"
    summary "### Jade check did not run"$'\n\n'"$1"$'\n\n'"The check failed because $why."
    exit 1
  fi
  echo "::warning title=Jade check did not run::$(esc "$1")"
  summary "### Jade check did not run"$'\n\n'"$1"
  exit 0
}

# The compiled jade-cli for this runner (bin/ in the published action), else a jade-cli.pyz (JADE_CLI, or next to
# the action, or the one built in this repository).
case "$(uname -s)-$(uname -m)" in
  Linux-x86_64) plat=linux-x64 ;;
  Linux-aarch64|Linux-arm64) plat=linux-arm64 ;;
  Darwin-arm64) plat=macos-arm64 ;;
  *) plat="" ;;
esac
if [ -n "${JADE_CLI:-}" ]; then
  CLI=(python3 "$JADE_CLI")
elif [ -n "$plat" ] && [ -f "$JADE_ACTION_DIR/bin/jade-cli-$plat" ]; then
  chmod +x "$JADE_ACTION_DIR/bin/jade-cli-$plat" 2>/dev/null || true
  CLI=("$JADE_ACTION_DIR/bin/jade-cli-$plat")
elif [ -f "$JADE_ACTION_DIR/jade-cli.pyz" ]; then
  CLI=(python3 "$JADE_ACTION_DIR/jade-cli.pyz")
elif [ -f "$JADE_ACTION_DIR/../../backend/jade/static/jade-cli.pyz" ]; then
  CLI=(python3 "$JADE_ACTION_DIR/../../backend/jade/static/jade-cli.pyz")
else
  echo "::warning title=Jade check did not run::This runner ($(uname -s) $(uname -m)) is not supported yet. Use runs-on: ubuntu-latest."
  exit 0
fi

# The Jade check needs a Jade key. Before scanning it asks Jade whether the key may run a check now: the free plan
# has a few checks, then asks to subscribe. Only the repository name is sent. When the answer is no, the check
# passes with a notice and does not scan, so a pull request is never blocked by the plan. Any other problem with the
# key check (no key, Jade not reachable) goes by on-error.
# The pull request comment: one Jade comment per pull request, edited on every run. Never fails the check.
on_pr() { [ "${JADE_PR_COMMENT:-true}" = "true" ] && [ -n "${GITHUB_TOKEN:-}" ] && [ "${GITHUB_EVENT_NAME:-}" = "pull_request" ]; }
comment() {
  on_pr || return 0
  "${CLI[@]}" comment --body "$1" ${2:+$2} 2> "$out/comment.err" \
    || echo "::warning title=Jade::Could not post the pull request comment. $(tail -1 "$out/comment.err" | tr -d '\r') (needs permissions: pull-requests: write)"
}
"${CLI[@]}" check-key ${JADE_SERVER:+--server "$JADE_SERVER"} > "$out/plan.json" 2> "$out/plan.err"
plan=$?
msg="$(python3 -c "import json,sys; print(json.load(open(sys.argv[1])).get('message',''))" "$out/plan.json" 2>/dev/null)"
case $plan in
  0) echo "$msg" ;;
  3) echo "::notice title=Jade check: subscribe to continue::$(esc "$msg")"
     summary "### Jade check skipped"$'\n\n'"$msg"
     printf '### Jade check skipped\n\n%s\n' "$msg" > "$out/pr.md"; comment "$out/pr.md"
     exit 0 ;;
  *) cannot_run "${msg:-Could not check the Jade key.}" ;;
esac

path="${JADE_PATH:-.}"
if [ "${JADE_DEEP:-false}" = "true" ] && [ -z "${BASE_REF:-}" ]; then
  echo "Jade: the deep scan runs on pull requests only, on the changed files. This run uses the rule checks only."
fi
prefix="${path#./}"; prefix="${prefix%/}"; [ "$prefix" = "." ] && prefix=""
# fail-on: the action input when set, else fail_on in .jade.yml, else high.
args=(scan "$path" -o "$out/jade.cbom.cdx.json" --sarif "$out/jade.sarif" --github --json -q
      --name "${GITHUB_REPOSITORY:-project}" --pr-comment "$out/pr.md")
[ -n "${JADE_FAIL_ON:-}" ] && args+=(--fail-on "$JADE_FAIL_ON")
[ -n "$prefix" ] && args+=(--path-prefix "$prefix")

if [ "${JADE_CHANGED_ONLY:-true}" = "true" ] && [ -n "${BASE_REF:-}" ]; then
  if git diff --name-only --diff-filter=AMR "origin/$BASE_REF...HEAD" > "$out/changed.all" 2>/dev/null; then
    if [ -n "$prefix" ]; then
      grep "^$prefix/" "$out/changed.all" | sed "s#^$prefix/##" > "$out/changed.txt" || true
    else
      cp "$out/changed.all" "$out/changed.txt"
    fi
    n=$(wc -l < "$out/changed.txt" | tr -d ' ')
    echo "Jade: checking $n changed $([ "$n" = 1 ] && echo file || echo files) against $BASE_REF."
    args+=(--only-files "$out/changed.txt")
    # Opt-in deep scan (deep-scan: "true"): only these changed files are sent to Jade for the Jade model's review.
    [ "${JADE_DEEP:-false}" = "true" ] && args+=(--deep ${JADE_SERVER:+--server "$JADE_SERVER"})
  else
    echo "::notice title=Jade::Could not list the pull request's changed files (use actions/checkout with fetch-depth: 0). Checking the whole folder."
  fi
fi

"${CLI[@]}" "${args[@]}" > "$out/stdout.txt"
code=$?
# Pass on only the CLI's line notes (::error, ::warning, ::notice, with or without properties), never any other
# workflow command. Carriage returns are dropped first: the runner would treat one as a line break.
tr -d '\r' < "$out/stdout.txt" | LC_ALL=C grep -E '^::(error|warning|notice)( .*)?::' || true
json="$(sed -n '/^{/,$p' "$out/stdout.txt")"
get() { printf '%s' "$json" | python3 -c "import json,sys; print(json.load(sys.stdin).get('$1', ''))" 2>/dev/null; }
{
  echo "findings=$(get reported)"
  echo "failed=$(get failed)"
  echo "sarif=$out/jade.sarif"
  echo "cbom=$out/jade.cbom.cdx.json"
} >> "${GITHUB_OUTPUT:-/dev/null}"

# Comment on the pull request. With no findings, only edit an earlier Jade comment (so a fixed pull request shows
# the all-clear) and never start a new one, to keep clean pull requests quiet.
if [ -f "$out/pr.md" ]; then
  if [ "$(get reported)" = "0" ]; then comment "$out/pr.md" --only-update; else comment "$out/pr.md"; fi
elif [ $code -ne 0 ]; then
  echo "::warning title=Jade::$(esc "$(tail -3 "$out/stdout.txt" | tr -d '\r')")"
fi

# With an upload key, a push to the default branch also saves the whole repository's result to the Jade account.
# Only the CBOM is sent. A failed upload is a warning: it never changes whether the check passes.
if [ -n "${JADE_KEY:-}" ] && [ "${GITHUB_EVENT_NAME:-}" = "push" ] && [ "${GITHUB_REF_NAME:-}" = "${DEFAULT_BRANCH:-}" ]; then
  if "${CLI[@]}" scan "$path" -o "$out/upload.cbom.cdx.json" --upload --json -q \
       --name "${GITHUB_REPOSITORY:-project}" ${JADE_SERVER:+--server "$JADE_SERVER"} > "$out/upload.json" 2> "$out/upload.err"; then
    up="$(cat "$out/upload.json")"
    grade="$(printf '%s' "$up" | python3 -c "import json,sys; print((json.load(sys.stdin).get('upload') or {}).get('grade') or '')" 2>/dev/null)"
    echo "grade=$grade" >> "${GITHUB_OUTPUT:-/dev/null}"
    echo "Jade: saved to your Jade account, grade ${grade:-?}."
    [ -n "${GITHUB_STEP_SUMMARY:-}" ] && printf '\nSaved to your Jade account: grade **%s**. Open Jade to see it in your scan list.\n' "${grade:-?}" >> "$GITHUB_STEP_SUMMARY"
  else
    msg="$(tail -1 "$out/upload.err" | tr -d '\r')"
    echo "::warning title=Jade::Could not save the result to Jade. ${msg:-}"
  fi
elif [ -n "${JADE_KEY:-}" ]; then
  echo "Jade: results are saved to Jade on pushes to ${DEFAULT_BRANCH:-the default branch}, not on pull requests."
fi

exit $code
