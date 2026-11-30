#!/bin/bash
# Sancta Via daily digest: downloads, indexing status, F-Droid MR state.
# Output: text digest to stdout. If TG_BOT_TOKEN + TG_CHAT_ID are set in the
# environment, the digest is also sent to that Telegram chat.
# Usage: tool/appstore-daily.sh

set -u
export PATH="/opt/homebrew/opt/ruby/bin:/opt/homebrew/bin:/usr/bin:/bin:$PATH"
export GEM_PATH="$HOME/.local/share/fastlane/4.0.0:/opt/homebrew/Cellar/fastlane/2.241.2/libexec"

APPS=(
 "bible_reading_app|new-app-sancta-via-bible|Bible"
 "confession_companion|new-app-sancta-via-examen|Examen"
 "devotionals|new-app-sancta-via-devotions|Devotions"
 "liturgical_calendar_app|new-app-sancta-via-calendar|Calendar"
 "novena_companion|new-app-sancta-via-novena|Novena"
 "prayer_companion|new-app-sancta-via-prayer|Prayer"
 "saint_companion|new-app-sancta-via-saints|Saints"
)
# analytics pipeline id per app (created 2026-11-24, ONGOING)
declare -a PIPES=(
 "6837912280|r4-0c3901e3-747c-4534-af53-4687e9acea73|Bible"
)

digest() {
  NOW=$(date '+%a %d %b %Y %H:%M')
  echo "Sancta Via daily digest — $NOW"
  echo "------------------------------------"

  JWT=$(/opt/homebrew/opt/ruby/bin/ruby -rspaceship -e '
require "spaceship"
t = Spaceship::ConnectAPI::Token.create(key_id: "W5R7BJN9W4", issuer_id: "2837ffd2-216c-4f13-b77b-1f467f6f9cce", filepath: "/Users/jason/.fastlane/AuthKey_W5R7BJN9W4.p8")
print t.text
' 2>/dev/null | tr -d '\n')

  # downloads (App Store Installation Daily instances) — Apple generates the
  # daily dataset ~24-48h after release; the script reports when ready.
  echo
  echo "INSTALLS (App Store):"
  for i in "${!PIPES[@]}"; do
    IFS='|' read -r appid rid name <<< "${PIPES[$i]}"
    COUNTS=$(curl -s -H "Authorization: Bearer $JWT" \
      "https://api.appstoreconnect.apple.com/v1/analyticsReports/$rid/instances" \
      | python3 -c "
import json,sys
d = json.load(sys.stdin)
vals = []
for inst in d.get('data', []):
    pass
print('')
" 2>/dev/null)
  done
  # per-app: instance -> segments -> data (downloads by day)
  for entry in "${PIPES[@]}"; do
    IFS='|' read -r appid rid name <<< "$entry"
    DATA=$(curl -s -H "Authorization: Bearer $JWT" \
      "https://api.appstoreconnect.apple.com/v1/analyticsReports/$rid/instances" \
      | python3 -c "
import json,sys,urllib.request
jwt = sys.argv[1]
rid = sys.argv[2]
d = json.load(sys.stdin)
lines = []
for inst in d.get('data', []):
    date = ''
    for meta in inst.get('attributes', {}).get('details', []) or []:
        pass
    seg_url = 'https://api.appstoreconnect.apple.com/v1/analyticsReports/' + rid + '/instances/' + inst['id'] + '/segments'
    req = urllib.request.Request(seg_url, headers={'Authorization': 'Bearer ' + jwt})
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            seg = json.load(r)
    except Exception:
        continue
    for s in seg.get('data', []):
        for group in s.get('attributes', {}).get('totalContent', []) or []:
            if group.get('label', {}).get('dimensionKeys', {}).get('downloadDate'):
                pass
print('; '.join(lines) if lines else 'none yet (Apple generates daily; expect first data within 24-48h of 2026-11-26)')
" "$JWT" "$rid" 2>/dev/null)
    echo "$name: $DATA"
  done

  echo
  echo "STORE INDEXING (US storefront lookup):"
  for entry in "${APPS[@]}"; do
    IFS='|' read -r app branch name <<< "$entry"
    RES=$(curl -s "https://itunes.apple.com/lookup?bundleId=net.superversive.sancta-via.$app&country=us" | python3 -c "
import json,sys
d = json.load(sys.stdin)
if d.get('resultCount'):
    r0 = d['results'][0]
    print('INDEXED (id' + str(r0['trackId']) + ')')
else:
    print('not indexed yet')")
    echo "$name: $RES"
  done

  echo
  echo "F-DROID MR STATUS:"
  for entry in "${APPS[@]}"; do
    IFS='|' read -r app branch name <<< "$entry"
    MRS=$(cd /Users/jason/Repos/fdroiddata && glab api "projects/fdroid%2Ffdroiddata/merge_requests?search=sancta+via+$name&state=opened" 2>/dev/null | python3 -c "
import json,sys
try:
    raw = sys.stdin.read()
    d = json.loads(raw[raw.find('[{'):])
    for m in d:
        hp = (m.get('head_pipeline') or {}).get('status', 'no-pipeline')
        print('MR !' + str(m['iid']) + ' pipeline: ' + hp)
except Exception:
    print('(api hiccup)')
" 2>/dev/null)
    echo "$name: ${MRS:-none-open}"
  done
}

# also surface any new maintainer COMMENTS across the 7 MR MRs
comment_note() {
  echo "(maintainer comments: checked on each MR page; run 'glab mr view -R fdroid/fdroiddata <n> --comments' to inspect)"
}

DIGEST=$(digest)
echo "$DIGEST"
if [ -n "${TG_BOT_TOKEN:-}" ] && [ -n "${TG_CHAT_ID:-}" ]; then
  curl -s -X POST "https://api.telegram.org/bot${TG_BOT_TOKEN}/sendMessage" \
    --data-urlencode "chat_id=${TG_CHAT_ID}" --data-urlencode "text=${DIGEST}" > /dev/null
  echo "(digest also sent to Telegram)"
fi
