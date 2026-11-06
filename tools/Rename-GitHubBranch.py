"""Rename a GitHub branch using existing Git credentials, without printing secrets."""

import argparse
import json
import os
import subprocess
import urllib.error
import urllib.parse
import urllib.request


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("repository", help="owner/repository")
    parser.add_argument("old_name")
    parser.add_argument("new_name")
    parser.add_argument("expected_sha", help="abort if the old branch has changed")
    args = parser.parse_args()
    credentials = subprocess.run(
        ["git", "credential", "fill"],
        input="protocol=https\nhost=github.com\n\n",
        text=True,
        capture_output=True,
        check=False,
        env={**os.environ, "GIT_TERMINAL_PROMPT": "0", "GCM_INTERACTIVE": "Never"},
        timeout=30,
    )
    if credentials.returncode:
        raise SystemExit("No existing noninteractive GitHub HTTPS credential available.")
    fields = dict(line.split("=", 1) for line in credentials.stdout.splitlines() if "=" in line)
    token = fields.get("password")
    if not token:
        raise SystemExit("Git credential helper returned no password/token.")
    base = "https://api.github.com/repos/" + urllib.parse.quote(args.repository, safe="/")
    branch = base + "/branches/" + urllib.parse.quote(args.old_name, safe="")
    headers = {
        "Accept": "application/vnd.github+json",
        "Authorization": "Bearer " + token,
        "X-GitHub-Api-Version": "2022-11-28",
        "User-Agent": "stepladder-branch-maintenance",
    }

    def request(url: str, payload: dict[str, str] | None = None) -> dict:
        data = None if payload is None else json.dumps(payload).encode("utf-8")
        request_headers = {**headers, "Content-Type": "application/json"}
        req = urllib.request.Request(url, data=data, headers=request_headers)
        try:
            with urllib.request.urlopen(req, timeout=30) as response:
                return json.load(response)
        except urllib.error.HTTPError as error:
            raise SystemExit(f"GitHub returned HTTP {error.code}; rename not confirmed.") from None

    current = request(branch)
    if current["commit"]["sha"] != args.expected_sha:
        raise SystemExit("Remote branch changed; refusing rename.")
    renamed = request(branch + "/rename", {"new_name": args.new_name})
    if renamed["name"] != args.new_name or renamed["commit"]["sha"] != args.expected_sha:
        raise SystemExit("Unexpected rename result; inspect remote branches before proceeding.")
    print(f"Renamed {args.repository}: {args.old_name} -> {args.new_name}")
    print(f"Commit: {renamed['commit']['sha']}")
    print(f"Default branch: {request(base)['default_branch']}")


if __name__ == "__main__":
    main()
