#!/usr/bin/env python3
"""
Merge your custom examples into the training dataset
Automatically deduplicates and re-splits into train/val/test
"""

import json
import random
import os
from collections import Counter

print("="*70)
print("Merging Custom Data into Training Set")
print("="*70)

# Files to merge
files_to_merge = [
    "./final/training_data_train.jsonl",      # Existing training data
    "./final/my_added_examples.jsonl",        # Your custom data
    # Add more custom files here if you have them:
    # "./final/another_custom_file.jsonl",
]

all_examples = []

# Load all data
for file_path in files_to_merge:
    if os.path.exists(file_path):
        print(f"\nLoading: {file_path}")
        with open(file_path, 'r') as f:
            count = 0
            for line in f:
                try:
                    item = json.loads(line)
                    all_examples.append(item)
                    count += 1
                except Exception as e:
                    print(f"  Warning: Skipped invalid line: {e}")
            print(f"  ✓ Loaded {count} examples")
    else:
        print(f"\nSkipping (not found): {file_path}")

print(f"\n{'='*70}")
print(f"Total examples loaded: {len(all_examples)}")

# Deduplicate by output
print("\nRemoving duplicates...")
seen_outputs = {}
unique_examples = []
duplicates = 0

for example in all_examples:
    output = example['output'].strip()
    if output and output not in seen_outputs:
        seen_outputs[output] = True
        unique_examples.append(example)
    else:
        duplicates += 1

print(f"  ✓ Removed {duplicates} duplicates")
print(f"  ✓ Unique examples: {len(unique_examples)}")

# Shuffle
print("\nShuffling data...")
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
print("Backing up old training files...")
print("="*70)

backup_files = [
    "./final/training_data_train.jsonl",
    "./final/training_data_validation.jsonl",
    "./final/training_data_test.jsonl"
]

for file_path in backup_files:
    if os.path.exists(file_path):
        backup_path = file_path + ".backup"
        # Keep previous backups by adding timestamp if needed
        if os.path.exists(backup_path):
            import time
            timestamp = time.strftime("%Y%m%d_%H%M%S")
            backup_path = f"{file_path}.backup_{timestamp}"
        os.rename(file_path, backup_path)
        print(f"  ✓ Backed up: {os.path.basename(file_path)}")

# Save new datasets
print(f"\n{'='*70}")
print("Saving new training files...")
print("="*70)

output_files = {
    "./final/training_data_train.jsonl": train_examples,
    "./final/training_data_validation.jsonl": val_examples,
    "./final/training_data_test.jsonl": test_examples,
}

for file_path, examples in output_files.items():
    with open(file_path, 'w') as f:
        for example in examples:
            f.write(json.dumps(example) + '\n')
    print(f"  ✓ Saved: {os.path.basename(file_path)} ({len(examples)} examples)")

# Statistics by source
print(f"\n{'='*70}")
print("Dataset Statistics by Source")
print("="*70)

source_counts = Counter([ex.get('source', 'unknown') for ex in unique_examples])
for source, count in source_counts.most_common():
    percentage = (count / len(unique_examples)) * 100
    print(f"  {source:40s}: {count:4d} examples ({percentage:5.1f}%)")

# Show sample
print(f"\n{'='*70}")
print("Sample of merged data:")
print("="*70)

for i, example in enumerate(unique_examples[:5], 1):
    print(f"\n[{i}] Instruction: {example['instruction'][:60]}...")
    print(f"    Output: {example['output'][:60]}...")
    print(f"    Source: {example.get('source', 'unknown')}")

print(f"\n{'='*70}")
print("✓ Merge Complete!")
print("="*70)

print(f"\n📊 Summary:")
print(f"  Total unique examples: {len(unique_examples)}")
print(f"  Training set:          {len(train_examples)}")
print(f"  Validation set:        {len(val_examples)}")
print(f"  Test set:              {len(test_examples)}")

print(f"\n🚀 Next Steps:")
print(f"  1. Review the statistics above")
print(f"  2. Re-train the tokenizer:")
print(f"     source venv/bin/activate")
print(f"     python3 train_tokenizer.py")
print(f"  3. Re-train the model:")
print(f"     python3 train_model.py")
print(f"  4. Test the improved model:")
print(f"     python3 inference_test.py")

print("="*70)
