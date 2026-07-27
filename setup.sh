#!/bin/bash

# =========================================================
# Automatic Storage Cleanup Service Installer
# =========================================================

SERVICE_NAME="auto_delete"
SERVICE_FILE="/etc/systemd/system/${SERVICE_NAME}.service"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPT_PATH="$SCRIPT_DIR/auto_delete.sh"

SERVICE_USER="$(whoami)"
SERVICE_GROUP="$(id -gn "$SERVICE_USER")"


if [ ! -f "$SCRIPT_PATH" ]; then
    echo "Error: auto_delete.sh was not found."
    echo "Expected location:"
    echo "$SCRIPT_PATH"
    exit 1
fi


echo "Installing automatic storage cleanup service..."
echo
echo "Script path : $SCRIPT_PATH"
echo "Service user: $SERVICE_USER"
echo "Service group: $SERVICE_GROUP"
echo "Service file: $SERVICE_FILE"
echo


chmod +x "$SCRIPT_PATH"

if [ $? -ne 0 ]; then
    echo "Failed to make auto_delete.sh executable."
    exit 1
fi


sudo tee "$SERVICE_FILE" > /dev/null <<EOF
[Unit]
Description=Automatic Disk Storage Cleanup
After=local-fs.target

[Service]
Type=simple
ExecStart=/bin/bash $SCRIPT_PATH
Restart=always
RestartSec=10
User=$SERVICE_USER
Group=$SERVICE_GROUP

StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF


if [ $? -ne 0 ]; then
    echo "Failed to create systemd service file."
    exit 1
fi


sudo systemctl daemon-reload

if [ $? -ne 0 ]; then
    echo "Failed to reload systemd."
    exit 1
fi


sudo systemctl enable "$SERVICE_NAME.service"

if [ $? -ne 0 ]; then
    echo "Failed to enable service."
    exit 1
fi


sudo systemctl restart "$SERVICE_NAME.service"

if [ $? -ne 0 ]; then
    echo "Failed to start service."
    echo
    echo "Check service logs with:"
    echo "sudo journalctl -u $SERVICE_NAME.service -n 50 --no-pager"
    exit 1
fi


echo
echo "Service installed successfully."
echo
echo "Useful commands:"
echo
echo "Check status:"
echo "sudo systemctl status $SERVICE_NAME.service"
echo
echo "View live logs:"
echo "sudo journalctl -u $SERVICE_NAME.service -f"
echo
echo "Restart service:"
echo "sudo systemctl restart $SERVICE_NAME.service"
echo
echo "Stop service:"
echo "sudo systemctl stop $SERVICE_NAME.service"
echo
echo "Disable service:"
echo "sudo systemctl disable --now $SERVICE_NAME.service"
echo

sudo systemctl status "$SERVICE_NAME.service" --no-pager
