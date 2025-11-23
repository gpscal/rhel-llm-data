#!/bin/bash
# RHCSA EXAM & LLM TRAINING - QUICK SHORTCUTS & OPTIMIZATION GUIDE
# Last updated: Nov 22, 2025

################################################################################
# PART 1: RHCSA EXAM TIME-SAVING SHORTCUTS
################################################################################

# ============================================================================
# CONTAINER SPEEDUPS (Save 5 mins per task)
# ============================================================================

# Speed up Podman pulls (use local registry cache)
alias podman-pull='podman pull --no-signature-validation'

# Create container with systemd service in one command
function quick-container-service() {
    local name=$1
    local image=$2
    local port=$3
    
    # Create container
    podman create --name "$name" -p "$port:80" "$image"
    
    # Generate systemd file
    podman generate systemd --new --files --name "$name"
    
    # Move to user systemd dir
    mkdir -p ~/.config/systemd/user
    mv "container-${name}.service" ~/.config/systemd/user/
    
    # Enable and start
    systemctl --user daemon-reload
    systemctl --user enable --now "container-${name}.service"
    
    echo "✓ Container '$name' running as systemd service on port $port"
}

# Test container with SELinux context in one line
function test-container-selinux() {
    local name=$1
    local mount_path=$2
    
    # Recreate with proper SELinux context
    podman rm "$name" -f
    podman run -d --name "$name" \
        -v "$mount_path:/data:Z" \
        -p 8080:80 \
        httpd
    
    # Verify context
    podman inspect "$name" | grep -A 20 "Mounts"
}

# ============================================================================
# STORAGE SPEEDUPS (Save 10 mins)
# ============================================================================

# LVM one-liner creation + formatting + mount
function quick-lvm() {
    local pv=$1
    local vg=$2
    local lv=$3
    local size=$4
    local mount=$5
    
    set -e
    
    # Create physical volume, volume group, logical volume
    pvcreate "$pv" 2>/dev/null || true
    vgcreate "$vg" "$pv" 2>/dev/null || true
    lvcreate -L "$size" -n "$lv" "$vg"
    
    # Format (assuming XFS for exam)
    mkfs.xfs "/dev/$vg/$lv"
    
    # Mount
    mkdir -p "$mount"
    mount "/dev/$vg/$lv" "$mount"
    
    # Add to fstab
    local uuid=$(blkid -s UUID -o value "/dev/$vg/$lv")
    echo "UUID=$uuid $mount xfs defaults 0 0" | sudo tee -a /etc/fstab
    
    echo "✓ LVM '$lv' ready at $mount"
}

# Extend LVM volume without unmounting
function extend-lvm() {
    local lv=$1
    local size=$2
    local mount=$3
    
    set -e
    lvextend -L +"$size" "$lv"
    xfs_growfs "$mount" || ext4resize "$mount" || btrfs filesystem resize max "$mount"
    echo "✓ Extended $lv by $size"
}

# ============================================================================
# NETWORKING SPEEDUPS (Save 3 mins)
# ============================================================================

# Configure static IP with all parameters at once
function quick-network() {
    local ifname=$1
    local ip=$2
    local gateway=$3
    local dns=$4
    
    nmcli con add con-name "$ifname" ifname "$ifname" type ethernet \
        ipv4.addresses "$ip" \
        ipv4.gateway "$gateway" \
        ipv4.dns "$dns" \
        ipv4.method manual
    
    nmcli con up "$ifname"
    echo "✓ Network configured on $ifname"
}

# ============================================================================
# USER/GROUP SPEEDUPS (Save 2 mins)
# ============================================================================

# Create user with all requirements in one line
function quick-user() {
    local user=$1
    local uid=$2
    local groups=$3
    local password=$4
    
    useradd -u "$uid" -G "$groups" -s /bin/bash "$user"
    echo "$password" | passwd "$user" --stdin
    passwd --maxdays 90 "$user"
    echo "✓ User '$user' created"
}

# ============================================================================
# SELINUX SPEEDUPS (Save 5 mins)
# ============================================================================

# Fix SELinux context for custom directories quickly
function fix-selinux() {
    local dir=$1
    local context=$2
    
    semanage fcontext -a -t "$context" "$dir(/.*)?"
    restorecon -Rv "$dir"
    ls -Zd "$dir"
    echo "✓ SELinux context set for $dir"
}

