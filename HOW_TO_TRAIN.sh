#!/bin/bash

################################################################################
# RHEL LLM Training - Quick Start Guide for RTX 3050 Mobile
# This script shows you how to train the model step-by-step
################################################################################

cat << 'EOF'
╔════════════════════════════════════════════════════════════════╗
║     How to Train the RHEL LLM Model on RTX 3050 Mobile        ║
╚════════════════════════════════════════════════════════════════╝

Your GPU: NVIDIA GeForce RTX 3050 Laptop GPU (4GB VRAM)
Status: ✅ Environment already set up!

═══════════════════════════════════════════════════════════════
STEP-BY-STEP TRAINING PROCESS
═══════════════════════════════════════════════════════════════

STEP 1: Activate Virtual Environment
────────────────────────────────────────────────────────────────
    source venv/bin/activate

    This activates the Python environment with all dependencies.


STEP 2: Train Custom Tokenizer (2-5 minutes)
────────────────────────────────────────────────────────────────
    python3 train_tokenizer.py

    What it does:
    - Creates vocabulary from your RHCSA dataset
    - Saves tokenizer to: final/rhel_bash_tokenizer.json
    - Shows test tokenization examples


STEP 3: Train the Model (24 seconds with current dataset)
────────────────────────────────────────────────────────────────
    python3 train_model.py

    What happens:
    - Loads 219 training samples
    - Trains for 3 epochs
    - Uses 2GB VRAM (safe for 4GB GPU)
    - Saves model to: rhel_bash_model/

    Monitor GPU while training:
    - Open another terminal
    - Run: watch -n 1 nvidia-smi


STEP 4: Test the Model
────────────────────────────────────────────────────────────────
    python3 inference_test.py

    What it does:
    - Loads trained model
    - Tests with sample RHCSA questions
    - Offers interactive Q&A mode


═══════════════════════════════════════════════════════════════
COMPLETE TRAINING WORKFLOW (All Commands)
═══════════════════════════════════════════════════════════════

Copy and paste these commands:

    # Navigate to project directory
    cd /home/cal/rhel-llm-data

    # Activate environment
    source venv/bin/activate

    # Train tokenizer
    python3 train_tokenizer.py

    # Train model
    python3 train_model.py

    # Test model
    python3 inference_test.py


═══════════════════════════════════════════════════════════════
MONITORING TOOLS
═══════════════════════════════════════════════════════════════

Monitor GPU Usage (Real-time):
    watch -n 1 nvidia-smi

Check GPU Once:
    nvidia-smi

View Training Logs:
    tail -f rhel_bash_model/trainer_state.json

Visual Metrics (TensorBoard):
    source venv/bin/activate
    tensorboard --logdir=./rhel_bash_model
    # Then open: http://localhost:6006


═══════════════════════════════════════════════════════════════
CURRENT STATUS
═══════════════════════════════════════════════════════════════

✅ Setup complete
✅ Tokenizer trained (vocab: 1,044 tokens)
✅ Model trained (38.8M parameters, 74MB)
✅ Model saved to: rhel_bash_model/

⚠️  Note: Current model quality is poor due to small dataset (219 samples)

To improve:
1. Add more examples to: final/training_data_train.jsonl
2. Aim for 1,000+ samples for basic functionality
3. Re-run: python3 train_model.py


═══════════════════════════════════════════════════════════════
GPU CONFIGURATION (Optimized for RTX 3050 4GB)
═══════════════════════════════════════════════════════════════

Current settings in model_config.py:
    - Batch size: 4 (reduced from default 8)
    - Gradient accumulation: 8 steps
    - Effective batch size: 32
    - FP16 precision: Enabled
    - Gradient checkpointing: Enabled
    - Expected VRAM: ~2GB

These settings ensure stable training without OOM errors.


═══════════════════════════════════════════════════════════════
QUICK RE-TRAINING
═══════════════════════════════════════════════════════════════

If you want to train again:

    source venv/bin/activate
    python3 train_model.py

The script will:
- Delete old model in rhel_bash_model/
- Start fresh training
- Complete in ~24 seconds


═══════════════════════════════════════════════════════════════
EXAMPLE: Adding More Training Data
═══════════════════════════════════════════════════════════════

Edit: final/training_data_train.jsonl

Add lines in this format:
{"instruction": "Your question", "input": "", "output": "The answer"}

Examples:
{"instruction": "Create a new partition", "input": "", "output": "fdisk /dev/sda"}
{"instruction": "Mount a filesystem", "input": "", "output": "mount /dev/sda1 /mnt"}
{"instruction": "Check disk usage", "input": "", "output": "df -h"}

After adding data:
    source venv/bin/activate
    python3 train_model.py


═══════════════════════════════════════════════════════════════
FILES CREATED
═══════════════════════════════════════════════════════════════

Configuration:
    model_config.py              - Model and training settings

Training Scripts:
    train_tokenizer.py           - Tokenizer training
    train_model.py               - Model training
    inference_test.py            - Testing/inference

Datasets:
    final/training_data_train.jsonl      - 219 training samples
    final/training_data_validation.jsonl - 27 validation samples
    final/training_data_test.jsonl       - 28 test samples

Outputs:
    final/rhel_bash_tokenizer.json       - Trained tokenizer
    rhel_bash_model/                     - Trained model directory


═══════════════════════════════════════════════════════════════
TROUBLESHOOTING
═══════════════════════════════════════════════════════════════

Out of Memory Error:
    Edit model_config.py:
        "per_device_train_batch_size": 2

CUDA Not Available:
    Check: nvidia-smi
    Reinstall PyTorch:
        pip install torch --index-url https://download.pytorch.org/whl/cu118

Model Not Learning:
    - Need more training data (1,000+ samples)
    - Increase epochs to 10-20
    - Consider using pre-trained model


═══════════════════════════════════════════════════════════════
NEED HELP?
═══════════════════════════════════════════════════════════════

Documentation:
    TRAINING_SUMMARY.md          - Complete training summary
    TRAINING_GUIDE.md            - Detailed training guide
    README.md                    - Project overview
    RHCSA_LLM_MASTER_PLAN.md    - Architecture details

EOF
