#!/usr/bin/env python3
"""Check whether a PR may be merged. Read-only.

Usage: pr-gate.py <owner/repo> <pr> [--allow-no-checks]
Exit:  0 ready, 1 blocked (reasons on stdout), 2 could not check
"""

import argparse
import json
import re
import subprocess
import sys
import time

PR_FIELDS = """
  isDraft state mergeable mergeStateStatus reviewDecision headRefOid
  author { login }
  reviewRequests(first: 100) { nodes { requestedReviewer {
    ... on User { login } ... on Bot { login } ... on Mannequin { login } ... on Team { slug }
  } } }
  commits(last: 1) { nodes { commit { statusCheckRollup { state } } } }
"""
THREAD_FIELDS = "isResolved comments(first: 100) { nodes { url author { login } } }"
COMMENT_FIELDS = (
    "url body isMinimized author { login } reactionGroups { viewerHasReacted }"
)


CODEX_LOGIN = "chatgpt-codex-connector"
CODEX_STATE = re.compile(r"<!-- codex-review-state:v1 (\{.*?\}) -->")


def query(selection, repo, number, after=None):
    owner, name = repo.split("/")
    # GraphQL rejects a declared variable that the selection does not use.
    cursor = ", $after: String" if "$after" in selection else ""
    document = (
        f"query($owner: String!, $name: String!, $number: Int!{cursor}) {{"
        " viewer { login }"
        " repository(owner: $owner, name: $name) {"
        f" pullRequest(number: $number) {{ {selection} }} }} }}"
    )
    command = ["gh", "api", "graphql", "-f", f"query={document}"]
    command += ["-f", f"owner={owner}", "-f", f"name={name}", "-F", f"number={number}"]
    if after:
        command += ["-f", f"after={after}"]
    result = subprocess.run(command, check=False, capture_output=True, text=True)
    if result.returncode != 0:
        raise RuntimeError(result.stderr.strip())
    data = json.loads(result.stdout)["data"]
    return data["viewer"]["login"], data["repository"]["pullRequest"]


def all_nodes(connection, fields, repo, number):
    after = None
    while True:
        selection = (
            f"{connection}(first: 100, after: $after)"
            f" {{ pageInfo {{ hasNextPage endCursor }} nodes {{ {fields} }} }}"
        )
        page = query(selection, repo, number, after)[1][connection]
        yield from page["nodes"]
        if not page["pageInfo"]["hasNextPage"]:
            return
        after = page["pageInfo"]["endCursor"]


def login(node):
    return (node["author"] or {}).get("login", "ghost")


def state_blockers(pr, allow_no_checks):
    if pr["state"] != "OPEN":
        yield f"PR is {pr['state']}"
    if pr["isDraft"]:
        yield "PR is a draft"
    if pr["mergeable"] != "MERGEABLE":
        yield f"mergeable: {pr['mergeable']}"
    if pr["mergeStateStatus"] in ("BLOCKED", "BEHIND", "UNKNOWN"):
        yield f"merge state: {pr['mergeStateStatus']}"
    if pr["reviewDecision"] in ("CHANGES_REQUESTED", "REVIEW_REQUIRED"):
        yield f"review decision: {pr['reviewDecision']}"
    for request in pr["reviewRequests"]["nodes"]:
        reviewer = request["requestedReviewer"] or {}
        name = reviewer.get("login") or reviewer.get("slug") or "unknown"
        yield f"review still requested from {name}"

    rollup = pr["commits"]["nodes"][0]["commit"]["statusCheckRollup"]
    if rollup is None:
        if not allow_no_checks:
            yield "no checks on the head commit"
    elif rollup["state"] != "SUCCESS":
        yield f"checks: {rollup['state']}"


def thread_blockers(threads, own_logins):
    for thread in threads:
        first, *replies = thread["comments"]["nodes"]
        if not thread["isResolved"]:
            yield f"unresolved thread by {login(first)}: {first['url']}"
        elif not any(login(reply) in own_logins for reply in replies):
            yield f"thread resolved without a reply: {first['url']}"


def codex_blockers(comments, head):
    """Wait for the Codex review of the head commit.

    A failed review does not block, because waiting cannot fix it. Findings are
    checked through their threads: `has_unresolved_findings` is unreliable.
    """
    states = [
        (comment["url"], state[1])
        for comment in comments
        if login(comment) == CODEX_LOGIN
        and (state := CODEX_STATE.search(comment["body"]))
    ]
    if not states:
        print("note: no Codex review state on this PR")
        return
    url, state = states[-1]
    review = json.loads(state)["code_review"]
    if review["commit_sha"] != head:
        yield f"Codex has not reviewed the head commit: {url}"
    elif review["status"] == "failed":
        print("note: the Codex review failed, so it does not count as a review")
    elif review["status"] != "completed":
        yield f"Codex review is {review['status']}: {url}"


def comment_blockers(comments, own_logins):
    # The user may comment from the same account as the agent, so own comments are
    # not exempt. Only a comment that answers another one needs no answer itself.
    comments = [c for c in comments if c["body"].strip() and not c["isMinimized"]]
    for comment in comments:
        reacted = any(g["viewerHasReacted"] for g in comment["reactionGroups"] or [])
        linked = any(
            comment["url"] in other["body"]
            for other in comments
            if other is not comment and login(other) in own_logins
        )
        is_answer = login(comment) in own_logins and any(
            other["url"] in comment["body"]
            for other in comments
            if other is not comment
        )
        is_request = (
            login(comment) in own_logins and comment["body"].strip() == "@codex review"
        )
        if not (reacted or linked or is_answer or is_request):
            yield f"comment by {login(comment)} not acknowledged: {comment['url']}"


def main():
    parser = argparse.ArgumentParser(description="Check whether a PR may be merged.")
    parser.add_argument("repo", help="owner/repo")
    parser.add_argument("pr", type=int)
    parser.add_argument("--allow-no-checks", action="store_true")
    args = parser.parse_args()
    if args.repo.count("/") != 1:
        parser.error("repo must be owner/repo")

    try:
        viewer, pr = query(PR_FIELDS, args.repo, args.pr)
        # GitHub computes mergeability only after the first request for it.
        for _ in range(3):
            if pr["mergeable"] != "UNKNOWN" or pr["state"] != "OPEN":
                break
            time.sleep(2)
            viewer, pr = query(PR_FIELDS, args.repo, args.pr)
        threads = list(all_nodes("reviewThreads", THREAD_FIELDS, args.repo, args.pr))
        comments = [
            *all_nodes("comments", COMMENT_FIELDS, args.repo, args.pr),
            *all_nodes("reviews", COMMENT_FIELDS, args.repo, args.pr),
        ]
    except RuntimeError as error:
        print(f"could not check: {error}", file=sys.stderr)
        return 2

    own_logins = {viewer, login(pr)}
    blockers = [
        *state_blockers(pr, args.allow_no_checks),
        *thread_blockers(threads, own_logins),
        *codex_blockers(comments, pr["headRefOid"]),
        *comment_blockers(comments, own_logins),
    ]
    print(f"head: {pr['headRefOid']}")
    print("blocked:" if blockers else "ready")
    for blocker in blockers:
        print(f"- {blocker}")
    return 1 if blockers else 0


if __name__ == "__main__":
    sys.exit(main())
