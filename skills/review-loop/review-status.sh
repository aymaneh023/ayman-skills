#!/usr/bin/env bash
# review-status.sh: the deterministic half of /review-loop. No AI, only gh.
# Run from inside the repo. Every command prints plain text the agent can read.
#
#   threads <pr> [people]                 print open bot threads and bot review summaries, as JSON lines;
#                                         with 'people', the threads and review summaries of people instead
#   reply   <thread-id> <body-file>       reply on a thread, leave it open
#   resolve <thread-id> <body-file>       reply on a thread and resolve it
#   checks  <pr>                          block until the PR checks settle, print the result
set -euo pipefail

usage() { sed -n '4,9p' "$0"; exit 2; }
[ $# -ge 2 ] || usage
cmd="$1"; shift

repo="$(gh repo view --json nameWithOwner -q .nameWithOwner)"
owner="${repo%/*}"; name="${repo#*/}"
bots='copilot|codex'

case "$cmd" in
  threads)
    pr="$1"; who="${2:-bots}"
    sha="$(gh pr view "$pr" --json headRefOid -q .headRefOid)"
    # Bots: only their summaries on the head commit. People: every summary they wrote, on any commit.
    if [ "$who" = people ]; then
      match="test(\"$bots\") | not"; on_head="true"
    else
      match="test(\"$bots\")"; on_head=".commit_id == \"$sha\""
    fi
    gh api graphql -F owner="$owner" -F name="$name" -F pr="$pr" -f query='
      query($owner:String!, $name:String!, $pr:Int!) {
        repository(owner:$owner, name:$name) { pullRequest(number:$pr) {
          reviewThreads(first:100) { nodes { id isResolved isOutdated path line
            comments(first:20) { nodes { author { login } body url } } } } } } }' \
      --jq ".data.repository.pullRequest.reviewThreads.nodes[]
            | select(.isResolved | not)
            | select(.comments.nodes[0].author.login | $match)
            | {kind: \"thread\", id, path, line, outdated: .isOutdated,
               author: .comments.nodes[0].author.login, url: .comments.nodes[0].url,
               comment: .comments.nodes[0].body,
               replies: [.comments.nodes[1:][] | {author: .author.login, body}]}"
    gh api "repos/$repo/pulls/$pr/reviews" --paginate \
      --jq ".[] | select((.user.login | $match) and $on_head and (.body | length) > 0)
            | {kind: \"summary\", author: .user.login, state, url: .html_url, body}"
    ;;

  reply|resolve)
    [ $# -eq 2 ] || usage
    thread="$1"; body_file="$2"
    gh api graphql -F thread="$thread" -F body=@"$body_file" -f query='
      mutation($thread:ID!, $body:String!) {
        addPullRequestReviewThreadReply(input:{pullRequestReviewThreadId:$thread, body:$body}) { comment { url } } }' \
      --jq '.data.addPullRequestReviewThreadReply.comment.url'
    if [ "$cmd" = resolve ]; then
      gh api graphql -F thread="$thread" -f query='
        mutation($thread:ID!) { resolveReviewThread(input:{threadId:$thread}) { thread { isResolved } } }' \
        --jq '"resolved: \(.data.resolveReviewThread.thread.isResolved)"'
    fi
    ;;

  checks)
    pr="$1"
    if gh pr checks "$pr" --watch --interval 30 >/dev/null 2>&1; then
      echo "checks: green"
    else
      gh pr checks "$pr" 2>&1 | grep -v -E '\bpass\b' || echo "checks: none reported"
      exit 1
    fi
    ;;

  *) usage ;;
esac
