# RHEL/Bash LLM Training Quick Start Guide

## Current Status: ✓ Ready for Training

✓ Dataset collected (274 samples)
✓ Training scripts created
✓ Setup script prepared
⏳ Installing dependencies...

## Training Steps

### Step 1: Complete Setup (In Progress)

The setup script is currently running and will:
- Install PyTorch with CUDA 13.0 support
- Install transformers, datasets, and other dependencies
- Verify GPU availability
- Check dataset files

**Wait for setup to complete** (5-10 minutes)

### Step 2: Train Custom Tokenizer (~2-5 minutes)

```bash
source venv/bin/activate
python train_tokenizer.py
```

**What it does:**
- Creates BPE tokenizer with 8,192 vocabulary
- Optimizes for RHEL/Bash command syntax
- Saves to: `final/rhel_bash_tokenizer.json`

### Step 3: Train the Model (~2-4 hours on RTX 5060)

```bash
python train_model.py
```

**What it does:**
- Creates GPT-2 style model (45M parameters)
- Trains for 3 epochs on 219 training samples
- Uses FP16 mixed precision
- Saves to: `rhel_bash_model/`

**Monitor training:**
```bash
# Terminal 1: Run training
python train_model.py

# Terminal 2: Monitor GPU
watch -n 1 nvidia-smi

# Terminal 3: Monitor metrics
source venv/bin/activate
tensorboard --logdir=./rhel_bash_model
# Open http://localhost:6006 in browser
```

### Step 4: Test the Model (~5 minutes)

```bash
python inference_test.py
```

**What it does:**
- Loads trained model
- Tests with sample RHCSA questions
- Provides interactive Q&A mode

## Expected Results

### Training Metrics

After 3 epochs, you should see:
- Training loss: ~2.5-3.5 (lower is better)
- Validation loss: ~3.0-4.0
- Perplexity: ~20-50

**Note:** Small dataset (274 samples) means limited generalization. Model will work best for patterns similar to training data.

### Example Outputs

**Input:** "How do I create an LVM logical volume with 500MB size?"

**Expected output:** "lvcreate -L 500M -n lv_name vg_name"

**Note:** Quality depends on training data coverage. You may need to fine-tune or expand dataset for better results.

## Troubleshooting

### Setup Script Taking Too Long

PyTorch installation can take 5-10 minutes. Check progress:
```bash
# In another terminal
ps aux | grep setup_training
```

### Out of Memory During Training

Edit `model_config.py`:
```python
TRAINING_CONFIG = {
    "per_device_train_batch_size": 4,  # Reduce from 8
    "gradient_accumulation_steps": 8,  # Increase
}
```

### CUDA Version Mismatch

If you get CUDA errors:
```bash
# Check CUDA version
nvidia-smi

# Reinstall matching PyTorch
source venv/bin/activate
pip install torch --index-url https://download.pytorch.org/whl/cu118  # or cu121
```

### Dataset Not Found

Re-run dataset collection:
```bash
./collect_llm_datasets.sh /home/cal/rhel-llm-data
```

## Performance Tips

### Faster Training

1. **Use smaller model:**
   - Edit `model_config.py`
   - Reduce `num_hidden_layers` from 12 to 6
   - Reduces training time by ~50%

2. **Increase batch size** (if you have VRAM):
   - Change `per_device_train_batch_size` to 16
   - Faster convergence

3. **Use gradient checkpointing:**
   - Already enabled in config
   - Trades compute for memory

### Better Model Quality

1. **Expand dataset:**
   - Add more RHCSA Q&A pairs to `final/training_data_train.jsonl`
   - Format: `{"instruction": "question", "input": "", "output": "answer"}`

2. **Train longer:**
   - Increase `num_train_epochs` from 3 to 5-10
   - Watch for overfitting (validation loss increases)

3. **Fine-tune on specific topics:**
   - Create topic-specific datasets (LVM, networking, etc.)
   - Fine-tune base model on each

## Next Steps After Training

### Option 1: Local CLI Tool

Create alias for easy access:
```bash
echo 'alias rhel-llm="python /home/cal/rhel-llm-data/inference_test.py"' >> ~/.bashrc
source ~/.bashrc

# Use it
rhel-llm
```

### Option 2: Deploy as RPM

See `RHCSA_LLM_MASTER_PLAN.md` section on RPM packaging

### Option 3: Web API

Create simple API server:
```python
# api_server.py
from flask import Flask, request, jsonify
from inference_test import RHELBashLLM

app = Flask(__name__)
llm = RHELBashLLM()

@app.route('/ask', methods=['POST'])
def ask():
    question = request.json.get('question')
    answer = llm.ask_rhcsa(question)
    return jsonify({'answer': answer})

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000)
```

## Estimated Timeline

```
Setup:              5-10 minutes   (In Progress)
Train Tokenizer:    2-5 minutes
Train Model:        2-4 hours      (RTX 5060)
Test Model:         5 minutes
─────────────────────────────────────────
Total:              ~3-4.5 hours
```

## Questions?

- Check `README.md` for full documentation
- Review `RHCSA_LLM_MASTER_PLAN.md` for architecture details
- See `model_config.py` for configuration options
