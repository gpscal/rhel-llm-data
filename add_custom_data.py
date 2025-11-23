#!/usr/bin/env python3
"""
Simple script to add your own RHCSA examples
Just edit the 'my_examples' list below and run this script!
"""

import json

# ADD YOUR EXAMPLES HERE!
my_examples = [
    # Format: (question, answer)
    ("How do I create a partition?", "fdisk /dev/sda"),
    ("Mount /dev/sda1 to /mnt", "mount /dev/sda1 /mnt"),
    ("Create LVM physical volume", "pvcreate /dev/sdb1"),
    ("Create volume group vg_data", "vgcreate vg_data /dev/sdb1"),
    ("Create 10GB logical volume", "lvcreate -L 10G -n lv_data vg_data"),
    ("Format partition as ext4", "mkfs.ext4 /dev/sda1"),
    ("Configure static IP", "nmcli con mod eth0 ipv4.addresses 192.168.1.100/24 ipv4.method manual"),
    ("Set DNS servers", "nmcli con mod eth0 ipv4.dns '8.8.8.8'"),
    ("Add firewall rule for http", "firewall-cmd --permanent --add-service=http"),
    ("Reload firewall", "firewall-cmd --reload"),

    # Add more examples below (as many as you want!)
    # ("your question here", "your command here"),
    # ("another question", "another command"),
]

# Convert to required format
dataset = []
for instruction, output in my_examples:
    dataset.append({
        "instruction": instruction,
        "input": "",
        "output": output,
        "source": "my_custom_rhcsa_data"
    })

# Save to file
output_file = "./final/my_added_examples.jsonl"
with open(output_file, 'w') as f:
    for item in dataset:
        f.write(json.dumps(item) + '\n')

print("="*70)
print("Custom Dataset Created!")
print("="*70)
print(f"\n✓ Created {len(dataset)} examples")
print(f"✓ Saved to: {output_file}")

# Show preview
print("\n" + "="*70)
print("Preview of your examples:")
print("="*70)
for i, item in enumerate(dataset[:5], 1):
    print(f"\n[{i}] Q: {item['instruction']}")
    print(f"    A: {item['output']}")

if len(dataset) > 5:
    print(f"\n... and {len(dataset) - 5} more examples")

print("\n" + "="*70)
print("Next Steps:")
print("="*70)
print("\n1. Review your examples above")
print("\n2. To add more, edit this script and add to 'my_examples' list")
print("\n3. To merge with existing data, run:")
print("   python3 merge_custom_into_training.py")
print("\n4. Then re-train:")
print("   source venv/bin/activate")
print("   python3 train_model.py")
print("="*70)
