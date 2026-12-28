#!/usr/bin/env bash
# Runs wardo-cli for the Wardo Check action. Inputs come from the environment (action.yml). The code never leaves the
# runner: Wardo only receives the key check (repository name) and, with a key on pushes to the default branch, the CBOM.
#
# Backwards compatibility (Wardo Check was called JadeCheck before 1.1.0):
# - the key comes from the wardo-key input, else the older jade-key input (action.yml passes it as JADE_KEY);
# - settings come from .wardo.yml in the scanned folder, else the older .jade.yml;
# - the programs in bin/ are wardo-cli-<platform>; bin/jade-cli-<platform> remain as links to them;
# - output file names (jade.sarif, jade.cbom.cdx.json), the code scanning category and the pull request comment
#   marker are unchanged, so existing workflows, code scanning history and earlier comments carry on as before.
# The variables between action.yml and this script keep their JADE_ names (JADE_PATH, JADE_KEY, ...).
set -uo pipefail

out="${RUNNER_TEMP:-/tmp}/jade"
mkdir -p "$out"
ACTION_DIR="${JADE_ACTION_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}"
# WARDO_SERVER (or the older JADE_SERVER) in the workflow's env points the check at another Wardo server.
server="${WARDO_SERVER:-${JADE_SERVER:-}}"
# The compiled wardo-cli for this runner (bin/ in the published action), else a .pyz build (WARDO_CLI or JADE_CLI,
# or next to the action, or the one built in this repository).
case "$(uname -s)-$(uname -m)" in
  Linux-x86_64) plat=linux-x64 ;;
  Linux-aarch64|Linux-arm64) plat=linux-arm64 ;;
  Darwin-arm64) plat=macos-arm64 ;;
  *) plat="" ;;
esac
pyz="${WARDO_CLI:-${JADE_CLI:-}}"
bin=""
if [ -n "$plat" ]; then
  for name in "wardo-cli-$plat" "jade-cli-$plat"; do
    if [ -f "$ACTION_DIR/bin/$name" ]; then bin="$ACTION_DIR/bin/$name"; break; fi
  done
fi
if [ -n "$pyz" ]; then
  CLI=(python3 "$pyz")
elif [ -n "$bin" ]; then
  chmod +x "$bin" 2>/dev/null || true
  CLI=("$bin")
elif [ -f "$ACTION_DIR/wardo-cli.pyz" ]; then
  CLI=(python3 "$ACTION_DIR/wardo-cli.pyz")
elif [ -f "$ACTION_DIR/jade-cli.pyz" ]; then
  CLI=(python3 "$ACTION_DIR/jade-cli.pyz")
elif [ -f "$ACTION_DIR/../../backend/jade/static/wardo-cli.pyz" ]; then
  CLI=(python3 "$ACTION_DIR/../../backend/jade/static/wardo-cli.pyz")
elif [ -f "$ACTION_DIR/../../backend/jade/static/jade-cli.pyz" ]; then
  CLI=(python3 "$ACTION_DIR/../../backend/jade/static/jade-cli.pyz")
else
  echo "::warning title=Wardo Check did not run::This runner ($(uname -s) $(uname -m)) is not supported yet. Use runs-on: ubuntu-latest."
  exit 0
fi
[ -n "${WARDO_DEBUG:-}" ] && echo "Wardo Check: using ${CLI[*]}"

path="${JADE_PATH:-.}"
# Settings file: .wardo.yml first, then the older .jade.yml. With neither, the program uses its own default.
config=""
if [ -f "$path/.wardo.yml" ]; then
  config="$path/.wardo.yml"
elif [ -f "$path/.jade.yml" ]; then
  config="$path/.jade.yml"
fi
[ -n "${WARDO_DEBUG:-}" ] && echo "Wardo Check: settings file ${config:-none}"

# Before scanning, Wardo Check asks Wardo whether the key may run a check now: the free plan has a few checks, then
# asks to subscribe. Only the repository name is sent. When the answer is no, the check passes with a notice and does
# not scan, so a pull request is never blocked by the plan.
summary() { [ -n "${GITHUB_STEP_SUMMARY:-}" ] && printf '%s\n' "$1" >> "$GITHUB_STEP_SUMMARY"; return 0; }
# The pull request comment: one Wardo comment per pull request, edited on every run. Never fails the check.
on_pr() { [ "${JADE_PR_COMMENT:-true}" = "true" ] && [ -n "${GITHUB_TOKEN:-}" ] && [ "${GITHUB_EVENT_NAME:-}" = "pull_request" ]; }
comment() {
  on_pr || return 0
  "${CLI[@]}" comment --body "$1" ${2:+$2} 2> "$out/comment.err" \
    || echo "::warning title=Wardo Check::Could not post the pull request comment. $(tail -1 "$out/comment.err" | tr -d '\r') (needs permissions: pull-requests: write)"
}

if [ -z "${JADE_KEY:-}" ]; then
  msg="Wardo Check needs a Wardo key: add it as a repository secret and pass it with the wardo-key input (the older jade-key input also works)."
  echo "::warning title=Wardo Check did not run::$msg"
  summary "### Wardo Check did not run"$'\n\n'"$msg"
  exit 0
fi

"${CLI[@]}" check-key ${server:+--server "$server"} > "$out/plan.json" 2> "$out/plan.err"
plan=$?
msg="$(python3 -c "import json,sys; print(json.load(open(sys.argv[1])).get('message',''))" "$out/plan.json" 2>/dev/null)"
case $plan in
  0) echo "$msg" ;;
  3) echo "::notice title=Wardo Check: subscribe to continue::$msg"
     summary "### Wardo Check skipped"$'\n\n'"$msg"
     printf '### Wardo Check skipped\n\n%s\n' "$msg" > "$out/pr.md"; comment "$out/pr.md"
     exit 0 ;;
  *) echo "::warning title=Wardo Check did not run::${msg:-Could not check the Wardo key.}"
     summary "### Wardo Check did not run"$'\n\n'"${msg:-Could not check the Wardo key.}"
     exit 0 ;;
