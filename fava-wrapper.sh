#!/bin/sh
# Fava launcher that strips debug/profiling flags.
#
# Running fava with -d/--debug (or --profile) switches it from the
# production cheroot server to Flask's dev server with a reloader
# process permanently polling file mtimes, Jinja auto-reload, and
# debug logging. That waste is easy to reintroduce through
# FAVA_OPTIONS in the container template, so strip those flags here.
# Everything else is passed through unchanged.
n=$#
while [ $n -gt 0 ]; do
  a=$1
  shift
  case "$a" in
    -d|--debug|--profile|--profile=*) ;;
    *) set -- "$@" "$a" ;;
  esac
  n=$((n - 1))
done
exec /opt/venv/bin/fava "$@"
