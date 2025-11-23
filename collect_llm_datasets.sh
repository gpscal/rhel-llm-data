#!/bin/bash

################################################################################
# RHCSA + Bash LLM Dataset Collection & Preparation Script
# Automates downloading and processing all training data
# Works on: RHEL 10, AlmaLinux, Rocky Linux, Ubuntu/Debian (WSL)
################################################################################

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
WORK_DIR="${1:-./rhel-llm-data}"
ARCHIVE_DIR="$WORK_DIR/raw"
CLEANED_DIR="$WORK_DIR/cleaned"
FINAL_DIR="$WORK_DIR/final"
LOG_FILE="$WORK_DIR/collection.log"

################################################################################
# LOGGING & ERROR HANDLING
################################################################################

log() {
    echo -e "${BLUE}[$(date '+%Y-%m-%d %H:%M:%S')]${NC} $1" | tee -a "$LOG_FILE"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1" | tee -a "$LOG_FILE"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1" >&2 | tee -a "$LOG_FILE"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1" | tee -a "$LOG_FILE"
}

error_exit() {
    log_error "$1"
    exit 1
}

################################################################################
# PREREQUISITE CHECK
################################################################################

check_prerequisites() {
    log "Checking prerequisites..."
    
    local required_tools=("git" "python3" "wget" "curl")
    
    for tool in "${required_tools[@]}"; do
        if ! command -v "$tool" &> /dev/null; then
            log_warning "Missing: $tool (attempting to install)"
            if command -v dnf &> /dev/null; then
                sudo dnf install -y "$tool" 2>&1 | tail -3
            elif command -v apt &> /dev/null; then
                sudo apt-get update && sudo apt-get install -y "$tool" 2>&1 | tail -3
            else
                error_exit "Cannot install $tool. Please install manually."
            fi
        fi
    done
    
    # Python dependencies
    log "Installing Python dependencies..."
    python3 -m pip install --quiet \
        requests beautifulsoup4 pyyaml jsonlines tqdm \
        2>&1 | grep -v "already satisfied" || true
    
    log_success "Prerequisites check passed"
}

################################################################################
# DIRECTORY SETUP
################################################################################

setup_directories() {
    log "Setting up working directories..."
    
    mkdir -p "$ARCHIVE_DIR" "$CLEANED_DIR" "$FINAL_DIR"
    
    if [ -f "$LOG_FILE" ]; then
        > "$LOG_FILE"  # Clear log
    fi
    
    log_success "Directories created:
    - Archive: $ARCHIVE_DIR
    - Cleaned: $CLEANED_DIR
    - Final: $FINAL_DIR"
}

################################################################################
# PHASE 1: GITHUB REPOSITORIES
################################################################################

download_github_repos() {
    log "PHASE 1: Downloading GitHub repositories..."
    
    local repos=(
        "https://github.com/soficx/rhcsa.git"
        "https://github.com/TellinaTool/nl2bash.git"
        "https://github.com/techarkit/shell-scripting-tutorial.git"
        "https://github.com/Idnan/bash-guide.git"
        "https://github.com/denysdovhan/bash-handbook.git"
        "https://github.com/krother/bash_tutorial.git"
        "https://github.com/awesome-lists/awesome-bash.git"
    )
    
    cd "$ARCHIVE_DIR"
    
    for repo in "${repos[@]}"; do
        local repo_name=$(basename "$repo" .git)
        
        if [ -d "$repo_name" ]; then
            log_warning "$repo_name already exists, skipping..."
        else
            log "Cloning: $repo"
            if git clone --depth 1 "$repo" 2>&1 | tail -1 | tee -a "$LOG_FILE"; then
                log_success "Cloned: $repo_name"
            else
                log_warning "Failed to clone: $repo (continuing)"
            fi
        fi
    done
    
    cd - > /dev/null
    log_success "GitHub repositories download complete"
}

################################################################################
# PHASE 2: OFFICIAL DOCUMENTATION
################################################################################

