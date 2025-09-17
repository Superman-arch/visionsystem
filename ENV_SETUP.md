# Environment Configuration Guide

This guide explains how to set up your `.env` file for the Vision System, including all configuration options and their meanings.

## Quick Setup

Run the interactive setup wizard:
```bash
./setup-env.sh
```

This wizard will guide you through all configuration options with:
- 🔐 Automatic secure password generation
- ✅ Input validation
- 🎯 Platform-specific defaults (auto-detects Jetson)
- 💾 Backup of existing configurations

## Manual Setup

If you prefer manual configuration:
```bash
cp .env.example .env
# Edit .env with your preferred editor
nano .env
```

## Configuration Sections

### 1. Database Configuration 🗄️

```env
POSTGRES_USER=vision_user          # Database username
POSTGRES_PASSWORD=SecurePass123!   # Database password (min 8 chars)
POSTGRES_DB=detection_db           # Database name
POSTGRES_HOST=localhost            # Database host
POSTGRES_PORT=5433                 # Database port
```

**Important:**
- Use strong passwords (the wizard generates 25-character passwords)
- Default port is 5433 to avoid conflicts with existing PostgreSQL
- For Docker deployment, use `db` as host instead of `localhost`

### 2. Monitoring Configuration 📊

```env
GRAFANA_ADMIN_USER=admin           # Grafana admin username
GRAFANA_ADMIN_PASSWORD=SecurePass! # Grafana admin password
```

Access Grafana at `http://localhost:3001` after deployment.

### 3. API Configuration 🔌

```env
API_HOST=0.0.0.0                   # API bind address (0.0.0.0 for all interfaces)
API_PORT=8000                      # API port
CORS_ORIGINS=["http://localhost:5173","http://localhost:3000"]  # Allowed origins
VITE_API_URL=http://localhost:8000 # Frontend API URL
```

**CORS Notes:**
- Add all URLs that need API access
- Include development and production URLs
- Format: JSON array of strings

### 4. CUDA/GPU Configuration 🎮

#### Standard Systems
```env
CUDA_VISIBLE_DEVICES=0             # GPU device ID (0 for first GPU)
USE_TENSORRT=false                 # Enable TensorRT optimization
MODEL_FP16=false                   # Use FP16 precision
MAX_BATCH_SIZE=4                   # Maximum batch size
NUM_THREADS=4                      # Number of CPU threads
```

#### Jetson Nano Specific
```env
CUDA_VISIBLE_DEVICES=0             # Always 0 for Jetson Nano
USE_TENSORRT=true                  # Recommended for Jetson
MODEL_FP16=true                    # Recommended for Jetson
TENSORRT_PATH=/usr/lib/aarch64-linux-gnu
CUDA_HOME=/usr/local/cuda
MAX_MEMORY_MB=2048                 # Memory limit (4GB total)
SWAP_MEMORY=true                   # Enable swap for stability
JETSON_POWER_MODE=0                # 0=MAXN (10W), 1=5W mode
```

### 5. Camera Configuration 📷

#### USB Camera
```env
CAMERA_TYPE=usb                    # Camera type
CAMERA_DEVICE=0                    # Device ID or path (/dev/video0)
CAMERA_WIDTH=1920                  # Resolution width
CAMERA_HEIGHT=1080                 # Resolution height
CAMERA_FPS=30                      # Frame rate
```

#### CSI Camera (Jetson)
```env
CAMERA_TYPE=csi                    # CSI camera type
CAMERA_DEVICE=0                    # CSI port (0 or 1)
CAMERA_WIDTH=1920
CAMERA_HEIGHT=1080
CAMERA_FPS=30
# GStreamer pipeline is auto-generated
```

### 6. AI Model Configuration 🤖

```env
YOLO_MODEL=yolov8n.pt              # Model file
CONFIDENCE_THRESHOLD=0.45          # Detection confidence (0.0-1.0)
IOU_THRESHOLD=0.45                 # Intersection over Union threshold
```

**Model Options:**
- `yolov8n.pt` - Nano (fastest, ~3MB, recommended for Jetson)
- `yolov8s.pt` - Small (balanced, ~11MB)
- `yolov8m.pt` - Medium (accurate, ~26MB)
- `yolov8l.pt` - Large (very accurate, ~44MB)
- `yolov8x.pt` - Extra Large (most accurate, ~68MB)

