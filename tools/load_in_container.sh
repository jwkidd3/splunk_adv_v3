#!/usr/bin/env bash
# Runs INSIDE the Splunk container. Do not run it directly: use
# scripts/setup-class.sh (Mac/Linux) or scripts/setup-class.bat (Windows), which copy
# conf/ and data/ to /tmp/course and call this.
set -euo pipefail

SPLUNK=/opt/splunk/bin/splunk
AUTH="${AUTH:-admin:password}"
APP="${APP:-splunk_adv}"
APPDIR="/opt/splunk/etc/apps/$APP"
ROOT=/tmp/course
DATA="$ROOT/data"
CONF="$ROOT/conf"

INDEXES=(web security sales network apps)
WITH_DATA=0
CLEAN=1
for arg in "$@"; do
  case "$arg" in
    --with-data) WITH_DATA=1 ;;
    --append)    CLEAN=0 ;;
    *) echo "unknown option: $arg" >&2; exit 2 ;;
  esac
done

splunk_cmd() { "$SPLUNK" "$@" 2>&1 | grep -v "WARNING: Server Certificate" || true; }
say() { printf '  %s\n' "$*"; }

wait_for_splunkd() {
  for _ in $(seq 1 60); do
    if "$SPLUNK" status 2>/dev/null \
         | grep -q "splunkd is running"; then
      return 0
    fi
    "$SPLUNK" start \
      --accept-license --answer-yes --no-prompt >/dev/null 2>&1 || true
    sleep 5
  done
  return 1
}

if [ "$WITH_DATA" = 1 ]; then
  echo "Preparing Splunk, and doing Lab 1 for you"
else
  echo "Preparing Splunk. Students do the rest in Lab 1."
fi
echo

# --- the class app ---------------------------------------------------------
# Installed as an app, never into etc/system/local: system configuration is
# shadowed by any app defining the same object, and on a shared training
# instance that is a real collision rather than a theoretical one.
echo "Class app"
mkdir -p \
  "$APPDIR/local" "$APPDIR/default" "$APPDIR/lookups" \
  "$APPDIR/metadata" "$APPDIR/local/data/models"
tr -d '\r' < "$CONF/app.conf"   > "$APPDIR/default/app.conf"
tr -d '\r' < "$CONF/props.conf" > "$APPDIR/local/props.conf"
say "app.conf, props.conf -> apps/$APP/"

