# How to Create Your Own Datasets

## 📊 Dataset Format

All datasets use **JSONL** format (JSON Lines - one JSON object per line).

### Required Fields:

```json
{
  "instruction": "The question or task description",
  "input": "",
  "output": "The expected answer or command",
  "source": "optional - where this data came from"
}
```

### Field Descriptions:

| Field | Required | Description | Example |
|-------|----------|-------------|---------|
| `instruction` | ✅ Yes | The question, task, or prompt | "How do I list all files?" |
| `input` | ✅ Yes | Additional context (usually empty "") | "" or "in /var/log directory" |
| `output` | ✅ Yes | The expected answer or command | "ls -la" |
| `source` | ❌ No | Where the data came from | "custom_rhcsa_data" |

---

## 🛠️ Method 1: Manual Creation (Simple Text Editor)

### Step 1: Create a new file

```bash
cd /home/cal/rhel-llm-data/final
nano my_custom_dataset.jsonl
```

### Step 2: Add examples (one per line)

```json
{"instruction": "How do I check disk space?", "input": "", "output": "df -h"}
{"instruction": "Create a new user named alice", "input": "", "output": "useradd alice"}
{"instruction": "Set password for user alice", "input": "", "output": "passwd alice"}
{"instruction": "How do I find all .log files in /var/log?", "input": "", "output": "find /var/log -name '*.log'"}
{"instruction": "Show running processes", "input": "", "output": "ps aux"}
{"instruction": "Kill process with PID 1234", "input": "", "output": "kill 1234"}
{"instruction": "How do I compress a directory?", "input": "", "output": "tar -czf archive.tar.gz /path/to/directory"}
{"instruction": "Extract a tar.gz file", "input": "", "output": "tar -xzf archive.tar.gz"}
{"instruction": "Check network interfaces", "input": "", "output": "ip addr show"}
{"instruction": "Restart network service", "input": "", "output": "systemctl restart NetworkManager"}
```

### Step 3: Save and merge

```bash
# Add to existing dataset
cat my_custom_dataset.jsonl >> training_data_train.jsonl

# Or create a new merged file
cat training_data_train.jsonl my_custom_dataset.jsonl > training_data_combined.jsonl
```

---

## 🐍 Method 2: Python Script (Automated)

Create `create_custom_dataset.py`:

```python
#!/usr/bin/env python3
"""
Create custom RHCSA dataset
Add your own Q&A pairs here
"""

import json

# Your custom data
custom_data = [
    {
        "instruction": "How do I create a new partition?",
        "input": "",
        "output": "fdisk /dev/sda",
        "source": "my_rhcsa_knowledge"
    },
    {
        "instruction": "Mount a partition to /mnt",
        "input": "",
        "output": "mount /dev/sda1 /mnt",
        "source": "my_rhcsa_knowledge"
    },
    {
        "instruction": "Create an LVM physical volume",
        "input": "",
        "output": "pvcreate /dev/sdb1",
        "source": "my_rhcsa_knowledge"
    },
    {
        "instruction": "Create a volume group named vg_data",
        "input": "",
        "output": "vgcreate vg_data /dev/sdb1 /dev/sdc1",
        "source": "my_rhcsa_knowledge"
    },
    {
        "instruction": "Create a logical volume with 10GB size",
        "input": "",
        "output": "lvcreate -L 10G -n lv_data vg_data",
        "source": "my_rhcsa_knowledge"
    },
    {
        "instruction": "Format a partition with ext4 filesystem",
        "input": "",
        "output": "mkfs.ext4 /dev/sda1",
        "source": "my_rhcsa_knowledge"
    },
    {
        "instruction": "Add permanent mount entry",
        "input": "",
        "output": "echo '/dev/sda1 /mnt ext4 defaults 0 0' >> /etc/fstab",
        "source": "my_rhcsa_knowledge"
    },
    {
        "instruction": "Configure static IP address",
        "input": "",
        "output": "nmcli con mod eth0 ipv4.addresses 192.168.1.100/24 ipv4.gateway 192.168.1.1 ipv4.method manual",
        "source": "my_rhcsa_knowledge"
    },
    {
        "instruction": "Set DNS servers",
        "input": "",
        "output": "nmcli con mod eth0 ipv4.dns '8.8.8.8 8.8.4.4'",
        "source": "my_rhcsa_knowledge"
    },
    {
        "instruction": "Reload network connection",
        "input": "",
        "output": "nmcli con up eth0",
        "source": "my_rhcsa_knowledge"
    },
]

# Save to file
output_file = "./final/my_custom_dataset.jsonl"
with open(output_file, 'w') as f:
    for item in custom_data:
        f.write(json.dumps(item) + '\n')

print(f"✓ Created {len(custom_data)} examples")
print(f"✓ Saved to: {output_file}")
print(f"\nNext step:")
print(f"  python3 merge_custom_data.py")
```

