#!/bin/bash

# Vision System Environment Configuration Script
# Interactive setup for .env file with validation and security

set -e

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color
BOLD='\033[1m'

# Default values
DEFAULT_POSTGRES_USER="vision_user"
DEFAULT_POSTGRES_DB="detection_db"
DEFAULT_POSTGRES_HOST="localhost"
DEFAULT_POSTGRES_PORT="5433"
DEFAULT_GRAFANA_USER="admin"
DEFAULT_API_HOST="0.0.0.0"
DEFAULT_API_PORT="8000"
DEFAULT_FRONTEND_PORT="5173"
DEFAULT_CUDA_DEVICE="0"
DEFAULT_BATCH_SIZE="4"
DEFAULT_CAMERA_TYPE="usb"
DEFAULT_CAMERA_DEVICE="0"
DEFAULT_CAMERA_WIDTH="1920"
DEFAULT_CAMERA_HEIGHT="1080"
DEFAULT_CAMERA_FPS="30"
DEFAULT_YOLO_MODEL="yolov8n.pt"
DEFAULT_CONFIDENCE="0.45"
DEFAULT_IOU="0.45"

# Platform detection
detect_platform() {
    if [ -f /etc/nv_tegra_release ]; then
        PLATFORM="jetson"
        echo -e "${GREEN}✓${NC} NVIDIA Jetson platform detected"
        return 0
    elif [ "$(uname -m)" = "aarch64" ] || [ "$(uname -m)" = "arm64" ]; then
        PLATFORM="arm64"
        echo -e "${YELLOW}⚠${NC} ARM64 platform detected (non-Jetson)"
        return 0
    else
        PLATFORM="x86_64"
        echo -e "${BLUE}ℹ${NC} x86_64 platform detected"
        return 0
    fi
}

# Header
print_header() {
    clear
    echo -e "${CYAN}${BOLD}"
    echo "================================================"
    echo "     Vision System Environment Setup Wizard     "
    echo "================================================"
    echo -e "${NC}"
    detect_platform
    echo ""
}

# Generate secure password
generate_password() {
    # Generate a secure random password
    if command -v openssl &> /dev/null; then
        openssl rand -base64 32 | tr -d "=+/" | cut -c1-25
    elif command -v uuidgen &> /dev/null; then
        uuidgen | tr -d '-' | cut -c1-25
    else
        # Fallback to less secure method
        date +%s%N | sha256sum | base64 | head -c 25
    fi
}

# Validate port number
validate_port() {
    local port=$1
    if ! [[ "$port" =~ ^[0-9]+$ ]] || [ "$port" -lt 1 ] || [ "$port" -gt 65535 ]; then
        echo -e "${RED}✗${NC} Invalid port number. Must be between 1-65535"
        return 1
    fi
    # Check if port is in use
    if command -v netstat &> /dev/null; then
        if netstat -tuln 2>/dev/null | grep -q ":$port "; then
            echo -e "${YELLOW}⚠${NC} Warning: Port $port appears to be in use"
            read -p "Continue anyway? (y/n): " -n 1 -r
            echo
            if [[ ! $REPLY =~ ^[Yy]$ ]]; then
                return 1
            fi
        fi
    fi
    return 0
}

# Validate IP address
validate_ip() {
    local ip=$1
    if [[ $ip =~ ^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$ ]]; then
        return 0
    fi
    echo -e "${RED}✗${NC} Invalid IP address format"
    return 1
}

# Get user input with default value
get_input() {
    local prompt=$1
    local default=$2
    local secret=$3
    local value
    
    if [ -n "$default" ]; then
        prompt="$prompt [${YELLOW}$default${NC}]"
    fi
    
    echo -en "$prompt: "
    
    if [ "$secret" = "true" ]; then
        read -s value
        echo
    else
        read value
    fi
    
    if [ -z "$value" ]; then
        echo "$default"
    else
        echo "$value"
    fi
}

