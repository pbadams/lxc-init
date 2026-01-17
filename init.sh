#!/bin/bash

## Initialization script for LXC container
## Installs and configures:
## - System updates
## - Screenfetch
## - Docker
## - Tailscale with SSH enabled 

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}================================${NC}"
echo -e "${GREEN}LXC Container Setup Script${NC}"
echo -e "${GREEN}================================${NC}\n"

# Check if running as root
if [[ $EUID -ne 0 ]]; then
   echo -e "${RED}This script must be run as root${NC}" 
   exit 1
fi

# Prompt for Tailscale authkey if not set
if [ -z "$TAILSCALE_AUTHKEY" ]; then
    echo -e "${YELLOW}Enter your Tailscale authkey:${NC}"
    read -r TAILSCALE_AUTHKEY
    if [ -z "$TAILSCALE_AUTHKEY" ]; then
        echo -e "${RED}Tailscale authkey is required!${NC}"
        exit 1
    fi
fi

# Update and upgrade system
echo -e "\n${GREEN}[1/4] Updating and upgrading system...${NC}"
apt-get update -qq
apt-get upgrade -y -qq
echo -e "${GREEN}✓ System updated${NC}"

# Install screenfetch
echo -e "\n${GREEN}[2/4] Installing and configuring screenfetch...${NC}"
apt-get install -y -qq screenfetch

# Add screenfetch to bashrc for all users
echo "screenfetch" >> /etc/bash.bashrc
echo -e "${GREEN}✓ Screenfetch installed and configured${NC}"

# Install Docker
echo -e "\n${GREEN}[3/4] Installing Docker...${NC}"
apt-get install -y -qq ca-certificates curl gnupg lsb-release

# Add Docker's official GPG key
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/debian/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
chmod a+r /etc/apt/keyrings/docker.gpg

# Set up Docker repository
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/debian \
  $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
  tee /etc/apt/sources.list.d/docker.list > /dev/null

# Install Docker Engine
apt-get update -qq
apt-get install -y -qq docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# Start and enable Docker
systemctl enable docker
systemctl start docker

echo -e "${GREEN}✓ Docker installed and running${NC}"

# Install Tailscale
echo -e "\n${GREEN}[4/4] Installing and configuring Tailscale...${NC}"
curl -fsSL https://tailscale.com/install.sh | sh

# Start Tailscale with authkey and SSH enabled
tailscale up --authkey="$TAILSCALE_AUTHKEY" --ssh

echo -e "${GREEN}✓ Tailscale installed and connected${NC}"

# Print summary
echo -e "\n${GREEN}================================${NC}"
echo -e "${GREEN}Setup Complete!${NC}"
echo -e "${GREEN}================================${NC}"
echo -e "\n${GREEN}Installed:${NC}"
echo -e "  ✓ System updates"
echo -e "  ✓ Screenfetch (runs on bash start)"
echo -e "  ✓ Docker ($(docker --version))"
echo -e "  ✓ Tailscale with SSH enabled"
echo -e "\n${YELLOW}Tailscale Status:${NC}"
tailscale status
echo -e "\n${YELLOW}Tailscale DNS Name:${NC}"
TAILSCALE_HOSTNAME=$(tailscale status --json | grep -o '"DNSName":"[^"]*"' | cut -d'"' -f4 | head -1)
if [ -n "$TAILSCALE_HOSTNAME" ]; then
    echo -e "${GREEN}  $TAILSCALE_HOSTNAME${NC}"
else
    echo -e "${YELLOW}  DNS name not yet available${NC}"
fi
echo -e "\n${GREEN}You can now access this container via Tailscale SSH!${NC}"
echo -e "${YELLOW}Start a new bash session to see screenfetch in action.${NC}\n"