esac

if [ "${JADE_DEEP:-false}" = "true" ] && [ -z "${BASE_REF:-}" ]; then
  echo "Wardo Check: the deep scan runs on pull requests only, on the changed files. This run uses the rule checks only."
fi
prefix="${path#./}"; prefix="${prefix%/}"; [ "$prefix" = "." ] && prefix=""
# fail-on: the action input when set, else fail_on in the settings file, else high.
args=(scan "$path" -o "$out/jade.cbom.cdx.json" --sarif "$out/jade.sarif" --github --json -q
      --name "${GITHUB_REPOSITORY:-project}" --pr-comment "$out/pr.md")
[ -n "$config" ] && args+=(--config "$config")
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
    echo "Wardo Check: checking $n changed $([ "$n" = 1 ] && echo file || echo files) against $BASE_REF."
    args+=(--only-files "$out/changed.txt")
    # Opt-in deep scan (deep-scan: "true"): only these changed files are sent to Wardo for the Wardo model's review.
    [ "${JADE_DEEP:-false}" = "true" ] && args+=(--deep ${server:+--server "$server"})
  else
    echo "::notice title=Wardo Check::Could not list the pull request's changed files (use actions/checkout with fetch-depth: 0). Checking the whole folder."
  fi
fi

"${CLI[@]}" "${args[@]}" > "$out/stdout.txt"
code=$?
grep '^::' "$out/stdout.txt" || true
json="$(sed -n '/^{/,$p' "$out/stdout.txt")"
get() { printf '%s' "$json" | python3 -c "import json,sys; print(json.load(sys.stdin).get('$1', ''))" 2>/dev/null; }
graded="$(get graded)"  # False when Wardo could not read enough of the repository to judge it (audit F-11)
{
  echo "findings=$(get reported)"
  echo "failed=$(get failed)"
  echo "graded=$([ "$graded" = "False" ] && echo false || echo true)"
  echo "sarif=$out/jade.sarif"
  echo "cbom=$out/jade.cbom.cdx.json"
} >> "${GITHUB_OUTPUT:-/dev/null}"

# Comment on the pull request. With no findings, only edit an earlier Wardo comment (so a fixed pull request shows
# the all-clear) and never start a new one, to keep clean pull requests quiet.
if [ -f "$out/pr.md" ]; then
  if [ "$(get reported)" = "0" ]; then comment "$out/pr.md" --only-update; else comment "$out/pr.md"; fi
elif [ $code -ne 0 ]; then
  echo "::warning title=Wardo Check::$(tail -3 "$out/stdout.txt" | tr -d '\r')"
fi

# With a key, a push to the default branch also saves the whole repository's result to the Wardo account.
# Only the CBOM is sent. A failed upload is a warning: it never changes whether the check passes.
if [ -n "${JADE_KEY:-}" ] && [ "${GITHUB_EVENT_NAME:-}" = "push" ] && [ "${GITHUB_REF_NAME:-}" = "${DEFAULT_BRANCH:-}" ] && [ "$graded" = "False" ]; then
  # Not graded: Wardo found nothing it could assess, so there is no grade to save and none is shown.
  echo "Wardo Check: not graded, so nothing was saved to your Wardo account."
  [ -n "${GITHUB_STEP_SUMMARY:-}" ] && printf '\nNot graded: nothing was saved to your Wardo account.\n' >> "$GITHUB_STEP_SUMMARY"
elif [ -n "${JADE_KEY:-}" ] && [ "${GITHUB_EVENT_NAME:-}" = "push" ] && [ "${GITHUB_REF_NAME:-}" = "${DEFAULT_BRANCH:-}" ]; then
  # --fail-on none: this scan only saves the result, so a finding must not read as a failed upload.
  up_args=(scan "$path" -o "$out/upload.cbom.cdx.json" --upload --json -q --fail-on none --name "${GITHUB_REPOSITORY:-project}")
  [ -n "$config" ] && up_args+=(--config "$config")
  if "${CLI[@]}" "${up_args[@]}" ${server:+--server "$server"} > "$out/upload.json" 2> "$out/upload.err"; then
    up="$(cat "$out/upload.json")"
    grade="$(printf '%s' "$up" | python3 -c "import json,sys; print((json.load(sys.stdin).get('upload') or {}).get('grade') or '')" 2>/dev/null)"
    echo "grade=$grade" >> "${GITHUB_OUTPUT:-/dev/null}"
    if [ -z "$grade" ]; then
      echo "Wardo Check: saved to your Wardo account, not graded."
      [ -n "${GITHUB_STEP_SUMMARY:-}" ] && printf '\nSaved to your Wardo account: not graded. Open Wardo to see why in your scan list.\n' >> "$GITHUB_STEP_SUMMARY"
    else
      echo "Wardo Check: saved to your Wardo account, grade $grade."
      [ -n "${GITHUB_STEP_SUMMARY:-}" ] && printf '\nSaved to your Wardo account: grade **%s**. Open Wardo to see it in your scan list.\n' "$grade" >> "$GITHUB_STEP_SUMMARY"
    fi
  else
    msg="$(tail -1 "$out/upload.err" | tr -d '\r')"
    echo "::warning title=Wardo Check::Could not save the result to Wardo. ${msg:-}"
  fi
elif [ -n "${JADE_KEY:-}" ]; then
  echo "Wardo Check: results are saved to Wardo on pushes to ${DEFAULT_BRANCH:-the default branch}, not on pull requests."
fi

exit $code
