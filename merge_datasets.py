#!/usr/bin/env python3
"""
Merge downloaded datasets with existing training data
Create new train/validation/test splits
"""

import json
import os
import random
from collections import Counter

print("=" * 70)
print("Merging Datasets")
print("=" * 70)

# Load existing training data
existing_files = [
    "./final/training_data_train.jsonl",
    "./final/training_data_validation.jsonl",
    "./final/training_data_test.jsonl"
]

existing_examples = []
for file_path in existing_files:
    if os.path.exists(file_path):
        print(f"\nLoading: {file_path}")
        with open(file_path, 'r') as f:
            for line in f:
                try:
                    item = json.loads(line)
                    item['source'] = 'original_rhcsa_data'
                    existing_examples.append(item)
                except:
                    pass
        print(f"  ✓ Loaded {len(existing_examples)} examples")

# Load downloaded dataset
downloaded_file = "./downloaded_datasets/combined_dataset.jsonl"
downloaded_examples = []
if os.path.exists(downloaded_file):
    print(f"\nLoading: {downloaded_file}")
    with open(downloaded_file, 'r') as f:
        for line in f:
            try:
                item = json.loads(line)
                downloaded_examples.append(item)
            except:
                pass
    print(f"  ✓ Loaded {len(downloaded_examples)} examples")

# Combine all examples
all_examples = existing_examples + downloaded_examples
print(f"\n{'='*70}")
print(f"Total examples before deduplication: {len(all_examples)}")

# Deduplicate by output
seen_outputs = {}
unique_examples = []
for example in all_examples:
    output = example['output'].strip()
    if output and output not in seen_outputs:
        seen_outputs[output] = True
        unique_examples.append(example)

print(f"Total examples after deduplication:  {len(unique_examples)}")

# Shuffle examples
random.seed(42)
random.shuffle(unique_examples)

# Split into train/val/test (80/10/10)
total = len(unique_examples)
train_end = int(total * 0.8)
val_end = int(total * 0.9)

train_examples = unique_examples[:train_end]
val_examples = unique_examples[train_end:val_end]
test_examples = unique_examples[val_end:]

print(f"\nDataset splits:")
print(f"  Train:      {len(train_examples)} examples (80%)")
print(f"  Validation: {len(val_examples)} examples (10%)")
print(f"  Test:       {len(test_examples)} examples (10%)")

# Backup old files
print(f"\n{'='*70}")
print("Backing up old files...")
print("="*70)
for file_path in existing_files:
    if os.path.exists(file_path):
        backup_path = file_path + ".backup"
        os.rename(file_path, backup_path)
        print(f"  ✓ Backed up: {file_path} -> {backup_path}")

# Save new datasets
output_files = {
    "./final/training_data_train.jsonl": train_examples,
    "./final/training_data_validation.jsonl": val_examples,
    "./final/training_data_test.jsonl": test_examples
}

print(f"\n{'='*70}")
print("Saving new datasets...")
print("="*70)
for file_path, examples in output_files.items():
    with open(file_path, 'w') as f:
        for example in examples:
            f.write(json.dumps(example) + '\n')
    print(f"  ✓ Saved: {file_path} ({len(examples)} examples)")

# Save combined full dataset
full_dataset_path = "./final/training_data_full.jsonl"
with open(full_dataset_path, 'w') as f:
    for example in unique_examples:
        f.write(json.dumps(example) + '\n')
print(f"  ✓ Saved: {full_dataset_path} ({len(unique_examples)} examples)")

# Statistics by source
print(f"\n{'='*70}")
print("Dataset Statistics by Source")
print("="*70)
source_counts = Counter([ex['source'] for ex in unique_examples])
for source, count in source_counts.most_common():
    percentage = (count / len(unique_examples)) * 100
    print(f"  {source:40s}: {count:4d} examples ({percentage:5.1f}%)")

# Save statistics
stats_file = "./final/dataset_stats_new.txt"
with open(stats_file, 'w') as f:
    f.write("=" * 70 + "\n")
    f.write("Enhanced Dataset Statistics\n")
    f.write("=" * 70 + "\n\n")

    f.write(f"Total unique examples:  {len(unique_examples)}\n")
    f.write(f"Train split:            {len(train_examples)} examples (80%)\n")
    f.write(f"Validation split:       {len(val_examples)} examples (10%)\n")
    f.write(f"Test split:             {len(test_examples)} examples (10%)\n\n")

    f.write("Sources:\n")
    for source, count in source_counts.most_common():
        percentage = (count / len(unique_examples)) * 100
        f.write(f"  {source:40s}: {count:4d} ({percentage:5.1f}%)\n")

    f.write("\n" + "=" * 70 + "\n")
    f.write("Sample Examples\n")
    f.write("=" * 70 + "\n\n")

    for i, example in enumerate(unique_examples[:10], 1):
        f.write(f"[{i}] Instruction: {example['instruction']}\n")
        f.write(f"    Output: {example['output']}\n")
        f.write(f"    Source: {example['source']}\n\n")

print(f"  ✓ Saved statistics: {stats_file}")

# Show samples
print(f"\n{'='*70}")
print("Sample Examples from New Dataset")
print("="*70)
for i, example in enumerate(unique_examples[:5], 1):
    print(f"\n[{i}] Instruction: {example['instruction'][:60]}...")
    print(f"    Output: {example['output'][:60]}...")
    print(f"    Source: {example['source']}")

print(f"\n{'='*70}")
print("✓ Merge Complete!")
print("="*70)
print(f"\nDataset increased from 274 to {len(unique_examples)} examples!")
print(f"That's a {((len(unique_examples) - 274) / 274 * 100):.0f}% increase!\n")
print("Next step: Re-train the model with expanded dataset")
print("  Command: python3 train_model.py")
print("="*70)