# Get password with confirmation
get_password() {
    local prompt=$1
    local auto_generate=$2
    local password
    local confirm
    
    if [ "$auto_generate" = "true" ]; then
        echo -e "${BLUE}ℹ${NC} Password options:"
        echo "  1) Generate secure password automatically (recommended)"
        echo "  2) Enter custom password"
        read -p "Choice [1-2]: " choice
        
        if [ "$choice" = "1" ] || [ -z "$choice" ]; then
            password=$(generate_password)
            echo -e "${GREEN}✓${NC} Generated password: ${BOLD}$password${NC}"
            echo -e "${YELLOW}⚠${NC} Please save this password securely!"
            read -p "Press Enter to continue..."
            echo "$password"
            return
        fi
    fi
    
    while true; do
        echo -en "$prompt: "
        read -s password
        echo
        
        if [ ${#password} -lt 8 ]; then
            echo -e "${RED}✗${NC} Password must be at least 8 characters long"
            continue
        fi
        
        echo -en "Confirm password: "
        read -s confirm
        echo
        
        if [ "$password" != "$confirm" ]; then
            echo -e "${RED}✗${NC} Passwords do not match. Please try again."
            continue
        fi
        
        break
    done
    
    echo "$password"
}

# Database configuration
configure_database() {
    echo -e "\n${MAGENTA}${BOLD}Database Configuration${NC}"
    echo "----------------------------------------"
    
    POSTGRES_USER=$(get_input "PostgreSQL username" "$DEFAULT_POSTGRES_USER")
    POSTGRES_PASSWORD=$(get_password "PostgreSQL password" "true")
    POSTGRES_DB=$(get_input "PostgreSQL database name" "$DEFAULT_POSTGRES_DB")
    POSTGRES_HOST=$(get_input "PostgreSQL host" "$DEFAULT_POSTGRES_HOST")
    
    while true; do
        port=$(get_input "PostgreSQL port" "$DEFAULT_POSTGRES_PORT")
        if validate_port "$port"; then
            POSTGRES_PORT=$port
            break
        fi
    done
    
    # Construct database URL
    DATABASE_URL="postgresql://${POSTGRES_USER}:${POSTGRES_PASSWORD}@${POSTGRES_HOST}:${POSTGRES_PORT}/${POSTGRES_DB}"
}

# Monitoring configuration
configure_monitoring() {
    echo -e "\n${MAGENTA}${BOLD}Monitoring Configuration${NC}"
    echo "----------------------------------------"
    
    GRAFANA_ADMIN_USER=$(get_input "Grafana admin username" "$DEFAULT_GRAFANA_USER")
    GRAFANA_ADMIN_PASSWORD=$(get_password "Grafana admin password" "true")
}

# API configuration
configure_api() {
    echo -e "\n${MAGENTA}${BOLD}API Configuration${NC}"
    echo "----------------------------------------"
    
    API_HOST=$(get_input "API host" "$DEFAULT_API_HOST")
    
    while true; do
        port=$(get_input "API port" "$DEFAULT_API_PORT")
        if validate_port "$port"; then
            API_PORT=$port
            break
        fi
    done
    
    # CORS configuration
    echo -e "\n${BLUE}ℹ${NC} CORS Origins (comma-separated URLs that can access the API)"
    echo "Example: http://localhost:5173,http://192.168.1.100:5173"
    DEFAULT_CORS="[\"http://localhost:${DEFAULT_FRONTEND_PORT}\",\"http://localhost:3000\"]"
    if [ "$PLATFORM" = "jetson" ]; then
        DEFAULT_CORS="[\"http://localhost:${DEFAULT_FRONTEND_PORT}\",\"http://localhost:3000\",\"http://jetson.local:${DEFAULT_FRONTEND_PORT}\",\"http://jetson.local:3000\"]"
    fi
    CORS_ORIGINS=$(get_input "CORS origins" "$DEFAULT_CORS")
    
    # Frontend configuration
    VITE_API_URL="http://localhost:${API_PORT}"
}

# Jetson/CUDA configuration
configure_cuda() {
    echo -e "\n${MAGENTA}${BOLD}CUDA/GPU Configuration${NC}"
    echo "----------------------------------------"
    
    if [ "$PLATFORM" = "jetson" ] || [ "$PLATFORM" = "x86_64" ]; then
        CUDA_VISIBLE_DEVICES=$(get_input "CUDA device ID" "$DEFAULT_CUDA_DEVICE")
        
        if [ "$PLATFORM" = "jetson" ]; then
            echo -e "${BLUE}ℹ${NC} Jetson-specific optimizations will be enabled"
            USE_TENSORRT="true"
            MODEL_FP16="true"
            TENSORRT_PATH="/usr/lib/aarch64-linux-gnu"
            CUDA_HOME="/usr/local/cuda"
            MAX_MEMORY_MB="2048"
            SWAP_MEMORY="true"
        else
            read -p "Enable TensorRT optimization? (y/n) [n]: " -n 1 -r
            echo
            if [[ $REPLY =~ ^[Yy]$ ]]; then
                USE_TENSORRT="true"
            else
                USE_TENSORRT="false"
            fi
            
            read -p "Use FP16 precision? (y/n) [n]: " -n 1 -r
            echo
            if [[ $REPLY =~ ^[Yy]$ ]]; then
                MODEL_FP16="true"
            else
                MODEL_FP16="false"
            fi
        fi
        
        MAX_BATCH_SIZE=$(get_input "Maximum batch size" "$DEFAULT_BATCH_SIZE")
        NUM_THREADS=$(get_input "Number of threads" "4")
    else
        echo -e "${YELLOW}⚠${NC} No CUDA support detected for this platform"
        CUDA_VISIBLE_DEVICES=""
        USE_TENSORRT="false"
        MODEL_FP16="false"
    fi
}

# Camera configuration
configure_camera() {
    echo -e "\n${MAGENTA}${BOLD}Camera Configuration${NC}"
    echo "----------------------------------------"
    
    if [ "$PLATFORM" = "jetson" ]; then
        echo -e "${BLUE}ℹ${NC} Camera type options:"
        echo "  1) USB camera"
        echo "  2) CSI camera (Raspberry Pi Camera Module)"
        read -p "Select camera type [1-2]: " camera_choice
        
        if [ "$camera_choice" = "2" ]; then
            CAMERA_TYPE="csi"
            CAMERA_DEVICE="0"
            echo -e "${GREEN}✓${NC} CSI camera selected"
        else
            CAMERA_TYPE="usb"
            CAMERA_DEVICE=$(get_input "Camera device (e.g., 0 or /dev/video0)" "$DEFAULT_CAMERA_DEVICE")
        fi
    else
        CAMERA_TYPE="usb"
        CAMERA_DEVICE=$(get_input "Camera device (e.g., 0 or /dev/video0)" "$DEFAULT_CAMERA_DEVICE")
    fi
    
    CAMERA_WIDTH=$(get_input "Camera width" "$DEFAULT_CAMERA_WIDTH")
    CAMERA_HEIGHT=$(get_input "Camera height" "$DEFAULT_CAMERA_HEIGHT")
    CAMERA_FPS=$(get_input "Camera FPS" "$DEFAULT_CAMERA_FPS")
}

# Model configuration
configure_model() {
    echo -e "\n${MAGENTA}${BOLD}AI Model Configuration${NC}"
    echo "----------------------------------------"
    
    echo -e "${BLUE}ℹ${NC} YOLO model options:"
    echo "  1) YOLOv8n (nano - fastest, recommended for Jetson)"
    echo "  2) YOLOv8s (small - balanced)"
    echo "  3) YOLOv8m (medium - accurate)"
    echo "  4) YOLOv8l (large - most accurate)"
    echo "  5) YOLOv8x (extra large - highest accuracy)"
    echo "  6) Custom model path"
    
    read -p "Select model [1-6]: " model_choice
    
    case $model_choice in
        1) YOLO_MODEL="yolov8n.pt" ;;
        2) YOLO_MODEL="yolov8s.pt" ;;
        3) YOLO_MODEL="yolov8m.pt" ;;
        4) YOLO_MODEL="yolov8l.pt" ;;
        5) YOLO_MODEL="yolov8x.pt" ;;
        6) YOLO_MODEL=$(get_input "Custom model path" "$DEFAULT_YOLO_MODEL") ;;
        *) YOLO_MODEL="yolov8n.pt" ;;
    esac
    
    CONFIDENCE_THRESHOLD=$(get_input "Confidence threshold (0.0-1.0)" "$DEFAULT_CONFIDENCE")
    IOU_THRESHOLD=$(get_input "IOU threshold (0.0-1.0)" "$DEFAULT_IOU")
}

