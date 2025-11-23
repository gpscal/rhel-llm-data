#!/bin/bash

################################################################################
# RHEL/Bash LLM Training Environment Setup
# Sets up virtual environment and installs all dependencies
################################################################################

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log() {
    echo -e "${BLUE}[$(date '+%Y-%m-%d %H:%M:%S')]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1" >&2
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

echo -e "${BLUE}"
cat << 'ASCII_ART'
╔════════════════════════════════════════════════════════════════╗
║         RHEL/Bash LLM Training Environment Setup              ║
║                                                                ║
║  This script will:                                             ║
║  1. Create Python virtual environment                          ║
║  2. Install PyTorch and dependencies                           ║
║  3. Verify GPU availability                                    ║
║  4. Check dataset files                                        ║
║                                                                ║
║  Estimated time: 5-10 minutes                                  ║
║  Disk space required: ~5GB                                     ║
╔════════════════════════════════════════════════════════════════╝
ASCII_ART
echo -e "${NC}"

log "Starting setup..."

# Check Python version
log "Checking Python version..."
PYTHON_VERSION=$(python3 --version 2>&1 | awk '{print $2}')
PYTHON_MAJOR=$(echo $PYTHON_VERSION | cut -d. -f1)
PYTHON_MINOR=$(echo $PYTHON_VERSION | cut -d. -f2)

if [ "$PYTHON_MAJOR" -lt 3 ] || ([ "$PYTHON_MAJOR" -eq 3 ] && [ "$PYTHON_MINOR" -lt 8 ]); then
    log_error "Python 3.8+ required (found: $PYTHON_VERSION)"
    exit 1
fi

log_success "Python version: $PYTHON_VERSION"

# Create virtual environment
if [ -d "venv" ]; then
    log_warning "Virtual environment already exists"
else
    log "Creating virtual environment..."
    python3 -m venv venv
    log_success "Virtual environment created"
fi

# Activate virtual environment
log "Activating virtual environment..."
source venv/bin/activate

# Upgrade pip
log "Upgrading pip..."
pip install --upgrade pip setuptools wheel --quiet

# Install PyTorch (with CUDA support if available)
log "Installing PyTorch..."

# Detect CUDA
if command -v nvidia-smi &> /dev/null; then
    CUDA_VERSION=$(nvidia-smi | grep -oP "CUDA Version: \K[0-9.]+")
    log "CUDA detected: $CUDA_VERSION"

    # Install PyTorch with CUDA
    pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu118 --quiet

else
    log_warning "No CUDA detected. Installing CPU-only PyTorch"
    pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cpu --quiet
fi

log_success "PyTorch installed"

# Install remaining dependencies
log "Installing dependencies from requirements.txt..."
pip install -r requirements.txt --quiet

log_success "All dependencies installed"

# Verify GPU availability
log "Verifying setup..."
python3 << 'PYTHON_VERIFY'
import torch
print("\n" + "=" * 60)
print("Environment Verification")
print("=" * 60)
print(f"PyTorch version:  {torch.__version__}")
print(f"CUDA available:   {torch.cuda.is_available()}")

if torch.cuda.is_available():
    print(f"CUDA version:     {torch.version.cuda}")
    print(f"GPU:              {torch.cuda.get_device_name(0)}")
    print(f"GPU memory:       {torch.cuda.get_device_properties(0).total_memory / (1024**3):.1f} GB")
else:
    print("Running on CPU (training will be slower)")

print("=" * 60)
PYTHON_VERIFY

# Check dataset files
log "Checking dataset files..."

REQUIRED_FILES=(
    "final/training_data_train.jsonl"
    "final/training_data_validation.jsonl"
    "final/training_data_test.jsonl"
)

MISSING_FILES=()

for file in "${REQUIRED_FILES[@]}"; do
    if [ ! -f "$file" ]; then
        MISSING_FILES+=("$file")
    fi
done

if [ ${#MISSING_FILES[@]} -eq 0 ]; then
    log_success "All dataset files found"
else
    log_error "Missing dataset files:"
    for file in "${MISSING_FILES[@]}"; do
        echo "  - $file"
    done
    log_warning "Run: ./collect_llm_datasets.sh to generate datasets"
fi

# Check model configuration
log "Estimating model size..."
python3 model_config.py

echo ""
log_success "Setup complete!"
echo ""

echo -e "${GREEN}Next Steps:${NC}"
echo "1. Activate virtual environment: ${BLUE}source venv/bin/activate${NC}"
echo "2. Train tokenizer:              ${BLUE}python train_tokenizer.py${NC}"
echo "3. Train model:                  ${BLUE}python train_model.py${NC}"
echo "4. Test inference:               ${BLUE}python inference_test.py${NC}"
echo ""

echo -e "${YELLOW}Training Tips:${NC}"
echo "- Monitor GPU usage: ${BLUE}watch -n 1 nvidia-smi${NC}"
echo "- Monitor training: ${BLUE}tensorboard --logdir=./rhel_bash_model${NC}"
echo "- Adjust batch size in model_config.py if you run out of VRAM"
echo ""
