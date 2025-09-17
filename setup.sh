#!/bin/bash

# Vision System Setup Script
# Detects platform and runs appropriate setup

set -e

echo "======================================"
echo "     Vision System Setup Script       "
echo "======================================"

# Detect platform
detect_platform() {
    if [ -f /etc/nv_tegra_release ]; then
        echo "NVIDIA Jetson platform detected"
        PLATFORM="jetson"
    elif [ "$(uname -m)" = "aarch64" ] || [ "$(uname -m)" = "arm64" ]; then
        echo "ARM64 platform detected"
        PLATFORM="arm64"
    else
        echo "x86_64 platform detected"
        PLATFORM="x86_64"
    fi
}

# Setup environment
setup_environment() {
    echo ""
    echo "Setting up environment..."
    
    if [ "$PLATFORM" = "jetson" ]; then
        if [ ! -f .env ]; then
            echo "Copying Jetson-specific environment file..."
            cp .env.jetson .env
        fi
        COMPOSE_FILE="docker-compose.jetson.yml"
        REQUIREMENTS_FILE="requirements-jetson.txt"
    else
        if [ ! -f .env ]; then
            echo "Copying standard environment file..."
            cp .env.example .env
        fi
        COMPOSE_FILE="docker-compose.yml"
        REQUIREMENTS_FILE="requirements.txt"
    fi
    
    echo "Please edit .env file to set your passwords and configuration"
    echo "Press Enter to continue after editing (or Ctrl+C to exit)..."
    read
}

# Check prerequisites
check_prerequisites() {
    echo ""
    echo "Checking prerequisites..."
    
    # Check Python
    if command -v python3 &> /dev/null; then
        echo "✓ Python3 found: $(python3 --version)"
    else
        echo "✗ Python3 not found. Please install Python 3.8+"
        exit 1
    fi
    
    # Check Docker
    if command -v docker &> /dev/null; then
        echo "✓ Docker found: $(docker --version)"
    else
        echo "✗ Docker not found. Please install Docker"
        exit 1
    fi
    
    # Check Docker Compose
    if command -v docker-compose &> /dev/null; then
        echo "✓ Docker Compose found: $(docker-compose --version)"
    else
        echo "✗ Docker Compose not found. Please install Docker Compose"
        exit 1
    fi
    
    # Check Node.js (for frontend development)
    if command -v node &> /dev/null; then
        echo "✓ Node.js found: $(node --version)"
    else
        echo "⚠ Node.js not found (optional, needed for frontend development)"
    fi
}

# Jetson-specific setup
setup_jetson() {
    echo ""
    echo "Running Jetson-specific setup..."
    
    # Check NVIDIA runtime
    if docker info 2>/dev/null | grep -q nvidia; then
        echo "✓ NVIDIA Docker runtime detected"
    else
        echo "✗ NVIDIA Docker runtime not found"
        echo "Please install nvidia-container-runtime"
        exit 1
    fi
    
    # Create data directories
    echo "Creating data directories..."
    sudo mkdir -p /var/lib/vision-system/{postgres,prometheus,grafana}
    sudo chown -R $USER:$USER /var/lib/vision-system
    
    # Check swap
    SWAP_SIZE=$(free -h | grep Swap | awk '{print $2}')
    echo "Current swap size: $SWAP_SIZE"
    if [ "$SWAP_SIZE" = "0B" ]; then
        echo "⚠ No swap detected. Recommended to add 8GB swap for Jetson Nano"
        echo "Run: sudo fallocate -l 8G /swapfile && sudo mkswap /swapfile && sudo swapon /swapfile"
    fi
    
    # Set performance mode
    if command -v nvpmodel &> /dev/null; then
        echo "Setting Jetson to maximum performance mode..."
        sudo nvpmodel -m 0 || true
        sudo jetson_clocks || true
    fi
}

# Setup with Docker
setup_docker() {
    echo ""
    echo "Setting up with Docker..."
    
    echo "Building Docker images..."
    docker-compose -f $COMPOSE_FILE build
    
    echo "Starting services..."
    docker-compose -f $COMPOSE_FILE up -d
    
    echo ""
    echo "Waiting for services to start..."
    sleep 10
    
    echo "Checking service status..."
    docker-compose -f $COMPOSE_FILE ps
}

# Setup for development (without Docker)
setup_development() {
    echo ""
    echo "Setting up for development..."
    
    # Create virtual environment
    echo "Creating Python virtual environment..."
    python3 -m venv venv
    source venv/bin/activate
    
    # Install Python dependencies
    echo "Installing Python dependencies..."
    pip install --upgrade pip
    pip install -r $REQUIREMENTS_FILE
    
    # Install frontend dependencies
    if command -v npm &> /dev/null; then
        echo "Installing frontend dependencies..."
        cd frontend
        npm install
        cd ..
    fi
    
    echo ""
    echo "Development environment ready!"
    echo "To start the application:"
    echo "1. Start database: docker-compose -f $COMPOSE_FILE up db"
    echo "2. Start backend: source venv/bin/activate && uvicorn backend.main:app --reload"
    echo "3. Start frontend: cd frontend && npm run dev"
}

# Main menu
show_menu() {
    echo ""
    echo "Select setup option:"
    echo "1) Docker setup (recommended)"
    echo "2) Development setup (manual)"
    echo "3) Exit"
    read -p "Enter choice [1-3]: " choice
    
    case $choice in
        1)
            setup_docker
            ;;
        2)
            setup_development
            ;;
        3)
            echo "Exiting..."
            exit 0
            ;;
        *)
            echo "Invalid option"
            show_menu
            ;;
    esac
}

# Display final instructions
show_instructions() {
    echo ""
    echo "======================================"
    echo "        Setup Complete!               "
    echo "======================================"
    echo ""
    echo "Access the application at:"
    echo "• Frontend: http://localhost:5173"
    echo "• API Docs: http://localhost:8000/docs"
    echo "• Prometheus: http://localhost:9090"
    echo "• Grafana: http://localhost:3001"
    echo ""
    if [ "$PLATFORM" = "jetson" ]; then
        echo "Jetson-specific notes:"
        echo "• Ensure cooling is adequate"
        echo "• Monitor temperature with: tegrastats"
        echo "• View logs: docker-compose -f $COMPOSE_FILE logs -f"
        echo ""
        echo "For detailed Jetson setup, see JETSON_SETUP.md"
    fi
    echo ""
    echo "To stop services: docker-compose -f $COMPOSE_FILE down"
    echo "To view logs: docker-compose -f $COMPOSE_FILE logs -f"
}

# Main execution
main() {
    detect_platform
    check_prerequisites
    setup_environment
    
    if [ "$PLATFORM" = "jetson" ]; then
        setup_jetson
    fi
    
    show_menu
    show_instructions
}

# Run main function
main