#!/usr/bin/env bash
# Runs jade-cli for the Jade check action. Inputs come from the environment (action.yml). The code never leaves the runner:
# Jade only receives the key check (repository name) and, with an upload key on pushes, the CBOM.
set -uo pipefail

out="${RUNNER_TEMP:-/tmp}/jade"
mkdir -p "$out"
# Text inside a workflow command (::warning ...::text): % and line breaks escaped as GitHub requires, so the text
# stays in its one command and can never start another.
esc() { local s="$1" p='%' cr=$'\r' lf=$'\n'; s="${s//$p/%25}"; s="${s//$cr/%0D}"; printf '%s' "${s//$lf/%0A}"; }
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
# passes with a notice and does not scan, so a pull request is never blocked by the plan.
summary() { [ -n "${GITHUB_STEP_SUMMARY:-}" ] && printf '%s\n' "$1" >> "$GITHUB_STEP_SUMMARY"; return 0; }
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
  *) echo "::warning title=Jade check did not run::$(esc "${msg:-Could not check the Jade key.}")"
     summary "### Jade check did not run"$'\n\n'"${msg:-Could not check the Jade key.}"
     exit 0 ;;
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