# Advanced configuration
configure_advanced() {
    echo -e "\n${MAGENTA}${BOLD}Advanced Configuration${NC}"
    echo "----------------------------------------"
    
    read -p "Configure advanced settings? (y/n) [n]: " -n 1 -r
    echo
    
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        return
    fi
    
    if [ "$PLATFORM" = "jetson" ]; then
        echo -e "\n${CYAN}Memory Management${NC}"
        MAX_MEMORY_MB=$(get_input "Maximum memory (MB)" "2048")
        read -p "Enable swap memory? (y/n) [y]: " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Nn]$ ]]; then
            SWAP_MEMORY="false"
        else
            SWAP_MEMORY="true"
        fi
        
        echo -e "\n${CYAN}Performance${NC}"
        read -p "Set Jetson to MAXN mode (10W)? (y/n) [y]: " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]] || [ -z "$REPLY" ]; then
            echo -e "${BLUE}ℹ${NC} Will set MAXN mode during startup"
            JETSON_POWER_MODE="0"
        fi
    fi
    
    echo -e "\n${CYAN}Logging${NC}"
    LOG_LEVEL=$(get_input "Log level (DEBUG/INFO/WARNING/ERROR)" "INFO")
    
    echo -e "\n${CYAN}Health Checks${NC}"
    HEALTH_CHECK_INTERVAL=$(get_input "Health check interval (seconds)" "30")
}

