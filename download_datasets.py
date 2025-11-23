#!/usr/bin/env python3
"""
Download and process Linux/Bash datasets from Hugging Face
Combines multiple datasets to create 1000+ training examples
"""

import json
import os
from datasets import load_dataset

print("=" * 70)
print("Downloading Linux/Bash Datasets from Hugging Face")
print("=" * 70)

# Output directory
output_dir = "./downloaded_datasets"
os.makedirs(output_dir, exist_ok=True)

all_examples = []

# Dataset 1: aelhalili/bash-commands-dataset
print("\n[1/4] Downloading: aelhalili/bash-commands-dataset")
print("      Natural language to Bash commands")
try:
    dataset = load_dataset("aelhalili/bash-commands-dataset")
    print(f"      ✓ Loaded {len(dataset['train'])} examples")

    for item in dataset['train']:
        # Format: prompt -> response
        if 'prompt' in item and 'response' in item:
            all_examples.append({
                "instruction": item['prompt'],
                "input": "",
                "output": item['response'],
                "source": "aelhalili/bash-commands-dataset"
            })

    print(f"      ✓ Processed {len(all_examples)} examples")
except Exception as e:
    print(f"      ✗ Error: {e}")

# Dataset 2: harpomaxx/unix-commands
print("\n[2/4] Downloading: harpomaxx/unix-commands")
print("      Real-world Unix command examples")
try:
    dataset = load_dataset("harpomaxx/unix-commands")
    count_before = len(all_examples)
    print(f"      ✓ Loaded dataset")

    for item in dataset['train']:
        # Format: input (command) -> output (result)
        # We'll use this to teach command execution
        if 'input' in item and 'output' in item:
            cmd = item['input'].strip()
            # Extract just the command part (remove prompt)
            if '$' in cmd:
                cmd = cmd.split('$')[-1].strip()
            elif '#' in cmd:
                cmd = cmd.split('#')[-1].strip()

            if cmd:
                instruction = f"What does this command do: {cmd}"
                all_examples.append({
                    "instruction": instruction,
                    "input": "",
                    "output": cmd,
                    "source": "harpomaxx/unix-commands"
                })

    print(f"      ✓ Processed {len(all_examples) - count_before} examples")
except Exception as e:
    print(f"      ✗ Error: {e}")

# Dataset 3: mrheinen/linux-commands
print("\n[3/4] Downloading: mrheinen/linux-commands")
print("      Linux command-line data (481 rows)")
try:
    dataset = load_dataset("mrheinen/linux-commands")
    count_before = len(all_examples)
    print(f"      ✓ Loaded dataset")

    for item in dataset['train']:
        # Format: input (command) -> output (result)
        if 'input' in item and item['input']:
            cmd = item['input'].strip()
            instruction = f"Execute this Linux command: {cmd}"

            all_examples.append({
                "instruction": instruction,
                "input": "",
                "output": cmd,
                "source": "mrheinen/linux-commands"
            })

    print(f"      ✓ Processed {len(all_examples) - count_before} examples")
except Exception as e:
    print(f"      ✗ Error: {e}")

# Dataset 4: poppaea/Linux_Command_Classification
print("\n[4/4] Downloading: poppaea/Linux_Command_Classification")
print("      Linux commands with classification")
try:
    dataset = load_dataset("poppaea/Linux_Command_Classification")
    count_before = len(all_examples)
    print(f"      ✓ Loaded dataset")

    for item in dataset['train']:
        # Format: Command and Intent
        if 'Command' in item and 'Intent' in item:
            cmd = item['Command'].strip()
            intent = item['Intent'].replace('_', ' ')
            instruction = f"Perform {intent}: {cmd.split()[0] if cmd else 'operation'}"

            all_examples.append({
                "instruction": instruction,
                "input": "",
                "output": cmd,
                "source": "poppaea/Linux_Command_Classification"
            })

    print(f"      ✓ Processed {len(all_examples) - count_before} examples")
except Exception as e:
    print(f"      ✗ Error: {e}")

# Remove duplicates
print("\n" + "=" * 70)
print("Processing and cleaning data...")
print("=" * 70)

print(f"Total examples before deduplication: {len(all_examples)}")

# Deduplicate by output (command)
seen_outputs = set()
unique_examples = []
for example in all_examples:
    output = example['output'].strip()
    if output and output not in seen_outputs and len(output) > 0:
        seen_outputs.add(output)
        unique_examples.append(example)

print(f"Total examples after deduplication:  {len(unique_examples)}")

# Save combined dataset
output_file = os.path.join(output_dir, "combined_dataset.jsonl")
with open(output_file, 'w') as f:
    for example in unique_examples:
        f.write(json.dumps(example) + '\n')

print(f"\n✓ Saved to: {output_file}")

# Statistics by source
print("\n" + "=" * 70)
print("Dataset Statistics by Source")
print("=" * 70)

from collections import Counter
source_counts = Counter([ex['source'] for ex in unique_examples])
for source, count in source_counts.most_common():
    print(f"  {source}: {count} examples")

print("\n" + "=" * 70)
print(f"✓ Total unique examples: {len(unique_examples)}")
print("=" * 70)

# Show sample
print("\nSample examples:")
print("-" * 70)
for i, example in enumerate(unique_examples[:5], 1):
    print(f"\n[{i}] Instruction: {example['instruction'][:60]}...")
    print(f"    Output: {example['output'][:60]}...")
    print(f"    Source: {example['source']}")

print("\n" + "=" * 70)
print("✓ Download complete!")
print("=" * 70)
print(f"\nNext step: Run merge_datasets.py to combine with existing data")