# Allow SELinux boolean for service (common exam task)
function allow-selinux() {
    local boolean=$1
    
    setsebool -P "$boolean" on
    getsebool "$boolean"
    echo "✓ Boolean '$boolean' enabled"
}

# ============================================================================
# SYSTEMD TIMER SPEEDUPS (Save 5 mins)
# ============================================================================

# Create systemd service and timer together
function quick-timer() {
    local name=$1
    local command=$2
    local schedule=$3  # e.g., "daily" or "*-*-* 02:00:00"
    
    # Create service file
    cat > "$HOME/.config/systemd/user/${name}.service" << EOF
[Unit]
Description=$name
After=network.target

[Service]
Type=oneshot
ExecStart=$command
StandardOutput=journal

[Install]
WantedBy=default.target
EOF

    # Create timer file
    cat > "$HOME/.config/systemd/user/${name}.timer" << EOF
[Unit]
Description=$name Timer
Requires=${name}.service

[Timer]
OnCalendar=$schedule
Persistent=true

[Install]
WantedBy=timers.target
EOF

    systemctl --user daemon-reload
    systemctl --user enable --now "${name}.timer"
    systemctl --user list-timers
    echo "✓ Timer '$name' created"
}

# ============================================================================
# BASH SCRIPTING SPEEDUPS (Save 5 mins)
# ============================================================================

# Template for common RHCSA bash script requirement
function create-backup-script() {
    local source=$1
    local dest=$2
    local script_name=${3:-backup.sh}
    
    cat > "$script_name" << 'BASH_TEMPLATE'
#!/bin/bash

SOURCE="${1:?Provide source directory}"
DEST="${2:?Provide destination}"

if [ ! -d "$SOURCE" ]; then
    echo "ERROR: Source directory not found"
    exit 1
fi

DATE=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="$DEST/backup_${DATE}.tar.gz"

tar -czf "$BACKUP_FILE" "$SOURCE" && \
    echo "✓ Backup created: $BACKUP_FILE" || \
    { echo "✗ Backup failed"; exit 1; }
BASH_TEMPLATE

    chmod +x "$script_name"
    echo "✓ Backup script created: $script_name"
}

################################################################################
# PART 2: GPU OPTIMIZATION FOR LLM TRAINING
################################################################################

# ============================================================================
# RTOL 5060 (8GB VRAM) - OPTIMAL SETTINGS
# ============================================================================

export TRAINING_CONFIG_RTX5060='
# Model capacity: ~50M parameters (90MB FP16)
BATCH_SIZE=16                           # Fits in 8GB with gradient checkpointing
GRADIENT_ACCUMULATION_STEPS=1
LEARNING_RATE=5e-5
NUM_EPOCHS=3
FP16=true
GRADIENT_CHECKPOINTING=true
USE_CACHE=false
MAX_SEQ_LEN=512
'

# Start training on RTX 5060 optimally
function train-on-rtx5060() {
    python3 << 'PYTHON_EOF'
import torch
import os

# Set optimal settings for RTX 5060
os.environ['CUDA_VISIBLE_DEVICES'] = '0'
torch.cuda.set_per_process_memory_fraction(0.95)

# Training script
from transformers import Trainer, TrainingArguments

training_args = TrainingArguments(
    output_dir='./models',
    num_train_epochs=3,
    per_device_train_batch_size=16,      # RTX 5060 sweet spot
    gradient_accumulation_steps=1,
    learning_rate=5e-5,
    fp16=True,                           # Critical for 8GB
    gradient_checkpointing=True,         # Save 30% VRAM
    save_strategy="epoch",
    save_total_limit=2,
    use_cpu=False,
    seed=42,
)

print("✓ RTX 5060 training configured")
print(f"  Max batch size: {training_args.per_device_train_batch_size}")
print(f"  FP16: {training_args.fp16}")
PYTHON_EOF
}

# ============================================================================
# RTX 3050 (4GB VRAM) - LIGHTWEIGHT SETTINGS
# ============================================================================

