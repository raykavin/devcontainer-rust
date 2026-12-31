#!/bin/sh
# Health check of the production image (Dockerfile). With HEALTHCHECK_URL set it
# requests that URL. Without it there is nothing to ask a generic binary: the
# container stops when the process ends, so a running container counts as healthy.
[ -n "${HEALTHCHECK_URL:-}" ] || exit 0
exec curl -fsS -o /dev/null --max-time 5 "$HEALTHCHECK_URL"
