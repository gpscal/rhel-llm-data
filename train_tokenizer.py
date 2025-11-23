#!/usr/bin/env python3
"""
Train a custom BPE tokenizer for RHEL/Bash LLM
Optimized vocabulary for system administration and bash scripting
"""

import json
from pathlib import Path
from tokenizers import Tokenizer
from tokenizers.models import BPE
from tokenizers.trainers import BpeTrainer
from tokenizers.pre_tokenizers import Whitespace
from tokenizers.processors import TemplateProcessing
from model_config import TOKENIZER_CONFIG, DATASET_CONFIG

def prepare_training_data():
    """
    Extract text from JSONL dataset for tokenizer training
    """
    print("Preparing training data for tokenizer...")

    train_file = Path(DATASET_CONFIG["train_file"])
    output_file = Path("./final/tokenizer_training_data.txt")

    texts = []

    # Read training data
    with open(train_file, 'r') as f:
        for line in f:
            item = json.loads(line)
            # Combine instruction and output for vocabulary coverage
            text = f"{item['instruction']} {item['output']}"
            texts.append(text)

    # Write to text file for tokenizer training
    with open(output_file, 'w') as f:
        f.write('\n'.join(texts))

    print(f"✓ Prepared {len(texts)} samples for tokenizer training")
    print(f"✓ Saved to: {output_file}")

    return str(output_file)

def train_tokenizer(training_file):
    """
    Train BPE tokenizer with RHEL/Bash-specific vocabulary
    """
    print("\nTraining BPE tokenizer...")

    # Initialize tokenizer with BPE model
    tokenizer = Tokenizer(BPE(unk_token="<unk>"))

    # Use whitespace pre-tokenizer (preserves shell syntax)
    tokenizer.pre_tokenizer = Whitespace()

    # Configure trainer
    trainer = BpeTrainer(
        vocab_size=TOKENIZER_CONFIG["vocab_size"],
        min_frequency=TOKENIZER_CONFIG["min_frequency"],
        special_tokens=TOKENIZER_CONFIG["special_tokens"],
        show_progress=True,
    )

    # Train on dataset
    print(f"Training on: {training_file}")
    tokenizer.train([training_file], trainer)

    # Add post-processor for special tokens
    tokenizer.post_processor = TemplateProcessing(
        single="<s> $A </s>",
        special_tokens=[
            ("<s>", tokenizer.token_to_id("<s>")),
            ("</s>", tokenizer.token_to_id("</s>")),
        ],
    )

    # Save tokenizer
    output_path = "./final/rhel_bash_tokenizer.json"
    tokenizer.save(output_path)

    print(f"\n✓ Tokenizer trained successfully!")
    print(f"✓ Vocabulary size: {tokenizer.get_vocab_size()}")
    print(f"✓ Saved to: {output_path}")

    return tokenizer

def test_tokenizer(tokenizer):
    """
    Test tokenizer with sample RHEL/Bash commands
    """
    print("\n" + "=" * 60)
    print("Testing Tokenizer")
    print("=" * 60)

    test_samples = [
        "lvcreate -L 500M -n lv_data vg_system",
        "nmcli con add con-name eth0 type ethernet",
        "podman run -d --name nginx -p 8080:80 nginx:latest",
        "systemctl enable --now httpd.service",
        "firewall-cmd --permanent --add-service=http",
        "semanage fcontext -a -t httpd_sys_content_t '/var/www(/.*)?'",
    ]

    for sample in test_samples:
        encoding = tokenizer.encode(sample)
        tokens = encoding.tokens
        ids = encoding.ids

        print(f"\nInput:  {sample}")
        print(f"Tokens: {tokens[:10]}..." if len(tokens) > 10 else f"Tokens: {tokens}")
        print(f"IDs:    {ids[:10]}..." if len(ids) > 10 else f"IDs:    {ids}")
        print(f"Length: {len(tokens)} tokens")

def main():
    print("=" * 60)
    print("RHEL/Bash Tokenizer Training")
    print("=" * 60)

    # Prepare data
    training_file = prepare_training_data()

    # Train tokenizer
    tokenizer = train_tokenizer(training_file)

    # Test tokenizer
    test_tokenizer(tokenizer)

    print("\n" + "=" * 60)
    print("✓ Tokenizer training complete!")
    print("=" * 60)
    print("\nNext steps:")
    print("1. Review tokenizer vocabulary in: ./final/rhel_bash_tokenizer.json")
    print("2. Run model training: python train_model.py")

if __name__ == "__main__":
    main()