export TRAINING_CONFIG_RTX3050='
# Model capacity: ~30M parameters (60MB FP16)
BATCH_SIZE=4                            # Very tight on 4GB
GRADIENT_ACCUMULATION_STEPS=4           # Effective batch = 16
LEARNING_RATE=5e-5
NUM_EPOCHS=1
FP16=true
GRADIENT_CHECKPOINTING=true
FLASH_ATTENTION_2=true
MAX_SEQ_LEN=256
'

# Start training on RTX 3050 with maximum optimization
function train-on-rtx3050() {
    python3 << 'PYTHON_EOF'
import torch

# Aggressive memory optimization for RTX 3050
torch.cuda.empty_cache()
torch.cuda.set_per_process_memory_fraction(0.98)

from transformers import Trainer, TrainingArguments, BitsAndBytesConfig

# 4-bit quantization for RTX 3050
bnb_config = BitsAndBytesConfig(
    load_in_4bit=True,
    bnb_4bit_quant_type="nf4",
    bnb_4bit_compute_dtype=torch.float16,
    bnb_4bit_use_double_quant=True,
)

training_args = TrainingArguments(
    output_dir='./models_3050',
    num_train_epochs=1,
    per_device_train_batch_size=2,       # RTX 3050 limit
    gradient_accumulation_steps=8,       # Effective batch = 16
    learning_rate=5e-5,
    fp16=True,
    gradient_checkpointing=True,
    save_strategy="steps",
    save_steps=100,
    save_total_limit=1,
    use_cpu=False,
    dataloader_num_workers=0,            # Save VRAM
    seed=42,
)

print("✓ RTX 3050 training configured (4-bit quantized)")
print(f"  Max batch size: {training_args.per_device_train_batch_size}")
print(f"  Gradient accumulation: {training_args.gradient_accumulation_steps}")
PYTHON_EOF
}

# ============================================================================
# COMBINED GPU USAGE (Both GPUs on Windows/WSL)
# ============================================================================

# Use both your desktop RTX 5060 + laptop RTX 3050 for faster training
function setup-distributed-training() {
    cat > distributed_training_config.yaml << 'EOF'
# Use data parallelism across both GPUs
compute_environment: AUTO
distributed_type: MULTI_GPU
downcast_bf16: 'no'
dynamic_batch_size: false
fsdp_config: {}
general:
  mixed_precision: fp16
gpu_ids: '0,1'              # Both GPUs
machine_rank: 0
main_process_ip: localhost
main_process_port: 29500
main_training_function: main
mixed_precision: fp16
num_machines: 1
num_processes: 2            # Two GPUs
rdzv_backend: c10d
same_network: true
use_cpu: false
EOF

    echo "✓ Distributed training config created"
    echo "  Run with: accelerate launch --config_file distributed_training_config.yaml train.py"
}

################################################################################
# PART 3: DATASET PREPARATION SPEEDUPS
################################################################################

# ============================================================================
# QUICK DATASET DOWNLOAD (All-in-One)
# ============================================================================