download_documentation() {
    log "PHASE 2: Downloading official documentation..."
    
    # Red Hat documentation (public accessible)
    local doc_urls=(
        "https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/html/system_administrators_guide/"
        "https://access.redhat.com/documentation/en-us/red_hat_enterprise_linux/10/html-single/"
    )
    
    # Advanced Bash-Scripting Guide (GNU)
    log "Downloading Advanced Bash-Scripting Guide..."
    if wget -q -O "$ARCHIVE_DIR/abs-guide.html" \
        "https://www.gnu.org/software/bash/manual/bash.html" 2>/dev/null; then
        log_success "Downloaded Bash manual"
    else
        log_warning "Could not download Bash manual (continuing)"
    fi
    
    # Linux man pages online (if accessible)
    log "Downloading man page resources..."
    if wget -q -O "$ARCHIVE_DIR/man-pages.txt" \
        "https://man7.org/linux/man-pages/" 2>/dev/null; then
        log_success "Downloaded man pages index"
    else
        log_warning "Could not download man pages (continuing)"
    fi
    
    log_success "Documentation download complete"
}

################################################################################
# PHASE 3: EXTRACT & CONSOLIDATE
################################################################################

consolidate_raw_data() {
    log "PHASE 3: Extracting and consolidating raw data..."
    
    local output_file="$ARCHIVE_DIR/raw_consolidated.txt"
    > "$output_file"
    
    # Extract from GitHub repos
    log "Extracting from repositories..."
    find "$ARCHIVE_DIR" -type f \( -name "*.md" -o -name "*.txt" -o -name "*.sh" \) | \
    while read -r file; do
        if [ -s "$file" ] && [ $(stat -f%z "$file" 2>/dev/null || stat -c%s "$file" 2>/dev/null) -lt 10000000 ]; then
            # Add source marker
            echo "===== SOURCE: $file =====" >> "$output_file"
            cat "$file" >> "$output_file" 2>/dev/null || true
            echo "" >> "$output_file"
        fi
    done
    
    log_success "Consolidated: $(wc -l < "$output_file") lines"
}

################################################################################
# PHASE 4: DATA CLEANING & SANITIZATION
################################################################################

clean_data() {
    log "PHASE 4: Cleaning and sanitizing data..."

    python3 - "$1" "$2" << 'PYTHON_SCRIPT'
import re
import os
import sys
from pathlib import Path

archive_dir = Path(sys.argv[1])
cleaned_dir = Path(sys.argv[2])

input_file = archive_dir / "raw_consolidated.txt"
output_file = cleaned_dir / "data_cleaned.txt"

if not input_file.exists():
    print(f"ERROR: {input_file} not found")
    sys.exit(1)

def clean_text(text):
    """Remove artifacts, normalize whitespace"""
    # Remove ANSI color codes
    text = re.sub(r'\x1b\[[0-9;]*m', '', text)
    # Remove unicode garbage
    text = re.sub(r'[^\x00-\x7F]+', '', text)
    # Normalize multiple spaces/tabs
    text = re.sub(r'[ \t]+', ' ', text)
    # Normalize newlines
    text = re.sub(r'\n\n\n+', '\n\n', text)
    # Strip trailing whitespace per line
    text = '\n'.join(line.rstrip() for line in text.split('\n'))
    return text

def remove_duplicates(text):
    """Remove duplicate lines while preserving order"""
    seen = set()
    lines = []
    for line in text.split('\n'):
        line_hash = hash(line)
        if line_hash not in seen and line.strip():
            seen.add(line_hash)
            lines.append(line)
    return '\n'.join(lines)

print("Reading raw data...")
with open(input_file, 'r', encoding='utf-8', errors='ignore') as f:
    text = f.read()

print("Cleaning text...")
text = clean_text(text)

print("Removing duplicates...")
text = remove_duplicates(text)

print("Writing cleaned data...")
with open(output_file, 'w', encoding='utf-8') as f:
    f.write(text)

lines = text.count('\n')
size_mb = os.path.getsize(output_file) / 1024 / 1024
print(f"✓ Cleaned: {lines} lines, {size_mb:.1f}MB")

PYTHON_SCRIPT
    
    log_success "Data cleaning complete"
}

