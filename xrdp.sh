#!/usr/bin/env bash
#
# setup-xrdp-chrome.sh
# Installs xrdp + a lightweight desktop (XFCE) + Google Chrome on Ubuntu 22.04
# Run as: sudo bash setup-xrdp-chrome.sh
#
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  echo "Please run this script with sudo/root: sudo bash $0"
  exit 1
fi

echo "==> Updating package lists..."
apt update -y

echo "==> Installing XFCE desktop (lightweight, works well with xrdp)..."
DEBIAN_FRONTEND=noninteractive apt install -y xfce4 xfce4-goodies

echo "==> Installing xrdp..."
apt install -y xrdp

echo "==> Adding xrdp user to ssl-cert group (needed for cert access)..."
adduser xrdp ssl-cert || true

echo "==> Configuring XFCE as the default session for xrdp..."
echo "xfce4-session" > /etc/skel/.xsession

# Also set it for the user who invoked sudo, if any
if [[ -n "${SUDO_USER:-}" ]]; then
  REAL_HOME=$(eval echo "~${SUDO_USER}")
  echo "xfce4-session" > "${REAL_HOME}/.xsession"
  chown "${SUDO_USER}:${SUDO_USER}" "${REAL_HOME}/.xsession"
fi

echo "==> Backing up and adjusting xrdp startwm.sh..."
cp /etc/xrdp/startwm.sh /etc/xrdp/startwm.sh.bak
sed -i '/^test -x/i startxfce4' /etc/xrdp/startwm.sh || true

echo "==> Installing Google Chrome..."
TMP_DEB="/tmp/google-chrome-stable_current_amd64.deb"
wget -q -O "$TMP_DEB" https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb
apt install -y "$TMP_DEB"
rm -f "$TMP_DEB"

echo "==> Enabling and restarting xrdp service..."
systemctl enable xrdp
systemctl restart xrdp

echo "==> Opening firewall port 3389 (if ufw is active)..."
if command -v ufw >/dev/null 2>&1; then
  ufw allow 3389/tcp || true
fi

echo ""
echo "============================================="
echo " Done!"
echo " Connect via RDP to this machine's IP on port 3389"
echo " Use your normal Linux username/password to log in."
echo " Chrome is installed and ready in the XFCE session."
echo "============================================="
