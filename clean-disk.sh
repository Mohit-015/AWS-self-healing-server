#!/bin/bash
LOG=/var/log/selfheal.log
DIR=/var/log/demoapp
log() { echo "$(date '+%F %T') $1" | tee -a "$LOG"; }
usage() { df --output=pcent / | tail -n 1 | tr -dc '0-9'; }

log "Disk at $(usage)%. Files in $DIR before cleanup:"
ls -lh "$DIR" >> "$LOG"

find "$DIR" -maxdepth 1 -type f -name '*.log' -print -delete >> "$LOG"

sync; sleep 5
log "Cleanup done. Disk now at $(usage)%."