# Write .env file
write_env_file() {
    local env_file=".env"
    
    # Check if .env already exists
    if [ -f "$env_file" ]; then
        echo -e "\n${YELLOW}⚠${NC} .env file already exists!"
        read -p "Overwrite? (y/n): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            env_file=".env.new"
            echo -e "${BLUE}ℹ${NC} Writing to $env_file instead"
        else
            # Backup existing file
            cp "$env_file" ".env.backup.$(date +%Y%m%d_%H%M%S)"
            echo -e "${GREEN}✓${NC} Backed up existing .env file"
        fi
    fi
    
    cat > "$env_file" << EOF
# Vision System Environment Configuration
# Generated on $(date)
# Platform: $PLATFORM

# ============================================
# Database Configuration
# ============================================
POSTGRES_USER=$POSTGRES_USER
POSTGRES_PASSWORD=$POSTGRES_PASSWORD
POSTGRES_DB=$POSTGRES_DB
POSTGRES_HOST=$POSTGRES_HOST
POSTGRES_PORT=$POSTGRES_PORT

# Database URL (constructed from above variables)
DATABASE_URL=$DATABASE_URL

# ============================================
# Monitoring Configuration
# ============================================
GRAFANA_ADMIN_USER=$GRAFANA_ADMIN_USER
GRAFANA_ADMIN_PASSWORD=$GRAFANA_ADMIN_PASSWORD

# ============================================
# API Configuration
# ============================================
API_HOST=$API_HOST
API_PORT=$API_PORT
CORS_ORIGINS=$CORS_ORIGINS

# Frontend Configuration
VITE_API_URL=$VITE_API_URL

# ============================================
# CUDA/GPU Configuration
# ============================================
EOF

    if [ -n "$CUDA_VISIBLE_DEVICES" ]; then
        cat >> "$env_file" << EOF
CUDA_VISIBLE_DEVICES=$CUDA_VISIBLE_DEVICES
USE_TENSORRT=$USE_TENSORRT
MODEL_FP16=$MODEL_FP16
MAX_BATCH_SIZE=$MAX_BATCH_SIZE
NUM_THREADS=$NUM_THREADS
EOF
    fi

    if [ "$PLATFORM" = "jetson" ]; then
        cat >> "$env_file" << EOF
CUDA_HOME=$CUDA_HOME
TENSORRT_PATH=$TENSORRT_PATH
MAX_MEMORY_MB=$MAX_MEMORY_MB
SWAP_MEMORY=$SWAP_MEMORY
EOF
        if [ -n "$JETSON_POWER_MODE" ]; then
            echo "JETSON_POWER_MODE=$JETSON_POWER_MODE" >> "$env_file"
        fi
    fi

    cat >> "$env_file" << EOF

# ============================================
# Camera Configuration
# ============================================
CAMERA_TYPE=$CAMERA_TYPE
CAMERA_DEVICE=$CAMERA_DEVICE
CAMERA_WIDTH=$CAMERA_WIDTH
CAMERA_HEIGHT=$CAMERA_HEIGHT
CAMERA_FPS=$CAMERA_FPS
EOF

    if [ "$CAMERA_TYPE" = "csi" ]; then
        cat >> "$env_file" << EOF

# CSI Camera GStreamer Pipeline
GST_PIPELINE="nvarguscamerasrc ! video/x-raw(memory:NVMM), width=$CAMERA_WIDTH, height=$CAMERA_HEIGHT, format=NV12, framerate=$CAMERA_FPS/1 ! nvvidconv ! video/x-raw, format=BGRx ! videoconvert ! video/x-raw, format=BGR ! appsink"
EOF
    fi

    cat >> "$env_file" << EOF

# ============================================
# AI Model Configuration
# ============================================
YOLO_MODEL=$YOLO_MODEL
CONFIDENCE_THRESHOLD=$CONFIDENCE_THRESHOLD
IOU_THRESHOLD=$IOU_THRESHOLD

# ============================================
# Advanced Configuration
# ============================================
LOG_LEVEL=${LOG_LEVEL:-INFO}
HEALTH_CHECK_INTERVAL=${HEALTH_CHECK_INTERVAL:-30}
EOF

    echo -e "\n${GREEN}✓${NC} Environment file written to: ${BOLD}$env_file${NC}"
}

