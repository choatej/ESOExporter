#!/usr/bin/env bash
# Check a fine-grained personal access token for release-please, then store it as the repository
# secret RELEASE_PLEASE_TOKEN. See "Release PR token" in docs/CI_AND_RELEASES.md.
#
#   tools/set-release-token.sh             prompt for the token (input is hidden)
#   tools/set-release-token.sh --check     only check the token; store nothing
#   GH_RELEASE_TOKEN=... tools/set-release-token.sh    take the token from the environment
#   tools/set-release-token.sh --scan      the same for RELEASE_SCAN_TOKEN, the read-only token
#                                          the release gate reads security alerts with
#                                          (--scan --check only checks it)
#
# GitHub cannot create a fine-grained token through its API, so you make it in the browser (the
# steps are in the doc). This script then checks what that token can reach, and only if the checks
# pass, stores it with `gh secret set` (which needs your own `gh` login to have admin rights on the
# repository). The token is never printed and never written to disk.
#
# Checks: the token is valid, it can read this repository, it has write access to contents and
# pull requests (the API reports "push" for a fine-grained token with Contents write; pull request
# write is checked by reading the pull request list, which needs only read, so that grant is
# confirmed by you in the doc and by the first release-please run).

set -euo pipefail

REPO="${REPO:-choatej/ESOExporter}"
SECRET_NAME="RELEASE_PLEASE_TOKEN"
check_only=0
scan=0
for arg in "$@"; do
    case "$arg" in
        --check) check_only=1 ;;
        --scan)
            scan=1
            SECRET_NAME="RELEASE_SCAN_TOKEN"
            ;;
        *)
            echo "usage: $0 [--scan] [--check]" >&2
            exit 2
            ;;
    esac
done

for tool in gh curl; do
    command -v "$tool" > /dev/null || {
        echo "missing: $tool" >&2
        exit 1
    }
done

token="${GH_RELEASE_TOKEN:-}"
if [ -z "$token" ]; then
    [ -t 0 ] || {
        echo "no terminal to prompt on; set GH_RELEASE_TOKEN" >&2
        exit 1
    }
    read -r -s -p "Fine-grained token (github_pat_...): " token
    echo
fi
case "$token" in
    github_pat_*) ;;
    ghp_*)
        echo "This is a classic token. Use a fine-grained one (it starts github_pat_): a classic token reaches every repository you can." >&2
        exit 1
        ;;
    *)
        echo "That does not look like a fine-grained token (it should start github_pat_)." >&2
        exit 1
        ;;
esac

# Ask GitHub with the token on a curl config from stdin, so it is not in the process list.
api() {
    printf 'header = "Authorization: Bearer %s"\n' "$token" |
        curl -sS -K - -H "Accept: application/vnd.github+json" -H "X-GitHub-Api-Version: 2022-11-28" "$@"
}

fail=0
status="$(api -o /dev/null -w '%{http_code}' https://api.github.com/user)"
[ "$status" = 200 ] || {
    echo "FAIL: GitHub rejects the token (HTTP $status). Expired, mistyped or revoked?" >&2
    exit 1
}
echo "ok: the token is valid"

store() {
    if [ "$check_only" = 1 ]; then
        echo "Checks passed; nothing stored (--check)."
        exit 0
    fi
    printf '%s' "$token" | gh secret set "$SECRET_NAME" --repo "$REPO"
    echo "Stored $SECRET_NAME on $REPO."
}

if [ "$scan" = 1 ]; then
    for alerts in dependabot code-scanning secret-scanning; do
        code="$(api -o /dev/null -w '%{http_code}' "https://api.github.com/repos/$REPO/$alerts/alerts?per_page=1")"
        if [ "$code" = 200 ]; then
            echo "ok: it can read the $alerts alerts"
        else
            echo "FAIL: it cannot read the $alerts alerts (HTTP $code). Set that permission to Read-only." >&2
            fail=1
        fi
    done
    [ "$fail" = 0 ] || exit 1
    store
    exit 0
fi

repo_json="$(api "https://api.github.com/repos/$REPO")"
if printf '%s' "$repo_json" | grep -q '"full_name"'; then
    echo "ok: it can read $REPO"
else
    echo "FAIL: it cannot read $REPO. Under Repository access, choose Only select repositories and pick it." >&2
    exit 1
fi
if printf '%s' "$repo_json" | tr -d ' \n' | grep -q '"permissions":{[^}]*"push":true'; then
    echo "ok: it can write to the repository (Contents: read and write)"
else
    echo "FAIL: it cannot push. Set Contents to Read and write." >&2
    fail=1
fi

# A token that reaches other repositories is more than release-please needs.
count="$(api https://api.github.com/installation/repositories 2> /dev/null | grep -o '"total_count": *[0-9]*' | grep -o '[0-9]*$' || true)"
[ -z "$count" ] || echo "note: the token lists $count repositories"

pulls="$(api -o /dev/null -w '%{http_code}' "https://api.github.com/repos/$REPO/pulls?per_page=1")"
if [ "$pulls" = 200 ]; then
    echo "ok: it can read pull requests (Pull requests: write cannot be checked without making one)"
else
    echo "FAIL: it cannot read pull requests (HTTP $pulls). Set Pull requests to Read and write." >&2
    fail=1
fi

[ "$fail" = 0 ] || exit 1
store
