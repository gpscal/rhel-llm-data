"""
Model configuration for RHEL/Bash lightweight LLM
Optimized for RTX 5060 (8GB VRAM) training
"""

import torch

MODEL_CONFIG = {
    # Model Architecture
    "vocab_size": 8192,              # Lightweight tokenizer
    "hidden_size": 512,               # 512D embeddings (balanced)
    "num_hidden_layers": 12,          # 12 transformer blocks
    "num_attention_heads": 8,         # 8 attention heads
    "intermediate_size": 2048,        # MLP hidden dimension
    "max_position_embeddings": 1024,  # Context length
    "hidden_dropout_prob": 0.1,
    "attention_probs_dropout_prob": 0.1,

    # Training Configuration
    "dtype": torch.float16,           # FP16 for GPU memory efficiency
    "gradient_checkpointing": True,   # Save VRAM during training
}

# Training Hyperparameters
TRAINING_CONFIG = {
    "output_dir": "./rhel_bash_model",
    "num_train_epochs": 3,
    "per_device_train_batch_size": 4,      # Adjusted for 4GB VRAM (RTX 3050)
    "per_device_eval_batch_size": 4,
    "gradient_accumulation_steps": 8,      # Effective batch size = 32
    "learning_rate": 5e-5,
    "weight_decay": 0.01,
    "warmup_steps": 500,
    "logging_steps": 50,
    "save_steps": 500,
    "eval_steps": 500,
    "save_total_limit": 3,
    "fp16": True,                          # Enable mixed precision
    "dataloader_num_workers": 4,
    "remove_unused_columns": False,
    "report_to": ["tensorboard"],
}

# LoRA Fine-tuning Configuration
LORA_CONFIG = {
    "r": 16,                    # Low-rank dimension
    "lora_alpha": 32,           # Scaling factor
    "target_modules": ["c_attn", "c_proj"],  # Which layers to apply LoRA
    "lora_dropout": 0.05,
    "bias": "none",
    "task_type": "CAUSAL_LM",
}

# Dataset Configuration
DATASET_CONFIG = {
    "train_file": "./final/training_data_train.jsonl",
    "validation_file": "./final/training_data_validation.jsonl",
    "test_file": "./final/training_data_test.jsonl",
    "max_length": 512,
    "preprocessing_num_workers": 4,
}

# Tokenizer Configuration
TOKENIZER_CONFIG = {
    "vocab_size": 8192,
    "min_frequency": 2,
    "special_tokens": ["<unk>", "<pad>", "<s>", "</s>"],
}

def get_model_size_estimate():
    """Estimate model size in MB"""
    config = MODEL_CONFIG

    # Embeddings
    token_emb = config["vocab_size"] * config["hidden_size"]
    pos_emb = config["max_position_embeddings"] * config["hidden_size"]

    # Transformer layers
    attention_params = 4 * config["hidden_size"] * config["hidden_size"]  # Q, K, V, O
    mlp_params = 2 * config["hidden_size"] * config["intermediate_size"]  # up + down
    layer_params = attention_params + mlp_params
    total_layer_params = layer_params * config["num_hidden_layers"]

    # Layer norms (approximate)
    ln_params = 2 * config["hidden_size"] * config["num_hidden_layers"]

    # Total parameters
    total_params = token_emb + pos_emb + total_layer_params + ln_params

    # Size in MB (FP16 = 2 bytes per param)
    size_mb = (total_params * 2) / (1024 * 1024)

    return {
        "total_params": total_params,
        "size_fp16_mb": size_mb,
        "size_fp32_mb": size_mb * 2,
    }

if __name__ == "__main__":
    stats = get_model_size_estimate()
    print("=" * 60)
    print("RHEL/Bash LLM Model Configuration")
    print("=" * 60)
    print(f"Total Parameters:  {stats['total_params']:,}")
    print(f"Model Size (FP16): {stats['size_fp16_mb']:.1f} MB")
    print(f"Model Size (FP32): {stats['size_fp32_mb']:.1f} MB")
    print("\nOptimized for RTX 5060 (8GB VRAM)")
    print("=" * 60)
