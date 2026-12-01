#!/bin/bash
set -euo pipefail

REPO_URL="https://github.com/jakobnietzsche/ARENA.git"
REPO_BRANCH="${REPO_BRANCH:-linear-probes}"
REPO_DIR="/opt/ARENA_3.0"
GLOBAL_DIR="/workspace"
VENV_DIR="/opt/arena-py311"
PYTHON="$VENV_DIR/bin/python"

# Keep package caches and managed Python installations on the container disk.
export UV_CACHE_DIR="/opt/arena-cache/uv"
export PIP_CACHE_DIR="/opt/arena-cache/pip"
export UV_PYTHON_INSTALL_DIR="/opt/arena-python"
export PATH="/opt/arena-uv:$HOME/.local/bin:$PATH"

# Clone repository
if [ ! -d "$REPO_DIR/.git" ]; then
    git clone --branch "$REPO_BRANCH" "$REPO_URL" "$REPO_DIR"
fi

cd "$REPO_DIR"

# Python 3.11 is needed for the Atari dependencies pinned in requirements.txt.
if ! "$PYTHON" -m pip --version >/dev/null 2>&1; then
    if ! command -v uv >/dev/null 2>&1; then
        curl -fsSL https://astral.sh/uv/install.sh | env UV_UNMANAGED_INSTALL=/opt/arena-uv sh
    fi
    uv venv --python 3.11 --seed --allow-existing "$VENV_DIR"
fi

"$PYTHON" -c '
import sys

if sys.version_info[:2] != (3, 11):
    sys.exit(f"Expected Python 3.11 at {sys.executable}, found {sys.version.split()[0]}.")
print(f"Using Python {sys.version.split()[0]}")
'

# Install dependencies
"$PYTHON" -m pip install --upgrade pip setuptools wheel
# The course's CircuitsVis build requires NumPy 1.x. PyArrow 26 requires NumPy 2.
"$PYTHON" -m pip install -r requirements.txt 'pyarrow<26'

# Register Jupyter kernel
"$PYTHON" -m ipykernel install --user \
    --name arena-py311 \
    --display-name "Python (ARENA 3.11)"

# Prepare persistent storage directories
if mountpoint -q "$GLOBAL_DIR"; then
    mkdir -p "$GLOBAL_DIR/models"
    mkdir -p "$GLOBAL_DIR/datasets"
    mkdir -p "$GLOBAL_DIR/results"
else
    echo "Warning: Global Volume not mounted."
fi

# Verify GPU availability
"$PYTHON" -c "import torch; print('CUDA available:', torch.cuda.is_available())"

echo "ARENA setup complete!"
