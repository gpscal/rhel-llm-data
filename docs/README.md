# RHEL/Bash Lightweight LLM Training

Complete pipeline for training a lightweight language model specialized in RHCSA exam preparation and Bash scripting.

## Overview

- **Model Size:** 30-50M parameters (~90MB FP16)
- **Hardware:** Optimized for RTX 5060 (8GB VRAM)
- **Dataset:** 274 RHCSA/Bash command-description pairs
- **Training Time:** ~2-4 hours on RTX 5060

## Quick Start

### 1. Collect Datasets (✓ COMPLETED)

```bash
./collect_llm_datasets.sh /home/cal/rhel-llm-data
```

**Status:** ✓ 274 training samples collected

### 2. Setup Training Environment

```bash
chmod +x setup_training.sh
./setup_training.sh
```

This will:
- Create Python virtual environment
- Install PyTorch with CUDA support
- Install all dependencies
- Verify GPU availability
- Check dataset files

### 3. Train Custom Tokenizer

```bash
source venv/bin/activate
python train_tokenizer.py
```

Creates a BPE tokenizer with 8,192 vocabulary optimized for RHEL/Bash commands.

**Output:** `final/rhel_bash_tokenizer.json`

### 4. Train the Model

```bash
python train_model.py
```

Trains GPT-2 style model from scratch:
- 12 transformer layers
- 512 hidden dimensions
- 8 attention heads
- FP16 mixed precision

**Output:** `rhel_bash_model/` directory with trained model

**Monitoring:**
```bash
# Monitor GPU usage
watch -n 1 nvidia-smi

# Monitor training metrics
tensorboard --logdir=./rhel_bash_model
```

### 5. Test the Model

```bash
python inference_test.py
```

Tests model with sample RHCSA questions and provides interactive Q&A mode.

## Project Structure

```
rhel-llm-data/
├── collect_llm_datasets.sh       # Dataset collection script (✓ completed)
├── setup_training.sh             # Environment setup script
├── requirements.txt              # Python dependencies
├── model_config.py               # Model architecture configuration
├── train_tokenizer.py            # Tokenizer training script
├── train_model.py                # Main training script
├── inference_test.py             # Testing script
│
├── raw/                          # Raw datasets from GitHub
├── cleaned/                      # Cleaned text data
├── final/                        # Training datasets (JSONL)
│   ├── training_data_train.jsonl        (219 samples)
│   ├── training_data_validation.jsonl   (27 samples)
│   ├── training_data_test.jsonl         (28 samples)
│   └── dataset_stats.txt
│
├── rhel_bash_model/              # Trained model output (created during training)
│   ├── pytorch_model.bin
│   ├── config.json
│   └── tokenizer files
│
└── venv/                         # Python virtual environment
```

## Configuration

### Model Architecture (model_config.py)

```python
MODEL_CONFIG = {
    "vocab_size": 8192,
    "hidden_size": 512,
    "num_hidden_layers": 12,
    "num_attention_heads": 8,
    "max_position_embeddings": 1024,
}
```

**Estimated Model Size:**
- Parameters: ~45M
- FP16: ~90MB
- FP32: ~180MB

### Training Settings (model_config.py)

```python
TRAINING_CONFIG = {
    "num_train_epochs": 3,
    "per_device_train_batch_size": 8,
    "gradient_accumulation_steps": 4,  # Effective batch: 32
    "learning_rate": 5e-5,
    "fp16": True,  # Mixed precision
}
```

**VRAM Usage:** ~4-6GB with current settings

**Adjust for your GPU:**
- 8GB VRAM: `batch_size=8` (current)
- 4GB VRAM: `batch_size=4`, `gradient_accumulation_steps=8`
- 16GB VRAM: `batch_size=16`, `gradient_accumulation_steps=2`

## Dataset Statistics

```
Total samples:           274
Unique instructions:     264 (96.4%)
Unique outputs:          274 (100.0%)

Train split:             219 samples (80%)
Validation split:        27 samples (10%)
Test split:              28 samples (10%)

Top commands:
  echo       : 28 (10.2%)
  if         : 6 (2.2%)
  cat        : 3 (1.1%)
```

## Troubleshooting

### Out of Memory (OOM) Error

Reduce batch size in `model_config.py`:

```python
TRAINING_CONFIG = {
    "per_device_train_batch_size": 4,  # Reduce from 8
    "gradient_accumulation_steps": 8,  # Increase to maintain effective batch size
}
```

### CUDA Not Available

The scripts will automatically fall back to CPU training (slower but functional).

To enable CUDA:
1. Install NVIDIA drivers
2. Install CUDA toolkit
3. Reinstall PyTorch: `pip install torch --index-url https://download.pytorch.org/whl/cu118`

### Dataset Files Not Found

Re-run dataset collection:
```bash
./collect_llm_datasets.sh /home/cal/rhel-llm-data
```

## Next Steps After Training

### 1. Model Evaluation

```bash
python inference_test.py
```

### 2. Deployment Options

**Option A: Local CLI Tool**
```bash
# Use directly with Python
python inference_test.py

# Or create alias
alias rhel-llm="python /home/cal/rhel-llm-data/inference_test.py"
```

**Option B: RPM Package**
- Package model as RHEL RPM
- Deploy to multiple machines
- See `RHCSA_LLM_MASTER_PLAN.md` for RPM creation guide

**Option C: API Server**
- Create Flask/FastAPI endpoint
- Serve model via REST API
- Enable remote access

### 3. Fine-tuning

Add more RHCSA-specific data and fine-tune:
```bash
# Add more examples to final/training_data_train.jsonl
# Re-run training
python train_model.py --resume_from_checkpoint=rhel_bash_model/checkpoint-xxx
```

## Performance Expectations

### Training Time (RTX 5060)
- Tokenizer: ~2-5 minutes
- Model training (3 epochs): ~2-4 hours
- Total: ~2-4 hours

### Inference Speed
- RTX 5060: ~50-100 tokens/sec
- RTX 3050: ~30-50 tokens/sec
- CPU: ~5-10 tokens/sec

### Model Quality
- Small dataset (274 samples) = Limited generalization
- Best for: Common RHCSA commands and patterns
- Consider: Fine-tuning on larger dataset for production use

## Resources

- **Master Plan:** `RHCSA_LLM_MASTER_PLAN.md`
- **Quick Reference:** `QUICK_REFERENCE_SUMMARY.md`
- **Shortcuts:** `QUICK_SHORTCUTS.sh`

## License

MIT License - See individual dataset licenses in `raw/` directory

## Support

Issues or questions? Check:
1. `collection.log` for dataset collection errors
2. `rhel_bash_model/runs/` for training logs
3. CUDA/PyTorch installation guides for GPU issues