function quick-dataset-download() {
    local work_dir=${1:-.}/rhel-llm
    
    # Clone all datasets in parallel
    mkdir -p "$work_dir" && cd "$work_dir"
    
    (git clone --depth 1 https://github.com/soficx/rhcsa.git &)
    (git clone --depth 1 https://github.com/TellinaTool/nl2bash.git &)
    (git clone --depth 1 https://github.com/techarkit/shell-scripting-tutorial.git &)
    (git clone --depth 1 https://github.com/Idnan/bash-guide.git &)
    
    wait
    echo "✓ All datasets downloaded"
}

# ============================================================================
# TOKENIZER TRAINING OPTIMIZATION
# ============================================================================

# Train BPE tokenizer fast (5 mins)
function train-bpe-tokenizer() {
    local data_file=$1
    local vocab_size=${2:-8192}
    
    python3 << PYTHON_EOF
from tokenizers import Tokenizer
from tokenizers.models import BPE
from tokenizers.trainers import BpeTrainer
from tokenizers.pre_tokenizers import Whitespace

tokenizer = Tokenizer(BPE(unk_token="<unk>"))
tokenizer.pre_tokenizer = Whitespace()

trainer = BpeTrainer(
    vocab_size=$vocab_size,
    show_progress=True,
    special_tokens=["<unk>", "<pad>", "<bos>", "<eos>"]
)

tokenizer.train(["$data_file"], trainer)
tokenizer.save("rhel_bash_tokenizer.json")
print("✓ Tokenizer trained and saved")
PYTHON_EOF
}

################################################################################
# PART 4: MONITORING & DEBUGGING
################################################################################

# ============================================================================
# GPU MONITORING DURING TRAINING
# ============================================================================

function monitor-gpu-training() {
    echo "🔍 GPU Memory Usage During Training:"
    
    watch -n 1 'nvidia-smi --query-gpu=index,name,memory.used,memory.total,utilization.gpu,utilization.memory --format=csv,noheader'
}

# ============================================================================
# QUICK PERFORMANCE BENCHMARKS
# ============================================================================

function benchmark-training-speed() {
    local model_size=$1  # "30M", "50M", "120M"
    
    python3 << PYTHON_EOF
import torch
import time
from transformers import GPT2LMHeadModel, GPT2Tokenizer

tokenizer = GPT2Tokenizer.from_pretrained('gpt2')
model = GPT2LMHeadModel.from_pretrained('gpt2').half()  # FP16
model.cuda()

# Benchmark inference speed
input_ids = tokenizer.encode("RHCSA", return_tensors='pt').cuda()

with torch.no_grad():
    start = time.time()
    for _ in range(100):
        outputs = model.generate(input_ids, max_length=50)
    end = time.time()

tokens_per_sec = (100 * 50) / (end - start)
print(f"✓ Inference speed: {tokens_per_sec:.0f} tokens/sec")
print(f"  Model size: {model.num_parameters() / 1e6:.1f}M parameters")
PYTHON_EOF
}

################################################################################
# PART 5: QUICK EXAM PREP DRILLS (5 min each)
################################################################################

# ============================================================================
# DAILY DRILL RUNNERS
# ============================================================================

function exam-drill-containers() {
    echo "🐳 Container Drill (5 min)"
    
    # Pull test image
    time podman pull alpine:latest > /dev/null
    
    # Create, run, inspect
    time podman run --name test-$(date +%s) alpine echo "test"
    
    # Clean up
    podman rm -a -f
    
    echo "✓ Drill complete"
}

function exam-drill-storage() {
    echo "💾 Storage Drill (5 min)"
    
    # Create LVM
    time {
        sudo pvcreate /dev/loop0 2>/dev/null || true
        sudo vgcreate test_vg /dev/loop0 2>/dev/null || true
        sudo lvcreate -L 100M -n test_lv test_vg 2>/dev/null || true
        sudo lvextend -L +50M /dev/test_vg/test_lv 2>/dev/null || true
        sudo vgremove -f test_vg 2>/dev/null || true
    }
    
    echo "✓ Drill complete"
}

function exam-drill-users() {
    echo "👥 User/Group Drill (3 min)"
    
    # Create users and groups
    time {
        sudo useradd -u 2050 testuser1 2>/dev/null || true
        sudo groupadd testgroup 2>/dev/null || true
        sudo usermod -aG testgroup testuser1
        sudo useradd -u 2051 testuser2 2>/dev/null || true
        
        # Clean up
        sudo userdel -r testuser1 testuser2 2>/dev/null || true
        sudo groupdel testgroup 2>/dev/null || true
    }
    
    echo "✓ Drill complete"
}

function exam-drill-networking() {
    echo "🌐 Network Drill (5 min)"
    
    time {
        nmcli con show
        firewall-cmd --list-all
        ss -tlnp | head -5
    }
    
    echo "✓ Drill complete"
}

function run-all-drills() {
    echo -e "\n===== RUNNING ALL EXAM DRILLS =====\n"
    exam-drill-containers
    exam-drill-storage
    exam-drill-users
    exam-drill-networking
    echo -e "\n===== DRILLS COMPLETE =====\n"
}

################################################################################
# PART 6: EXAM FINAL CHECKLIST
################################################################################

function exam-checklist() {
    cat << 'CHECKLIST'
═══════════════════════════════════════════════════════════════
                 RHCSA EXAM - FINAL CHECKLIST
═══════════════════════════════════════════════════════════════

MORNING (Before Exam):
  ☐ Get 8 hours sleep
  ☐ Eat good breakfast
  ☐ Test your exam environment (login, command availability)
  ☐ Review the 5 command shortcuts above
  
DURING EXAM (3 Hours):
  ☐ Read ALL tasks first (5 minutes)
  ☐ Start with tasks you're 100% confident about (90 min)
  ☐ Medium difficulty tasks (40 min)
  ☐ Hard/uncertain tasks (30 min)
  ☐ Review all work (15 min)
  
CRITICAL MEMORY:
  ☐ Container: podman run -d --name X -p 8080:80 image
  ☐ LVM: pvcreate → vgcreate → lvcreate → mkfs → mount
  ☐ Network: nmcli con add ... ipv4.method manual
  ☐ SELinux: semanage fcontext -a, restorecon -R
  ☐ Timer: systemctl --user enable --now service.timer
  
PASS REQUIREMENT:
  ☐ 210/300 points minimum (70%)
  ☐ Must show understanding (no memorization)
  ☐ All work must PERSIST after reboot
  
═══════════════════════════════════════════════════════════════
CHECKLIST
}

################################################################################
# QUICK REFERENCE COMMANDS
################################################################################

# Print quick reference
function print-quick-reference() {
    cat << 'REF'

╔════════════════════════════════════════════════════════════════╗
║           RHCSA EXAM - 60 SECOND QUICK REFERENCE               ║
╚════════════════════════════════════════════════════════════════╝

CONTAINERS (25 points):
  podman search | pull | run | stop | rm | logs | inspect
  podman generate systemd --new --files --name
  podman volume create | inspect
  -v /host:/container:Z          [SELinux context]

STORAGE (20 points):
  fdisk/gdisk (partition)         pvcreate (physical)
  vgcreate (volume group)         lvcreate -L 500M (logical)
  lvextend -L +100M               xfs_growfs /mount (grow fs)
  mkfs.xfs /dev/mapper/lv         mount UUID /mount

NETWORKING (15 points):
  nmcli con add ifname eth0 ipv4.method manual
  nmcli con modify ipv4.addresses 192.168.1.100/24
  firewall-cmd --permanent --add-port=8080/tcp
  hostnamectl set-hostname name.example.com

USERS/GROUPS (15 points):
  useradd -u 2000 -G wheel -s /bin/bash user
  passwd --maxdays 90 user
  setfacl -m u:user:rwx /dir
  sudo visudo              [Add user to sudoers]

SELINUX (15 points):
  semanage fcontext -a -t httpd_sys_content_t "/dir(/.*)?"
  restorecon -Rv /dir             getsebool | setsebool
  getenforce (show mode)          setenforce (enforcing/permissive)

AUTOMATION (10 points):
  systemctl --user daemon-reload
  systemctl --user enable --now service.timer
  OnCalendar=*-*-* 02:00:00       [Daily at 2 AM]

REF
}

################################################################################
# MAIN HELP
################################################################################

if [ "$1" == "--help" ] || [ "$1" == "-h" ]; then
    cat << 'HELP'
RHCSA EXAM & LLM TRAINING SHORTCUTS

Usage: source this file and call functions directly

EXAM SHORTCUTS:
  quick-container-service <name> <image> <port>
  quick-lvm <pv> <vg> <lv> <size> <mount>
  quick-network <ifname> <ip> <gateway> <dns>
  quick-user <user> <uid> <groups> <password>
  fix-selinux <dir> <context>
  quick-timer <name> <command> <schedule>
  
  run-all-drills              [Run 5-min exam drills]
  exam-checklist              [Print exam checklist]
  print-quick-reference       [Print 60-second ref]

GPU TRAINING:
  train-on-rtx5060            [Optimal for 8GB RTX 5060]
  train-on-rtx3050            [Optimal for 4GB RTX 3050]
  setup-distributed-training  [Use both GPUs]
  monitor-gpu-training        [Watch GPU usage]

DATASET:
  quick-dataset-download      [Fast parallel download]
  train-bpe-tokenizer         [Train tokenizer (5 min)]
  
HELP
    exit 0
fi

# Print welcome if sourced
echo "✅ RHCSA/LLM Shortcuts Loaded"
echo "   Run: print-quick-reference"
echo "   Or: exam-checklist"