for m in "$CONF"/models/*.json; do
  cp "$m" "$APPDIR/local/data/models/"
done
say "data models -> apps/$APP/local/data/models/"

cat > "$APPDIR/metadata/local.meta" <<'META'
[]
access = read : [ * ], write : [ admin, power ]
export = system
META
say "objects shared app-wide"
echo

if [ "$WITH_DATA" = 0 ]; then
  echo "Restarting Splunk so the configuration loads"
  "$SPLUNK" restart >/dev/null 2>&1 || true
  wait_for_splunkd || { echo "  splunkd did not come back up" >&2; exit 1; }
  say "splunkd is running"
  echo
  cat <<'DONE'
Ready. The instance has the class app, the parsing rules, the linux_secure
field extractions and the data models — and no indexes, no data, no lookups.

Students build those in Lab 1:
  labs/lab01_loading_the_data.md

To reach that end state yourself, for validation or to rescue a student:
  scripts/load-all-data.sh   (Windows: scripts\load-all-data.bat)
DONE
  exit 0
fi

# ===========================================================================
# Everything below is what Lab 1 has students do.
# ===========================================================================

echo "Indexes"
for idx in "${INDEXES[@]}"; do
  if splunk_cmd list index -auth "$AUTH" | grep -qx "$idx"; then
    say "$idx exists"
  else
    splunk_cmd add index "$idx" -auth "$AUTH" >/dev/null
    say "$idx created"
  fi
done
echo

echo "Lookups"
# conf/instructor_lookups.conf holds both halves so there is one copy to
# maintain; split it into the two files Splunk expects.
LK="$(mktemp)"; tr -d '\r' < "$CONF/instructor_lookups.conf" > "$LK"
awk '/^# ---- props.conf ----/{f=1;next} /^# ---- transforms.conf ----/{f=0;next} !f' \
  "$LK" > "$APPDIR/local/transforms.conf"
awk '/^# ---- props.conf ----/{f=1;next} f' "$LK" >> "$APPDIR/local/props.conf"
rm -f "$LK"
for csv in hv_products.csv hv_vendors.csv hv_http_status.csv; do
  [ -f "$DATA/$csv" ] && cp "$DATA/$csv" "$APPDIR/lookups/$csv"
done
say "definitions and automatic lookups installed"
echo

echo "Restarting Splunk"
"$SPLUNK" stop >/dev/null 2>&1 || true
if [ "$CLEAN" = 1 ]; then
  # `splunk clean eventdata` is refused while splunkd runs and reports success
  # anyway, which silently multiplies every index on a re-run. Clean while it
  # is stopped.
  for idx in "${INDEXES[@]}"; do
    "$SPLUNK" \
      clean eventdata -index "$idx" -f >/dev/null 2>&1 || true
  done
  say "indexes emptied"
fi
wait_for_splunkd || { echo "  splunkd did not come back up" >&2; exit 1; }
say "splunkd is running"
echo

echo "Staging"
for zf in access secure; do
  "$SPLUNK" cmd python3 -c \
    "import zipfile,sys; zipfile.ZipFile(sys.argv[1]).extractall(sys.argv[2])" \
    "$DATA/$zf.zip" "$DATA"
done
say "archives unpacked"
echo

oneshot() { # path index sourcetype host
  local out
  out=$("$SPLUNK" \
        add oneshot "$1" -index "$2" -sourcetype "$3" -host "$4" \
        -auth "$AUTH" 2>&1 | grep -v "WARNING: Server Certificate") || true
  case "$out" in
    *"not running"*|*rror*) echo "  FAILED $1: $out" >&2; return 1 ;;
  esac
  say "$(printf '%-30s -> index=%-9s sourcetype=%s' \
        "$(basename "$(dirname "$1")")/$(basename "$1")" "$2" "$3")"
}

echo "Ingesting"
for h in www1 www2 www3; do
  oneshot "$DATA/access/$h/access.log" web access_combined "$h"
done
for h in www1 www2 www3 mailsv; do
  oneshot "$DATA/secure/$h/secure.log" security linux_secure "$h"
done
oneshot $DATA/vendor_sales.log    sales   vendor_sales    appserver
oneshot $DATA/sales_entries.json  sales   sales_entries   appserver
oneshot $DATA/web_proxy.json      network web_proxy       proxy
oneshot $DATA/firewall.json       network firewall        firewall
oneshot $DATA/trailmate_beta.log  apps    trailmate_beta  appserver
echo

echo "Indexed event counts"
# Counts taken straight after a oneshot report mid-ingest totals, and early in
# a load the indexes report zero for several seconds running, which looks
# stable and is wrong. Wait for three equal non-trivial readings.
last=""; same=0
for _ in $(seq 1 60); do
  n=$(splunk_cmd search '| metadata type=sourcetypes index=web index=security index=sales index=network index=apps | stats sum(totalCount) as n' \
      -auth "$AUTH" -preview false | tail -1 | tr -dc '0-9')
  if [ -n "$n" ] && [ "$n" -gt 1000 ] && [ "$n" = "$last" ]; then
    same=$((same + 1)); [ "$same" -ge 2 ] && break
  else
    same=0
  fi
  last="$n"; sleep 3
done
splunk_cmd search '| metadata type=sourcetypes index=web index=security index=sales index=network index=apps | table sourcetype totalCount' \
  -auth "$AUTH" -preview false | sed 's/^/  /'
echo
echo "This is the state a student reaches at the end of Lab 1."