---

## 📚 Method 3: Convert from CSV/Excel

If you have data in CSV or Excel format:

```python
#!/usr/bin/env python3
"""
Convert CSV to JSONL format
CSV should have columns: question, answer
"""

import csv
import json

csv_file = "my_rhcsa_commands.csv"
output_file = "./final/converted_dataset.jsonl"

with open(csv_file, 'r') as csvf, open(output_file, 'w') as jsonf:
    reader = csv.DictReader(csvf)
    count = 0

    for row in reader:
        # Assuming CSV has 'question' and 'answer' columns
        data = {
            "instruction": row['question'],
            "input": "",
            "output": row['answer'],
            "source": "csv_import"
        }
        jsonf.write(json.dumps(data) + '\n')
        count += 1

print(f"✓ Converted {count} rows from CSV to JSONL")
```

**Example CSV format:**
```csv
question,answer
"How do I list files?","ls -la"
"Check disk usage","df -h"
"Show running processes","ps aux"
```

---

## 🔄 Method 4: Merge Custom Data with Existing

Create `merge_custom_data.py`:

```python
#!/usr/bin/env python3
"""
Merge your custom dataset with existing training data
"""

import json
import random

print("="*70)
print("Merging Custom Dataset with Existing Data")
print("="*70)

# Load existing data
existing_file = "./final/training_data_train.jsonl"
custom_file = "./final/my_custom_dataset.jsonl"
output_file = "./final/training_data_train_merged.jsonl"

existing_data = []
with open(existing_file, 'r') as f:
    for line in f:
        existing_data.append(json.loads(line))

print(f"\n✓ Loaded {len(existing_data)} existing examples")

# Load custom data
custom_data = []
with open(custom_file, 'r') as f:
    for line in f:
        custom_data.append(json.loads(line))

print(f"✓ Loaded {len(custom_data)} custom examples")

# Combine
all_data = existing_data + custom_data
print(f"✓ Total: {len(all_data)} examples")

# Deduplicate by output
seen = set()
unique_data = []
for item in all_data:
    output = item['output'].strip()
    if output not in seen:
        seen.add(output)
        unique_data.append(item)

print(f"✓ After deduplication: {len(unique_data)} unique examples")

# Shuffle
random.seed(42)
random.shuffle(unique_data)

# Save
with open(output_file, 'w') as f:
    for item in unique_data:
        f.write(json.dumps(item) + '\n')

print(f"\n✓ Saved to: {output_file}")
print(f"\nNext steps:")
print(f"  1. Backup old file: mv final/training_data_train.jsonl final/training_data_train.jsonl.old")
print(f"  2. Use new file: mv {output_file} final/training_data_train.jsonl")
print(f"  3. Re-train: python3 train_model.py")
```

---

## 💡 Best Practices for Creating Datasets

### 1. **Good Examples:**

```json
{"instruction": "How do I create a user?", "input": "", "output": "useradd username"}
{"instruction": "Delete user named john", "input": "", "output": "userdel john"}
{"instruction": "Create user with home directory", "input": "", "output": "useradd -m username"}
{"instruction": "Create user with specific UID", "input": "", "output": "useradd -u 2000 username"}
```

### 2. **Provide Variations:**

Instead of just one way to ask:
```json
{"instruction": "How do I list files?", "input": "", "output": "ls -la"}
{"instruction": "Show all files including hidden", "input": "", "output": "ls -la"}
{"instruction": "List files with details", "input": "", "output": "ls -la"}
{"instruction": "Display directory contents", "input": "", "output": "ls -la"}
```

### 3. **Include Context:**

```json
{"instruction": "Set permissions to 755", "input": "", "output": "chmod 755 filename"}
{"instruction": "Make file readable by everyone", "input": "", "output": "chmod 644 filename"}
{"instruction": "Make script executable", "input": "", "output": "chmod +x script.sh"}
```

### 4. **Cover Different Difficulty Levels:**

**Basic:**
```json
{"instruction": "How do I copy a file?", "input": "", "output": "cp source dest"}
```

