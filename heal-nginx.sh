#!/bin/bash
LOG=/var/log/selfheal.log
log() { echo "$(date '+%F %T') $1" | tee -a "$LOG"; }

if systemctl is-active --quiet nginx; then
  log "Nginx already running. Nothing to do."
  exit 0
fi

log "Nginx is DOWN. Collecting evidence."
systemctl status nginx --no-pager >> "$LOG" 2>&1
journalctl -u nginx -n 20 --no-pager >> "$LOG" 2>&1

if ! nginx -t >> "$LOG" 2>&1; then
  log "Config test FAILED. Not restarting. Manual fix needed."
  exit 1
fi

systemctl reset-failed nginx
systemctl start nginx
sleep 2

if systemctl is-active --quiet nginx; then
  log "Recovery SUCCESSFUL."
else
  log "Recovery FAILED."
  exit 1
fi