################################################################################
# PHASE 5: EXTRACT COMMAND-DESCRIPTION PAIRS
################################################################################

extract_command_pairs() {
    log "PHASE 5: Extracting command-description pairs..."

    python3 - "$1" "$2" << 'PYTHON_SCRIPT'
import json
import re
import sys
from pathlib import Path

cleaned_dir = Path(sys.argv[1])
final_dir = Path(sys.argv[2])

input_file = cleaned_dir / "data_cleaned.txt"
output_file = final_dir / "training_data.jsonl"

patterns = [
    # Bash comment style: command # description
    (r'^([^#\n]+?)\s+#\s*(.+)$', 'bash_comment'),
    # Markdown code + description
    (r'```bash\n(.+?)\n```\n(.+)', 'markdown_code'),
    # man page format
    (r'^([a-z0-9\-]+)\(1\)\s+-\s+(.+?)$', 'man_page'),
]

pairs = []
seen_hashes = set()

with open(input_file, 'r', encoding='utf-8', errors='ignore') as f:
    lines = f.readlines()

print("Extracting patterns...")

for i, line in enumerate(lines):
    line = line.rstrip()
    
    # Try markdown code blocks
    if line.strip().startswith('```'):
        j = i + 1
        code = []
        while j < len(lines) and not lines[j].strip().startswith('```'):
            code.append(lines[j].strip())
            j += 1
        
        if code and j+1 < len(lines):
            cmd = ' '.join(code)
            desc = lines[j+1].strip()
            
            # Validate bash syntax (basic check)
            if cmd and not any(x in cmd for x in ['<', '>', '|', '&']):
                h = hash(cmd)
                if h not in seen_hashes and len(cmd) < 500:
                    pairs.append({
                        "instruction": desc[:200],
                        "input": "",
                        "output": cmd
                    })
                    seen_hashes.add(h)
    
    # Try bash comments
    if '#' in line and not line.strip().startswith('#'):
        match = re.match(r'^([^#]+?)\s*#\s*(.+)$', line)
        if match:
            cmd = match.group(1).strip()
            desc = match.group(2).strip()
            
            # Basic validation
            if 5 < len(cmd) < 500 and len(desc) > 5:
                h = hash(cmd)
                if h not in seen_hashes:
                    pairs.append({
                        "instruction": desc[:200],
                        "input": "",
                        "output": cmd
                    })
                    seen_hashes.add(h)

print(f"Extracted {len(pairs)} command-description pairs")

# Save as JSONL
with open(output_file, 'w') as f:
    for item in pairs:
        f.write(json.dumps(item) + '\n')

print(f"✓ Saved to: {output_file}")

PYTHON_SCRIPT
    
    log_success "Command pair extraction complete"
}

################################################################################
# PHASE 6: CREATE DATASET STATISTICS
################################################################################

generate_statistics() {
    log "PHASE 6: Generating dataset statistics..."

    python3 - "$1" << 'PYTHON_SCRIPT'
import json
import sys
from pathlib import Path
from collections import Counter

final_dir = Path(sys.argv[1])
stats_file = final_dir / "dataset_stats.txt"

training_file = final_dir / "training_data.jsonl"

if not training_file.exists():
    print("ERROR: training_data.jsonl not found")
    sys.exit(1)

items = []
with open(training_file, 'r') as f:
    for line in f:
        items.append(json.loads(line))

# Extract statistics
total = len(items)
instructions = [item['instruction'] for item in items]
outputs = [item['output'] for item in items]

unique_instructions = len(set(instructions))
unique_outputs = len(set(outputs))

avg_instruction_len = sum(len(i) for i in instructions) / total if total else 0
avg_output_len = sum(len(o) for o in outputs) / total if total else 0

# Extract command types (first word)
commands = Counter()
for output in outputs:
    first_word = output.split()[0] if output.split() else 'unknown'
    commands[first_word] += 1

# Write stats
with open(stats_file, 'w') as f:
    f.write("=" * 60 + "\n")
    f.write("DATASET STATISTICS\n")
    f.write("=" * 60 + "\n\n")
    
    f.write(f"Total samples:           {total}\n")
    f.write(f"Unique instructions:     {unique_instructions} ({100*unique_instructions/total:.1f}%)\n")
    f.write(f"Unique outputs:          {unique_outputs} ({100*unique_outputs/total:.1f}%)\n\n")
    
    f.write(f"Avg instruction length:  {avg_instruction_len:.0f} chars\n")
    f.write(f"Avg output length:       {avg_output_len:.0f} chars\n\n")
    
    f.write("Top 20 Commands:\n")
    f.write("-" * 40 + "\n")
    for cmd, count in commands.most_common(20):
        f.write(f"  {cmd:20} : {count:5} ({100*count/total:5.1f}%)\n")

print("✓ Statistics saved")
with open(stats_file, 'r') as f:
    print(f.read())

PYTHON_SCRIPT
    
    log_success "Statistics generation complete"
}

