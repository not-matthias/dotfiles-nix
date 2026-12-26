---
name: linear-cli
description: "Use when reading or changing Linear issues (e.g. COD-1234), projects, teams, cycles, labels, or documents with the `linear` CLI, or running Linear GraphQL queries."
---

# Linear CLI

Assume authentication is already configured. Unknown flag: `linear <command> --help`.

## Issues

```bash
linear issue list --all-states --team <TEAM_KEY> --project <PROJECT_NAME> --limit 50
linear issue list --state started --state unstarted --label bug --updated-after 2026-01-01
linear issue view <ISSUE_ID>
linear issue view <ISSUE_ID> --json --no-comments
linear issue query --help    # structured queries
```

## Projects, teams, cycles

```bash
linear project list --all-teams
linear project list --team <TEAM_KEY> --status "In Progress" --json
linear project view <PROJECT_ID>
linear team list
linear team members <TEAM_KEY>
linear cycle list --team <TEAM_KEY>
linear cycle view <CYCLE_REF>
```

## Labels and documents

```bash
linear label list --all
linear label list --team <TEAM_KEY> --json
linear document list --project <PROJECT_NAME> --limit 50
linear document list --issue <TEAM-123> --json
linear document view <DOCUMENT_ID>
```

## Open in browser or app

```bash
linear issue view <ISSUE_ID> --web
linear project list --app
```

## GraphQL

```bash
linear api 'query { viewer { id name email } }'
linear api 'query($first:Int!,$after:String){ issues(first:$first, after:$after){ nodes { identifier title } pageInfo { hasNextPage endCursor } } }' \
  --variable first=50 \
  --paginate
```
