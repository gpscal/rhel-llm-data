#!/usr/bin/env python3
"""Inspect downloaded datasets to see their structure"""

from datasets import load_dataset

datasets_to_check = [
    "aelhalili/bash-commands-dataset",
    "harpomaxx/unix-commands",
    "mrheinen/linux-commands",
    "poppaea/Linux_Command_Classification"
]

for dataset_name in datasets_to_check:
    print("=" * 70)
    print(f"Dataset: {dataset_name}")
    print("=" * 70)
    try:
        dataset = load_dataset(dataset_name)
        print(f"Splits: {list(dataset.keys())}")

        if 'train' in dataset:
            print(f"Train size: {len(dataset['train'])}")
            print(f"Columns: {dataset['train'].column_names}")
            print(f"\nFirst example:")
            print(dataset['train'][0])
            print(f"\nSecond example:")
            if len(dataset['train']) > 1:
                print(dataset['train'][1])
    except Exception as e:
        print(f"Error: {e}")
    print()
