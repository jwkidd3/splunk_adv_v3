#!/usr/bin/env bash
# Load all course data (everything Lab 1 does). Safe to re-run.
exec bash "$(dirname "$0")/../tools/load_data.sh" --with-data
