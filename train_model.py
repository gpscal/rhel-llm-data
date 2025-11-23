#!/usr/bin/env python3
"""
Train lightweight RHEL/Bash LLM
Optimized for RTX 5060 (8GB VRAM)
"""

import json
import torch
from pathlib import Path
from transformers import (
    AutoTokenizer,
    GPT2Config,
    GPT2LMHeadModel,
    Trainer,
    TrainingArguments,
    DataCollatorForLanguageModeling,
)
from datasets import Dataset
from model_config import MODEL_CONFIG, TRAINING_CONFIG, DATASET_CONFIG

def load_tokenizer():
    """Load custom trained tokenizer"""
    print("Loading tokenizer...")

    tokenizer_path = "./final/rhel_bash_tokenizer.json"

    if not Path(tokenizer_path).exists():
        raise FileNotFoundError(
            f"Tokenizer not found at {tokenizer_path}\n"
            "Please run: python train_tokenizer.py"
        )

    from tokenizers import Tokenizer
    tokenizer = Tokenizer.from_file(tokenizer_path)

    # Convert to HuggingFace PreTrainedTokenizer
    from transformers import PreTrainedTokenizerFast

    hf_tokenizer = PreTrainedTokenizerFast(
        tokenizer_object=tokenizer,
        unk_token="<unk>",
        pad_token="<pad>",
        bos_token="<s>",
        eos_token="</s>",
    )

    print(f"✓ Tokenizer loaded (vocab_size={len(hf_tokenizer)})")
    return hf_tokenizer

def load_dataset(tokenizer, split="train"):
    """Load and preprocess dataset"""
    print(f"\nLoading {split} dataset...")

    file_map = {
        "train": DATASET_CONFIG["train_file"],
        "validation": DATASET_CONFIG["validation_file"],
        "test": DATASET_CONFIG["test_file"],
    }

    file_path = Path(file_map[split])

    if not file_path.exists():
        raise FileNotFoundError(f"Dataset not found: {file_path}")

    # Read JSONL
    data = []
    with open(file_path, 'r') as f:
        for line in f:
            item = json.loads(line)
            # Create training format: instruction + output
            text = f"Question: {item['instruction']}\nAnswer: {item['output']}"
            data.append({"text": text})

    # Convert to HuggingFace Dataset
    dataset = Dataset.from_list(data)

    print(f"✓ Loaded {len(dataset)} samples from {split} split")

    # Tokenize
    def tokenize_function(examples):
        return tokenizer(
            examples["text"],
            padding="max_length",
            truncation=True,
            max_length=DATASET_CONFIG["max_length"],
        )

    print(f"Tokenizing {split} dataset...")
    tokenized_dataset = dataset.map(
        tokenize_function,
        batched=True,
        num_proc=DATASET_CONFIG["preprocessing_num_workers"],
        remove_columns=dataset.column_names,
    )

    print(f"✓ {split} dataset tokenized")
    return tokenized_dataset

def create_model(tokenizer):
    """Create GPT-2 model from scratch with custom config"""
    print("\nCreating model...")

    config = GPT2Config(
        vocab_size=len(tokenizer),
        n_positions=MODEL_CONFIG["max_position_embeddings"],
        n_embd=MODEL_CONFIG["hidden_size"],
        n_layer=MODEL_CONFIG["num_hidden_layers"],
        n_head=MODEL_CONFIG["num_attention_heads"],
        n_inner=MODEL_CONFIG["intermediate_size"],
        activation_function="gelu_new",
        resid_pdrop=MODEL_CONFIG["hidden_dropout_prob"],
        embd_pdrop=MODEL_CONFIG["hidden_dropout_prob"],
        attn_pdrop=MODEL_CONFIG["attention_probs_dropout_prob"],
        bos_token_id=tokenizer.bos_token_id,
        eos_token_id=tokenizer.eos_token_id,
        pad_token_id=tokenizer.pad_token_id,
    )

    # Initialize model from scratch
    model = GPT2LMHeadModel(config)

    # Count parameters
    total_params = sum(p.numel() for p in model.parameters())
    trainable_params = sum(p.numel() for p in model.parameters() if p.requires_grad)

    print(f"✓ Model created")
    print(f"  Total parameters:     {total_params:,}")
    print(f"  Trainable parameters: {trainable_params:,}")
    print(f"  Model size (FP16):    ~{(total_params * 2) / (1024**2):.1f} MB")

    return model

def train(model, tokenizer, train_dataset, eval_dataset):
    """Train the model"""
    print("\n" + "=" * 60)
    print("Starting Training")
    print("=" * 60)

    # Data collator for language modeling
    data_collator = DataCollatorForLanguageModeling(
        tokenizer=tokenizer,
        mlm=False,  # Causal LM (not masked LM)
    )

    # Training arguments
    training_args = TrainingArguments(**TRAINING_CONFIG)

    # Create trainer
    trainer = Trainer(
        model=model,
        args=training_args,
        train_dataset=train_dataset,
        eval_dataset=eval_dataset,
        data_collator=data_collator,
    )

    # Check GPU availability
    if torch.cuda.is_available():
        print(f"\n✓ GPU detected: {torch.cuda.get_device_name(0)}")
        print(f"  VRAM available: {torch.cuda.get_device_properties(0).total_memory / (1024**3):.1f} GB")
    else:
        print("\n⚠ No GPU detected. Training will use CPU (slower)")

    # Train
    print("\nTraining started...")
    trainer.train()

    # Save final model
    print("\nSaving final model...")
    trainer.save_model(TRAINING_CONFIG["output_dir"])
    tokenizer.save_pretrained(TRAINING_CONFIG["output_dir"])

    print(f"\n✓ Model saved to: {TRAINING_CONFIG['output_dir']}")

    return trainer

def evaluate(trainer):
    """Evaluate the trained model"""
    print("\n" + "=" * 60)
    print("Evaluating Model")
    print("=" * 60)

    metrics = trainer.evaluate()

    print("\nEvaluation Results:")
    for key, value in metrics.items():
        print(f"  {key}: {value:.4f}")

    return metrics

def main():
    print("=" * 60)
    print("RHEL/Bash LLM Training")
    print("=" * 60)

    # Load tokenizer
    tokenizer = load_tokenizer()

    # Load datasets
    train_dataset = load_dataset(tokenizer, split="train")
    eval_dataset = load_dataset(tokenizer, split="validation")

    # Create model
    model = create_model(tokenizer)

    # Train model
    trainer = train(model, tokenizer, train_dataset, eval_dataset)

    # Evaluate model
    evaluate(trainer)

    print("\n" + "=" * 60)
    print("✓ Training Complete!")
    print("=" * 60)
    print(f"\nModel saved to: {TRAINING_CONFIG['output_dir']}")
    print("\nNext steps:")
    print("1. Test inference: python inference_test.py")
    print("2. Deploy as RPM: python create_rpm.py")

if __name__ == "__main__":
    main()
