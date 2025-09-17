# Vision System on NVIDIA Jetson Nano

This guide provides comprehensive instructions for deploying the Vision System on NVIDIA Jetson Nano, including optimizations for edge AI inference.

## Table of Contents
- [Prerequisites](#prerequisites)
- [System Requirements](#system-requirements)
- [Initial Jetson Setup](#initial-jetson-setup)
- [Installation](#installation)
- [Performance Optimization](#performance-optimization)
- [Camera Configuration](#camera-configuration)
- [Troubleshooting](#troubleshooting)

## Prerequisites

### Hardware Requirements
- **NVIDIA Jetson Nano** (4GB recommended)
- **MicroSD Card** (minimum 32GB, 64GB recommended)
- **Power Supply** (5V 4A barrel jack adapter recommended)
- **Camera**: USB camera or Raspberry Pi Camera Module v2 (CSI)
- **Cooling**: Fan and heatsink (essential for sustained operation)
- **Network**: Ethernet or WiFi adapter

### Software Requirements
- **JetPack SDK 4.6.1** or later
- **CUDA 10.2**
- **cuDNN 8.2**
- **TensorRT 8.2**
- **Python 3.8+**
- **Docker 20.10+**
- **NVIDIA Container Runtime**

## System Requirements

### Minimum Specifications
- RAM: 4GB LPDDR4
- Storage: 32GB (64GB recommended)
- GPU: 128-core Maxwell
- CPU: Quad-core ARM A57 @ 1.43 GHz

### Recommended Setup
- Active cooling (fan + heatsink)
- Swap file enabled (8GB)
- Power mode: MAXN (10W)
- Network: Wired Ethernet for stability

## Initial Jetson Setup

### 1. Flash JetPack SDK
```bash
# Download NVIDIA SDK Manager on Ubuntu host
# Flash JetPack 4.6.1 or later to SD card
# Boot Jetson Nano and complete initial setup
```

### 2. System Configuration
```bash
# Enable all CPU cores and maximize performance
sudo nvpmodel -m 0  # MAXN mode (10W)
sudo jetson_clocks  # Lock clocks to maximum

# Check current mode
sudo nvpmodel -q

# Monitor system
tegrastats
```

### 3. Increase Swap Memory
```bash
# Disable current swap
sudo systemctl stop nvzramconfig
sudo systemctl disable nvzramconfig

# Create 8GB swap file
sudo fallocate -l 8G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile

# Make permanent
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab

# Verify
free -h
```

### 4. Install System Dependencies
```bash
# Update system
sudo apt update && sudo apt upgrade -y

# Install essential packages
sudo apt install -y \
    python3-pip \
    python3-dev \
    python3-opencv \
    build-essential \
    cmake \
    git \
    pkg-config \
    libjpeg-dev \
    libtiff5-dev \
    libpng-dev \
    libavcodec-dev \
    libavformat-dev \
    libswscale-dev \
    libv4l-dev \
    libxvidcore-dev \
    libx264-dev \
    libgtk-3-dev \
    libatlas-base-dev \
    gfortran \
    postgresql-client \
    curl \
    nano

# Install Python packages
pip3 install --upgrade pip
pip3 install setuptools wheel numpy
```

### 5. Install Docker and NVIDIA Runtime
```bash
# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
sudo usermod -aG docker $USER

# Install NVIDIA Container Runtime
distribution=$(. /etc/os-release;echo $ID$VERSION_ID)
curl -s -L https://nvidia.github.io/nvidia-docker/gpgkey | sudo apt-key add -
curl -s -L https://nvidia.github.io/nvidia-docker/$distribution/nvidia-docker.list | \
    sudo tee /etc/apt/sources.list.d/nvidia-docker.list
sudo apt update
sudo apt install -y nvidia-container-runtime

# Configure Docker to use NVIDIA runtime
sudo tee /etc/docker/daemon.json <<EOF
{
    "default-runtime": "nvidia",
    "runtimes": {
        "nvidia": {
            "path": "/usr/bin/nvidia-container-runtime",
            "runtimeArgs": []
        }
    }
}
EOF

sudo systemctl restart docker

# Verify
docker run --rm --runtime nvidia nvidia/cuda:10.2-base-ubuntu18.04 nvidia-smi
```

## Installation

### 1. Clone Repository
```bash
cd ~
git clone https://github.com/yourusername/vision-system.git
cd vision-system
```

### 2. Configure Environment
```bash
# Copy Jetson-specific environment file
cp .env.jetson .env

# Edit configuration
nano .env
# Update passwords and settings as needed
```

### 3. Create Data Directories
```bash
# Create directories for persistent storage
sudo mkdir -p /var/lib/vision-system/{postgres,prometheus,grafana}
sudo chown -R $USER:$USER /var/lib/vision-system
```

### 4. Deploy with Docker
```bash
# Build and run with Jetson-specific compose file
docker-compose -f docker-compose.jetson.yml up -d

# Check status
docker-compose -f docker-compose.jetson.yml ps

# View logs
docker-compose -f docker-compose.jetson.yml logs -f
```

### 5. Manual Installation (Alternative)
```bash
# Create Python virtual environment
python3 -m venv venv
source venv/bin/activate

# Install Jetson-optimized requirements
pip install -r requirements-jetson.txt

# Install PyTorch for Jetson
wget https://nvidia.box.com/shared/static/fjtbno0vpo676a25cgvuqc1wty0fkkg6.whl -O torch-1.10.0-cp36-cp36m-linux_aarch64.whl
pip install torch-1.10.0-cp36-cp36m-linux_aarch64.whl

# Install torchvision
git clone --branch v0.11.1 https://github.com/pytorch/vision torchvision
cd torchvision
python setup.py install
cd ..

# Start services
# Terminal 1: Database
docker-compose -f docker-compose.jetson.yml up db

# Terminal 2: Backend
source venv/bin/activate
python -m uvicorn backend.main:app --host 0.0.0.0 --port 8000

# Terminal 3: Frontend
cd frontend
npm install
npm run dev -- --host 0.0.0.0
```

## Performance Optimization

### 1. TensorRT Model Optimization
```python
# Convert YOLO model to TensorRT
from ultralytics import YOLO

# Load model
model = YOLO('yolov8n.pt')

# Export to TensorRT
model.export(format='engine', 
             imgsz=640,
             device=0,
             half=True,  # FP16 for better performance
             workspace=4,  # GB
             batch=1)
```

### 2. Memory Optimization
```bash
# Monitor memory usage
watch -n 1 free -h
watch -n 1 tegrastats

# Clear cache periodically
sudo sh -c "echo 3 > /proc/sys/vm/drop_caches"

# Limit container memory if needed
docker update --memory="2g" --memory-swap="4g" container_name
```

### 3. Model Selection
For Jetson Nano, use lightweight models:
- **YOLOv8n** (nano) - Recommended
- **YOLOv8s** (small) - Good balance
- **MobileNet** - For classification
- **PoseNet** - For pose estimation

### 4. Inference Optimization Tips
- Use **batch size = 1** for real-time inference
- Enable **FP16** precision
- Reduce **input resolution** to 416x416 or 320x320
- Use **TensorRT** for 2-3x speedup
- Implement **frame skipping** for high FPS sources

## Camera Configuration

### USB Camera
```python
# In your .env file
CAMERA_TYPE=usb
CAMERA_DEVICE=0  # or /dev/video0
```

### CSI Camera (Raspberry Pi Camera v2)
```python
# In your .env file
CAMERA_TYPE=csi
CAMERA_DEVICE=0

# GStreamer pipeline for CSI camera
GST_PIPELINE="nvarguscamerasrc ! video/x-raw(memory:NVMM), width=1920, height=1080, format=NV12, framerate=30/1 ! nvvidconv ! video/x-raw, format=BGRx ! videoconvert ! video/x-raw, format=BGR ! appsink"
```

### Test Camera
```bash
# USB Camera
v4l2-ctl --list-devices
cheese  # GUI test

# CSI Camera
nvgstcapture-1.0
gst-launch-1.0 nvarguscamerasrc ! nvoverlaysink
```

## Monitoring and Metrics

### Access Services
- **Frontend**: http://jetson.local:5173 or http://<jetson-ip>:5173
- **API Documentation**: http://jetson.local:8000/docs
- **Prometheus**: http://jetson.local:9090
- **Grafana**: http://jetson.local:3001
  - Default login: admin/admin (change on first login)

### System Monitoring
```bash
# Real-time stats
tegrastats

# GPU usage
nvidia-smi  # Not available on Nano, use tegrastats

# Temperature monitoring
cat /sys/devices/virtual/thermal/thermal_zone*/temp

# Network performance
iftop
nethogs
```

## Troubleshooting

### Common Issues

#### 1. Out of Memory Errors
```bash
# Increase swap
sudo fallocate -l 12G /swapfile
sudo swapoff /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile

# Reduce model size or batch size
# Use YOLOv8n instead of YOLOv8s
```

#### 2. Camera Not Detected
```bash
# Check camera connection
ls /dev/video*
v4l2-ctl --list-devices

# For CSI camera
sudo systemctl restart nvargus-daemon
```

#### 3. Slow Inference
```bash
# Ensure maximum performance mode
sudo nvpmodel -m 0
sudo jetson_clocks

# Check temperature throttling
cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq
```

#### 4. Docker Issues
```bash
# Reset Docker
sudo systemctl restart docker

# Clean up
docker system prune -a

# Check NVIDIA runtime
docker run --rm --runtime nvidia nvidia/cuda:10.2-base-ubuntu18.04 nvidia-smi
```

#### 5. Database Connection Failed
```bash
# Check PostgreSQL status
docker-compose -f docker-compose.jetson.yml logs db

# Verify credentials in .env
cat .env | grep POSTGRES

# Test connection
psql -h localhost -p 5433 -U jetson_user -d detection_db
```

### Performance Benchmarks

Expected performance on Jetson Nano:
- **YOLOv8n @ 640x640**: ~8-10 FPS (TensorRT)
- **YOLOv8n @ 416x416**: ~15-20 FPS (TensorRT)
- **YOLOv8n @ 320x320**: ~25-30 FPS (TensorRT)

### Logs and Debugging
```bash
# Application logs
docker-compose -f docker-compose.jetson.yml logs -f app

# System logs
journalctl -u docker -f
dmesg -w

# Python debugging
export PYTHONPATH=/app
python -m debugpy --listen 0.0.0.0:5678 -m uvicorn backend.main:app
```

## Advanced Configuration

### Multi-Camera Setup
```python
# In your configuration
CAMERA_DEVICES="0,1,2"  # Multiple USB cameras
MAX_CONCURRENT_STREAMS=2  # Limit based on performance
```

### Remote Access
```bash
# SSH access
ssh jetson@jetson.local

# VNC setup (optional)
sudo apt install vino
gsettings set org.gnome.Vino require-encryption false
gsettings set org.gnome.Vino prompt-enabled false
gsettings set org.gnome.Vino authentication-methods "['vnc']"
```

### Backup and Recovery
```bash
# Backup configuration
tar -czf vision-backup.tar.gz .env weights/ /var/lib/vision-system/

# Restore
tar -xzf vision-backup.tar.gz
```

## Support and Resources

### Useful Links
- [NVIDIA Jetson Forums](https://forums.developer.nvidia.com/c/agx-autonomous-machines/jetson-embedded-systems/)
- [JetPack SDK Documentation](https://docs.nvidia.com/jetson/jetpack/)
- [Ultralytics YOLOv8 Docs](https://docs.ultralytics.com/)
- [TensorRT Documentation](https://docs.nvidia.com/deeplearning/tensorrt/)

### Community Support
- Report issues: [GitHub Issues](https://github.com/yourusername/vision-system/issues)
- Discussions: [GitHub Discussions](https://github.com/yourusername/vision-system/discussions)

### Performance Profiling
```bash
# Profile with Nsight Systems
nsys profile -t cuda,nvtx,osrt,cudnn,cublas -o profile python app.py
nsys-ui profile.qdrep
```

## License
MIT License - See LICENSE file for details