# Self-Healing Nginx Server on AWS

An EC2 web server that restarts Nginx when it stops (only if the config is valid) and cleans up demo logs when the disk fills up.

## How it works

```mermaid
flowchart LR
    A[systemd timer, every minute] --> B[CloudWatch metrics: NginxUp, DiskUsed]
    B --> C[CloudWatch alarms]
    C --> D[SNS email]
    C --> E[EventBridge rules]
    E --> F[SSM Run Command]
    F --> G[heal-nginx.sh]
    F --> H[clean-disk.sh]
```

**AWS services:** EC2 (Amazon Linux 2023, t3.micro), IAM, Systems Manager, CloudWatch, SNS, EventBridge.

## Design choices

- **No inbound ports or SSH keys.** Access is through Session Manager.
- **IAM role instead of access keys,** so no permanent credentials are stored on the server.
- **Evidence first.** Service status and logs are saved before any restart.
- **Config check before restart.** If `nginx -t` fails, the script stops and asks for a manual fix.
- **Narrow cleanup.** Only `.log` files in `/var/log/demoapp` are deleted.
- **Missing data counts as failure** for the Nginx alarm, so a silent health check is not read as healthy.

## Files

| File | Location on server |
|---|---|
| `check-nginx.sh`, `heal-nginx.sh`, `clean-disk.sh` | `/usr/local/bin/` |
| `check-nginx.service`, `check-nginx.timer` | `/etc/systemd/system/` |

## EventBridge event pattern

```json
{
  "source": ["aws.cloudwatch"],
  "detail-type": ["CloudWatch Alarm State Change"],
  "detail": {
    "alarmName": ["selfheal-nginx-down"],
    "state": { "value": ["ALARM"] }
  }
}
```

The disk rule (`selfheal-disk-rule`) uses the same pattern with `selfheal-disk-high` as the alarm name. That alarm fires at 80% disk usage or higher.

## Incident reports (simulated, 22 December 2026, UTC)

### 1. Nginx stopped
- **Cause:** service stopped on purpose with `systemctl stop nginx`.
- **18:28:15:** Nginx stopped.
- **18:30:25:** automatic recovery successful.
- **Result:** recovered in 2 minutes 10 seconds with no manual action.

### 2. Broken configuration
- **Cause:** an invalid line was added to `nginx.conf` on purpose, then the service was stopped.
- **18:33:18:** Nginx stopped.
- **18:35:23:** config test failed, so no restart was attempted.
- **Fix:** restored the backup config and started Nginx manually.

### 3. Disk filling up
- **Cause:** a 5.2 GB test log was created on purpose.
- **21:10:45:** disk at 86%.
- **21:12:46:** automatic cleanup ran.
- **Result:** disk back to 20% with no manual action.

## Possible improvements

- Defining the setup as code

  ## Screenshots

### Automatic restart
![Recovery log](screenshots/recovery.png)

### Restart blocked by bad config
![Config test failed](screenshots/config-failed.png)

### Disk recovery
![Disk cleanup](screenshots/disk-cleanup.png)

### Alarm
![CloudWatch alarm](screenshots/alarm.png)

### No inbound rules
![Security group](screenshots/no-inbound-rules.png)
