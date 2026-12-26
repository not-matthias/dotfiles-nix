---
name: oebb-scotty
description: "Use when planning train journeys in Austria or to neighboring countries, or checking ÖBB, S-Bahn, and regional train departures, arrivals, delays, and disruptions (ÖBB Scotty)."
---

# ÖBB Scotty

Use the scripts. They need `curl` and `jq`, and print JSON.

```bash
S=<skill-dir>
$S/search-station.sh <name>
$S/trip.sh <from> <to> [date] [time] [num-results]        # default 5
$S/departures.sh <station> [date] [time] [max-results]    # default 20
$S/arrivals.sh <station> [date] [time] [max-results]      # default 20
$S/disruptions.sh [max-results]                           # default 20
```

- Date `YYYYMMDD`, time `HHMM`. Default: now. Local clock, not always Austrian time.
- Arguments are positional: to set a result count, also pass date and time.
- **Station names are fuzzy: an unknown name silently returns another station.** Check `station` in the output. Unsure: run `search-station.sh` first and use the exact name.
- `+1d` after a time: next day.
- `timeReal`: real-time value, `null` when unavailable.
- `trip.sh` can return connections slightly before the requested time.
- `Cannot iterate over null`: API rejected the request or found nothing. Check argument order and date first.

Product filters (e.g. trains only), intermediate stops, or raw responses: [API reference](references/api.md).

<!-- Source: https://github.com/mitsuhiko/agent-stuff/tree/main/skills/oebb-scotty -->
