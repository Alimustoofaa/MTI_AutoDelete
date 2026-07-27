# Automatic Storage Cleanup

Automatically removes the oldest capture and log directories when disk usage reaches a specified threshold.

The service runs continuously using **systemd** and helps prevent the storage from becoming full.

---

## Features

- Monitors disk usage every **5 minutes**
- Starts cleanup when disk usage reaches **98%**
- Stops cleanup when disk usage drops to **90%**
- Deletes the **oldest directories first**
- Prioritizes deleting **Captures** before **Logs**
- Runs automatically as a **systemd service**
- Safe path validation before deletion
- Prints activity to **systemd journal**

---

## Directory Structure

```
project/
├── auto_delete.sh
├── setup.sh
└── README.md
```

---

## Configuration

Edit the following variables inside `auto_delete.sh` if needed.

```bash
CAPTURES_PATH="/home/smartcam/Camera/Captures"
LOGS_PATH="/home/smartcam/Logger/Master"

TRIGGER_PERCENT=98
TARGET_PERCENT=90

CHECK_INTERVAL=300
MIN_DEPTH=3
```

### Parameters

| Variable | Description | Default |
|----------|-------------|---------|
| `CAPTURES_PATH` | Capture directory | `/home/smartcam/Camera/Captures` |
| `LOGS_PATH` | Log directory | `/home/smartcam/Logger/Master` |
| `TRIGGER_PERCENT` | Start cleanup | `98` |
| `TARGET_PERCENT` | Stop cleanup | `90` |
| `CHECK_INTERVAL` | Disk check interval (seconds) | `300` |
| `MIN_DEPTH` | Minimum directory depth to delete | `3` |

---

## Installation

Make both scripts executable.

```bash
chmod +x auto_delete.sh setup.sh
```

Run the installer.

```bash
./setup.sh
```

The installer will:

- Install the systemd service
- Enable automatic startup on boot
- Start the cleanup service

---

## Check Service Status

```bash
sudo systemctl status auto_delete.service
```

---

## View Live Logs

```bash
sudo journalctl -u auto_delete.service -f
```

---

## Restart Service

```bash
sudo systemctl restart auto_delete.service
```

---

## Stop Service

```bash
sudo systemctl stop auto_delete.service
```

---

## Disable Service

```bash
sudo systemctl disable auto_delete.service
```

---

## Remove Service

```bash
sudo systemctl stop auto_delete.service
sudo systemctl disable auto_delete.service

sudo rm /etc/systemd/system/auto_delete.service

sudo systemctl daemon-reload
```

---

## Cleanup Logic

```
Check Disk Usage
        │
        ▼
Usage < 98%
        │
      Wait
        │
        ▼
Usage ≥ 98%
        │
        ▼
Delete Oldest Capture Directory
        │
        ▼
No Capture Left?
        │
       Yes
        ▼
Delete Oldest Log Directory
        │
        ▼
Recheck Disk Usage
        │
        ▼
Usage > 90% ?
        │
      Yes ────────────────┐
        │                 │
        └─────────────────┘
        │
       No
        ▼
Stop Cleanup
```

---

## Safety

The script includes several safety mechanisms:

- Only deletes directories inside the configured paths.
- Never deletes the configured root directories.
- Stops automatically when disk usage reaches the target percentage.
- Ignores invalid or unsafe paths.

---

## Requirements

- Ubuntu 20.04+
- Bash
- systemd
- GNU findutils
- sudo privileges for installation

---

## Example Output

```
[2026-07-27 10:30:01] Current disk usage: 98%
[2026-07-27 10:30:01] Starting automatic cleanup.
[2026-07-27 10:30:02] Deleting directory:
/home/smartcam/Camera/Captures/2026/07/01
[2026-07-27 10:30:05] Disk usage after deletion: 95%
[2026-07-27 10:30:08] Disk usage after deletion: 90%
[2026-07-27 10:30:08] Cleanup completed successfully.
```

---

## License

MIT License