################################################################################
# PHASE 7: CREATE TRAINING & VALIDATION SPLITS
################################################################################

create_splits() {
    log "PHASE 7: Creating train/validation/test splits..."

    python3 - "$1" << 'PYTHON_SCRIPT'
import json
import random
import sys
from pathlib import Path

random.seed(42)  # Reproducible splits

final_dir = Path(sys.argv[1])
input_file = final_dir / "training_data.jsonl"

# Read all items
items = []
with open(input_file, 'r') as f:
    for line in f:
        items.append(json.loads(line))

# Shuffle
random.shuffle(items)

# Split: 80% train, 10% val, 10% test
total = len(items)
train_size = int(0.8 * total)
val_size = int(0.1 * total)

train_items = items[:train_size]
val_items = items[train_size:train_size + val_size]
test_items = items[train_size + val_size:]

# Save splits
for split_name, split_data in [
    ("train", train_items),
    ("validation", val_items),
    ("test", test_items),
]:
    output_file = final_dir / f"training_data_{split_name}.jsonl"
    with open(output_file, 'w') as f:
        for item in split_data:
            f.write(json.dumps(item) + '\n')
    
    print(f"✓ {split_name}: {len(split_data)} samples ({100*len(split_data)/total:.1f}%)")

PYTHON_SCRIPT
    
    log_success "Train/validation/test splits created"
}

################################################################################
# MAIN WORKFLOW
################################################################################

main() {
    # Create working directory early so logging works
    mkdir -p "$WORK_DIR"

    echo -e "${BLUE}"
    cat << 'ASCII_ART'
╔════════════════════════════════════════════════════════════════╗
║     RHCSA + Bash LLM Dataset Collection & Preparation         ║
║                                                                ║
║  This script will:                                             ║
║  1. Download RHCSA labs and bash guides from GitHub            ║
║  2. Collect official RHEL documentation                        ║
║  3. Clean and sanitize all text data                           ║
║  4. Extract command-description pairs                          ║
║  5. Generate dataset statistics                                ║
║  6. Create train/validation/test splits                        ║
║                                                                ║
║  Total estimated time: 5-10 minutes                            ║
║  Disk space required: ~500MB                                   ║
╚════════════════════════════════════════════════════════════════╝
ASCII_ART
    echo -e "${NC}"

    echo ""
    log "Starting dataset collection workflow..."
    log "Working directory: $WORK_DIR"
    echo ""
    
    setup_directories
    check_prerequisites
    
    download_github_repos
    download_documentation
    consolidate_raw_data
    
    clean_data "$ARCHIVE_DIR" "$CLEANED_DIR"
    extract_command_pairs "$CLEANED_DIR" "$FINAL_DIR"
    generate_statistics "$FINAL_DIR"
    create_splits "$FINAL_DIR"
    
    echo ""
    log_success "Dataset collection COMPLETE!"
    echo ""
    echo -e "${GREEN}📁 Output Files:${NC}"
    ls -lh "$FINAL_DIR"
    echo ""
    echo -e "${GREEN}📊 Dataset Statistics:${NC}"
    cat "$FINAL_DIR/dataset_stats.txt"
    echo ""
    echo -e "${GREEN}✅ Ready for LLM Training!${NC}"
}

# Run main function
main "$@"
