#!/bin/bash
# Prints the launch numbers as Markdown: GitHub stars, forks and downloads per release asset, and
# page views of agentshade.coachsteff.live per day and per utm_source (docs/launch/links.md) from its Caddy
# access log (which holds no IP addresses, so unique visitors cannot be counted). Read only, on GitHub and on the server.
#   tools/launch-stats.sh > docs/launch/stats-$(date +%F).md
# Needs gh (signed in) and SSH access to the web host alias.
set -euo pipefail

REPO="CoachSteff/agentshade"
HOST="${AGENTSHADE_WEB_HOST:-hostinger-web}"
LOGS="/var/www/shared/logs/agentshade.coachsteff.live.access*.log*"

# Fetch everything first, so a failure never leaves half a report that looks complete.
COUNTS="$(gh api "repos/$REPO" --jq '"| \(.stargazers_count) | \(.forks_count) |"')"
ASSETS="$(gh api "repos/$REPO/releases" --paginate \
  --jq '.[] | select(.draft | not) | .tag_name as $tag | (.published_at[:10]) as $day | .assets[] | "| \($tag) | \($day) | \(.name) | \(.download_count) |"')"
VISITORS="$(ssh -o ConnectTimeout=15 "$HOST" "python3 - '$LOGS'" <<'PY'
import collections, datetime, glob, gzip, json, re, sys, urllib.parse

BOTS = re.compile(r"bot|crawl|spider|slurp|scan|curl|wget|python|go-http|httpclient|okhttp|headless|"
                  r"monitor|uptime|preview|facebookexternalhit|zgrab|censys|expanse|B-0(3[01]|43|6[01]) (lead )?check", re.I)  # last: our setup tests
files = sorted(glob.glob(sys.argv[1]))
views, requests, bots = collections.Counter(), collections.Counter(), collections.Counter()
sources = collections.Counter()

def tags(uri):  # anyone can write a query string: keep only what is safe in a table cell
    query = urllib.parse.parse_qs(uri.partition("?")[2])
    return tuple(re.sub(r"[^a-z0-9._-]", "-", query[key][0].lower())[:60] if key in query else "(none)"
                 for key in ("utm_source", "utm_medium", "utm_campaign"))

for name in files:
    with (gzip.open if name.endswith(".gz") else open)(name, "rt", errors="replace") as log:
        for line in log:
            try:
                entry = json.loads(line)
                request = entry["request"]
                day = datetime.datetime.fromtimestamp(entry["ts"]).date().isoformat()
            except (ValueError, KeyError, TypeError):
                continue
            agent = entry.get("user_agent", "")
            if not agent or BOTS.search(agent):
                bots[day] += 1
                continue
            requests[day] += 1
            page = request.get("uri", "").split("?")[0].endswith(("/", ".html"))
            if page and request.get("method") == "GET" and entry.get("status") == 200:
                views[day] += 1
                sources[tags(request.get("uri", ""))] += 1

days = sorted(set(requests) | set(bots))
for day in days:
    print(f"| {day} | {views[day]} | {requests[day]} | {bots[day]} |")
if not files:
    print("| no access log | n/a | n/a | n/a |")
elif not days:
    print("| no requests logged | 0 | 0 | 0 |")
print()
print(f"Log files read: {len(files)}. Days with requests: {len(days)}" + (f", {days[0]} to {days[-1]}." if days else "."))

print("\n### Site page views per utm_source\n")
print("| Source | Medium | Campaign | Page views |\n|---|---|---|---:|")
for (source, medium, campaign), count in sorted(sources.items(), key=lambda item: (-item[1], item[0])):
    print(f"| {source} | {medium} | {campaign} | {count} |")
if not sources:
    print("| no page views | n/a | n/a | " + ("0" if files else "n/a") + " |")
PY
)"

cat <<EOF2
## Launch stats, $(date '+%Y-%m-%d %H:%M %Z')

### Repository ($REPO)

| Stars | Forks |
|---:|---:|
$COUNTS

### Downloads per release asset (cumulative)

| Release | Published | Asset | Downloads |
|---|---|---|---:|
$ASSETS
| **Total** | | | **$(awk -F'|' '{s+=$5} END {print s+0}' <<<"$ASSETS")** |

### Site page views per day (agentshade.coachsteff.live)

| Day | Visitors (page views) | Requests | Bot requests (excluded) |
|---|---:|---:|---:|
$VISITORS
EOF2