# Display summary
display_summary() {
    echo -e "\n${CYAN}${BOLD}Configuration Summary${NC}"
    echo "================================================"
    echo -e "${BLUE}Platform:${NC} $PLATFORM"
    echo -e "${BLUE}Database:${NC} $POSTGRES_USER@$POSTGRES_HOST:$POSTGRES_PORT/$POSTGRES_DB"
    echo -e "${BLUE}API:${NC} http://$API_HOST:$API_PORT"
    echo -e "${BLUE}Grafana:${NC} User: $GRAFANA_ADMIN_USER"
    echo -e "${BLUE}Camera:${NC} $CAMERA_TYPE ($CAMERA_DEVICE)"
    echo -e "${BLUE}Model:${NC} $YOLO_MODEL"
    if [ -n "$CUDA_VISIBLE_DEVICES" ]; then
        echo -e "${BLUE}CUDA:${NC} Device $CUDA_VISIBLE_DEVICES"
        echo -e "${BLUE}TensorRT:${NC} $USE_TENSORRT"
    fi
    echo "================================================"
}

# Next steps
show_next_steps() {
    echo -e "\n${GREEN}${BOLD}✓ Setup Complete!${NC}"
    echo ""
    echo -e "${CYAN}${BOLD}Next Steps:${NC}"
    echo ""
    
    if [ "$PLATFORM" = "jetson" ]; then
        echo "1. Start the services:"
        echo "   ${BOLD}docker-compose -f docker-compose.jetson.yml up -d${NC}"
    else
        echo "1. Start the services:"
        echo "   ${BOLD}docker-compose up -d${NC}"
    fi
    
    echo ""
    echo "2. Access the application:"
    echo "   • Frontend: ${BOLD}http://localhost:$DEFAULT_FRONTEND_PORT${NC}"
    echo "   • API Docs: ${BOLD}http://localhost:$API_PORT/docs${NC}"
    echo "   • Grafana: ${BOLD}http://localhost:3001${NC}"
    echo ""
    echo "3. Default credentials saved in .env file"
    echo ""
    
    if [ "$PLATFORM" = "jetson" ]; then
        echo -e "${YELLOW}${BOLD}Jetson-Specific Notes:${NC}"
        echo "• Ensure adequate cooling is installed"
        echo "• Monitor temperature with: tegrastats"
        echo "• View detailed setup: cat JETSON_SETUP.md"
        echo ""
    fi
    
    echo -e "${BLUE}${BOLD}Important Security Notes:${NC}"
    echo "• Keep your .env file secure and never commit it to git"
    echo "• Change default passwords in production"
    echo "• Consider using secrets management for production"
    echo ""
    echo -e "${MAGENTA}For help, see:${NC} README.md and JETSON_SETUP.md"
}

# Main function
main() {
    print_header
    
    echo -e "${YELLOW}${BOLD}This wizard will help you create a .env configuration file${NC}"
    echo "Press Ctrl+C at any time to cancel"
    echo ""
    read -p "Continue? (y/n): " -n 1 -r
    echo
    
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Setup cancelled."
        exit 0
    fi
    
    # Run configuration steps
    configure_database
    configure_monitoring
    configure_api
    configure_cuda
    configure_camera
    configure_model
    configure_advanced
    
    # Display summary
    display_summary
    
    echo ""
    read -p "Save this configuration? (y/n): " -n 1 -r
    echo
    
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo -e "${RED}✗${NC} Configuration not saved."
        exit 1
    fi
    
    # Write configuration
    write_env_file
    
    # Show next steps
    show_next_steps
}

# Run main function
main