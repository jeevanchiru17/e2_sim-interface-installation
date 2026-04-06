#!/bin/bash

# Complete E2 KPM Simulator build script for fresh Ubuntu
# Installs everything needed and builds the Docker image from scratch
# Run as: bash build-e2sim-ubuntu.sh

set -e

echo "========================================="
echo "E2 KPM Simulator - Ubuntu Setup & Build"
echo "========================================="
echo ""

# Step 1: Install Docker
echo "[1/4] Checking and installing Docker..."

if ! command -v docker &> /dev/null; then
    echo "  Installing Docker..."
    sudo apt-get update
    sudo apt-get install -y ca-certificates curl gnupg lsb-release
    
    # Add Docker GPG key
    sudo mkdir -p /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
    
    # Add Docker repo
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
    
    # Install Docker
    sudo apt-get update
    sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
    
    # Add current user to docker group (no sudo needed)
    sudo usermod -aG docker $USER
    
    echo "  ✓ Docker installed"
    echo ""
    echo "  NOTE: You may need to run: newgrp docker"
    echo "  Or log out and back in for group changes to take effect"
else
    echo "  ✓ Docker already installed"
fi
echo ""

# Step 2: Install Git
echo "[2/4] Checking and installing Git..."

if ! command -v git &> /dev/null; then
    echo "  Installing Git..."
    sudo apt-get update
    sudo apt-get install -y git
    echo "  ✓ Git installed"
else
    echo "  ✓ Git already installed"
fi
echo ""

# Step 3: Clone repository
echo "[3/4] Cloning e2sim repository..."

BUILD_DIR="$HOME/e2-interface"
if [ -d "$BUILD_DIR" ]; then
    echo "  Directory $BUILD_DIR exists, removing old clone..."
    rm -rf "$BUILD_DIR"
fi

git clone https://gerrit.o-ran-sc.org/r/sim/e2-interface "$BUILD_DIR"
cd "$BUILD_DIR"
echo "  ✓ Repository cloned to $BUILD_DIR"
echo ""

# Step 4: Build Docker image
echo "[4/4] Building Docker image..."

if [ ! -f "e2sim/Dockerfile_kpm" ]; then
    echo "ERROR: Dockerfile_kpm not found!"
    exit 1
fi

cd e2sim

# Start Docker if not running
sudo systemctl start docker 2>/dev/null || true

# Check if buildx is available, create builder if needed
echo "  Setting up Docker buildx for cross-platform build..."
if ! docker buildx ls | grep -q "multiarch"; then
    docker buildx create --name multiarch --use 2>/dev/null || docker buildx use multiarch 2>/dev/null || true
fi

docker buildx build \
    --platform linux/amd64 \
    -f Dockerfile_kpm \
    -t e2sim-kpm:latest \
    --load \
    .

echo "  ✓ Docker image built successfully"
echo ""

echo "========================================="
echo "✓ BUILD COMPLETE!"
echo "========================================="
echo ""
echo "Image name: e2sim-kpm:latest"
echo ""
echo "Next steps:"
echo "1. Start your RIC (Near-RT RIC with E2T agent)"
echo "2. Get RIC IP and port (default: 36422)"
echo "3. Run the simulator:"
echo ""
echo "   docker run e2sim-kpm:latest kpm_sim <RIC_IP> <RIC_PORT>"
echo ""
echo "Example:"
echo "   docker run e2sim-kpm:latest kpm_sim 10.0.0.100 36422"
echo ""
echo "Source directory: $BUILD_DIR"
echo "========================================="