### 7. Advanced Configuration ⚙️

```env
LOG_LEVEL=INFO                     # DEBUG, INFO, WARNING, ERROR
HEALTH_CHECK_INTERVAL=30           # Health check frequency (seconds)
```

## Platform-Specific Configurations

### Jetson Nano Optimization

The setup wizard automatically configures these for Jetson:
- TensorRT enabled for 2-3x speedup
- FP16 precision for better performance
- Memory limits appropriate for 4GB RAM
- Swap memory enabled
- MAXN power mode for full performance

### Desktop/Server Configuration

For powerful systems:
- Larger batch sizes (8-16)
- Higher resolution cameras
- Larger YOLO models (yolov8l, yolov8x)
- Multiple camera support

## Security Best Practices 🔒

1. **Password Security**
   - Use the wizard's password generator
   - Never commit `.env` to version control
   - Rotate passwords regularly
   - Use different passwords for each service

2. **Network Security**
   - Limit CORS origins to trusted domains
   - Use HTTPS in production
   - Configure firewall rules
   - Use VPN for remote access

3. **File Permissions**
   ```bash
   chmod 600 .env  # Only owner can read/write
   ```

## Environment Variables Priority

Order of precedence:
1. System environment variables
2. `.env` file
3. Default values in code

## Validation and Testing

### Test Database Connection
```bash
psql -h localhost -p 5433 -U vision_user -d detection_db
```

### Verify Environment
```python
python3 -c "from dotenv import load_dotenv; import os; load_dotenv(); print(os.getenv('DATABASE_URL'))"
```

### Check API Configuration
```bash
curl http://localhost:8000/health
```

## Troubleshooting

### Common Issues

#### Port Already in Use
```bash
# Check what's using a port
lsof -i :8000
netstat -tulpn | grep 8000
```

#### Database Connection Failed
- Verify PostgreSQL is running
- Check credentials match `.env`
- Ensure port is correct
- Try `localhost` vs `127.0.0.1` vs `host.docker.internal`

#### Camera Not Found
```bash
# List available cameras
ls /dev/video*
v4l2-ctl --list-devices
```

#### CUDA/GPU Issues
```bash
# Check CUDA installation
nvidia-smi  # For desktop
tegrastats  # For Jetson
```

## Migration from Existing Setup

If migrating from another system:

1. **Export existing config:**
   ```bash
   # On old system
   cat .env > env-backup.txt
   ```

2. **Run setup wizard on new system:**
   ```bash
   ./setup-env.sh
   ```

3. **Reference old values from backup**

## Docker vs Local Development

### Docker Deployment
- Use service names for hosts (e.g., `db` instead of `localhost`)
- Passwords are passed to containers automatically
- No need to install dependencies locally

### Local Development
- Use `localhost` for all services
- Install Python/Node dependencies
- Activate virtual environment

## Multi-Environment Setup

For different environments:
```bash
# Development
cp .env.example .env.dev
# Production
cp .env.example .env.prod
# Jetson
cp .env.jetson .env

# Use specific config
export ENV_FILE=.env.prod
docker-compose --env-file $ENV_FILE up
```

## Backup and Recovery

### Backup Configuration
```bash
# Create backup with timestamp
cp .env .env.backup.$(date +%Y%m%d_%H%M%S)

# Encrypt sensitive backup
gpg -c .env  # Creates .env.gpg
```

### Restore Configuration
```bash
# From backup
cp .env.backup.20250101_120000 .env

# From encrypted
gpg -d .env.gpg > .env
```

## Integration with CI/CD

For automated deployments:

1. Store secrets in GitHub Secrets
2. Use environment variables in workflows
3. Generate `.env` during deployment
4. Never store `.env` in repository

Example GitHub Action:
```yaml
- name: Create .env file
  run: |
    echo "POSTGRES_PASSWORD=${{ secrets.POSTGRES_PASSWORD }}" >> .env
    echo "GRAFANA_ADMIN_PASSWORD=${{ secrets.GRAFANA_PASSWORD }}" >> .env
```

## Support

- Run `./setup-env.sh` for interactive setup
- Check `/.env.example` for all options
- See `JETSON_SETUP.md` for Jetson-specific details
- Open an issue on GitHub for help