**Intermediate:**
```json
{"instruction": "Copy directory recursively", "input": "", "output": "cp -r source_dir dest_dir"}
```

**Advanced:**
```json
{"instruction": "Copy with permissions and timestamps preserved", "input": "", "output": "cp -a source dest"}
```

---

## 📋 RHCSA Topic Coverage Checklist

Use this to ensure you cover all important topics:

### File Management:
- [ ] Create, copy, move, delete files
- [ ] Change permissions (chmod, chown)
- [ ] Find files (find, locate)
- [ ] Archive and compress (tar, gzip)

### User Management:
- [ ] Create/delete users (useradd, userdel)
- [ ] Modify users (usermod)
- [ ] Password management (passwd)
- [ ] Groups (groupadd, groupmod)

### Storage:
- [ ] Partitioning (fdisk, parted)
- [ ] File systems (mkfs, mount)
- [ ] LVM (pvcreate, vgcreate, lvcreate)
- [ ] fstab entries

### Networking:
- [ ] Network configuration (nmcli, ip)
- [ ] Firewall (firewall-cmd)
- [ ] SSH configuration
- [ ] DNS configuration

### Services:
- [ ] systemctl commands
- [ ] Enable/disable services
- [ ] Start/stop services
- [ ] Check service status

### Security:
- [ ] SELinux (semanage, restorecon)
- [ ] Firewall rules
- [ ] File permissions
- [ ] User access control

---

## 🚀 Quick Start: Create 100 Examples

Here's a template to quickly create 100+ examples:

```python
#!/usr/bin/env python3
"""Quick dataset generator for common RHCSA tasks"""

import json

# Template-based generation
templates = {
    "user": [
        ("Create user {name}", "useradd {name}"),
        ("Delete user {name}", "userdel {name}"),
        ("Create user {name} with home directory", "useradd -m {name}"),
        ("Lock user {name}", "usermod -L {name}"),
        ("Unlock user {name}", "usermod -U {name}"),
    ],
    "file": [
        ("Copy {file} to {dest}", "cp {file} {dest}"),
        ("Move {file} to {dest}", "mv {file} {dest}"),
        ("Delete {file}", "rm {file}"),
        ("Set permissions {perm} on {file}", "chmod {perm} {file}"),
    ],
    "service": [
        ("Start {service} service", "systemctl start {service}"),
        ("Stop {service} service", "systemctl stop {service}"),
        ("Enable {service} at boot", "systemctl enable {service}"),
        ("Check {service} status", "systemctl status {service}"),
    ],
}

# Generate variations
usernames = ["alice", "bob", "charlie", "deploy", "webuser"]
services = ["httpd", "sshd", "firewalld", "mariadb", "nginx"]
files = ["file.txt", "/etc/config.conf", "script.sh", "data.csv"]
permissions = ["755", "644", "600", "700"]

examples = []

# Generate user examples
for name in usernames:
    for template, command in templates["user"]:
        examples.append({
            "instruction": template.format(name=name),
            "input": "",
            "output": command.format(name=name),
            "source": "generated_rhcsa"
        })

# Generate service examples
for service in services:
    for template, command in templates["service"]:
        examples.append({
            "instruction": template.format(service=service),
            "input": "",
            "output": command.format(service=service),
            "source": "generated_rhcsa"
        })

# Save
with open("./final/generated_100_examples.jsonl", 'w') as f:
    for ex in examples:
        f.write(json.dumps(ex) + '\n')

print(f"✓ Generated {len(examples)} examples")
```

---

## ✅ Complete Workflow

```bash
# 1. Create your custom dataset
nano ./final/my_custom_dataset.jsonl
# ... add your examples ...

# 2. Merge with existing data
python3 merge_custom_data.py

# 3. Re-train tokenizer
source venv/bin/activate
python3 train_tokenizer.py

# 4. Re-train model
python3 train_model.py

# 5. Test
python3 inference_test.py
```

---

## 📊 Quality Tips

1. **Diverse Instructions:** Ask the same thing in different ways
2. **Real-World Examples:** Use actual RHCSA exam scenarios
3. **Consistency:** Keep output format consistent
4. **Validation:** Test your commands before adding them
5. **Documentation:** Note where each example came from

---

## 🎯 Goal: Get to 10,000+ Examples

- Current: 1,346 examples
- Target: 10,000+ examples
- Your contribution: Create 100-500 custom examples
- Results: Much better model performance!

The more varied and high-quality your examples, the better your model will perform!
