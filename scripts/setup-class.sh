#!/usr/bin/env bash
# Prepare a Splunk container for the course.
#
# By default this installs only what must exist *before* students arrive: the
# class app, carrying the parsing rules each sourcetype needs before its first
# event lands, the linux_secure field extractions, and the data models.
#
# It does NOT create the indexes, load the data, or create the lookups.
# Students do all three themselves in Lab 1.
#
#   scripts/setup-class.sh                 # instructor setup, run before class
#   scripts/setup-class.sh --with-data     # also do everything Lab 1 does
#   scripts/setup-class.sh --with-data --append   # add rather than replace
#   CONTAINER=mysplunk scripts/setup-class.sh
#
# --with-data reaches the state a student has at the end of Lab 1. Use it to
# validate the course (tools/validate_labs.py needs loaded data) or to rescue
# a student whose instance went wrong. Running it for the whole class would
# take Lab 1 away from them.

set -euo pipefail

CONTAINER="${CONTAINER:-splunk}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

docker inspect "$CONTAINER" >/dev/null 2>&1 || {
  echo "No container named '$CONTAINER'. Run scripts/start-splunk.sh first." >&2
  exit 1
}

docker exec -u root "$CONTAINER" rm -rf /tmp/course
docker exec -u root "$CONTAINER" mkdir -p /tmp/course
docker cp "$ROOT/conf" "$CONTAINER:/tmp/course/conf" >/dev/null
docker cp "$ROOT/data" "$CONTAINER:/tmp/course/data" >/dev/null
docker cp "$ROOT/tools/load_in_container.sh" "$CONTAINER:/tmp/course/load.sh" >/dev/null
docker exec -u root "$CONTAINER" chown -R splunk:splunk /tmp/course
docker exec -u splunk "$CONTAINER" bash /tmp/course/load.sh "$@"
