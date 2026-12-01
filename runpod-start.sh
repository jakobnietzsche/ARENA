#!/bin/bash
set -euo pipefail

REPO_URL="https://github.com/jakobnietzsche/ARENA.git"
REPO_BRANCH="${REPO_BRANCH:-linear-probes}"
REPO_DIR="/workspace/ARENA_3.0"
GLOBAL_DIR="/workspace-global"
VENV_DIR="/opt/arena-venv"

# Clone repository
mkdir -p /workspace

if [ ! -d "$REPO_DIR/.git" ]; then
    git clone --branch "$REPO_BRANCH" "$REPO_URL" "$REPO_DIR"
fi

cd "$REPO_DIR"

# Create Python environment
if [ ! -d "$VENV_DIR" ]; then
    python -m venv --system-site-packages "$VENV_DIR"
fi

source "$VENV_DIR/bin/activate"

# Install dependencies
python -m pip install --upgrade pip setuptools wheel
python -m pip install -r requirements.txt

# Register Jupyter kernel
python -m ipykernel install --user \
    --name arena \
    --display-name "Python (ARENA)"

# Prepare persistent storage directories
if mountpoint -q "$GLOBAL_DIR"; then
    mkdir -p "$GLOBAL_DIR/models"
    mkdir -p "$GLOBAL_DIR/datasets"
    mkdir -p "$GLOBAL_DIR/results"
else
    echo "Warning: Global Volume not mounted."
fi

# Verify GPU availability
python -c "import torch; print('CUDA available:', torch.cuda.is_available())"

echo "ARENA setup complete!"
