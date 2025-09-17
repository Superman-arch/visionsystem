
<img width="1704" height="898" alt="Screenshot 2025-07-31 at 13 29 08" src="https://github.com/user-attachments/assets/543be458-81d6-45d6-82cb-fd751d31135f" />
<img width="1660" height="894" alt="Screenshot 2025-07-31 at 13 29 32" src="https://github.com/user-attachments/assets/891e0f84-02d7-4822-ac8a-282f8a2805d5" />


# AI Vision System

A real-time AI vision processing system with camera management, object detection, and monitoring capabilities. Optimized for edge deployment on NVIDIA Jetson devices.

## Features

- **Real-time Analysis** - Process video streams with AI models (object detection, segmentation, pose estimation)
- **Camera Management** - Monitor and control multiple camera streams (USB and CSI)
- **Edge AI Support** - Optimized for NVIDIA Jetson Nano with TensorRT acceleration
- **Modern UI** - React + Vite frontend with Material-UI
- **Fast API Backend** - RESTful endpoints and real-time processing
- **PostgreSQL Database** - Reliable data storage
- **Docker Support** - Easy deployment with docker-compose
- **Performance Monitoring** - Prometheus + Grafana integration

## Prerequisites

- **Node.js** (v14+ recommended)
- **Python** (v3.10+ recommended)
- **Docker** (optional - includes PostgreSQL, or install PostgreSQL separately)

## Quick Start

### 1. Initial Setup

```bash
# Copy environment variables
cp .env.example .env

# Create and activate Python virtual environment
python -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate

# Install Python dependencies
pip install -r requirements.txt
```
Edit `.env` and update passwords and settings as needed.

### 2. Start Database (New Terminal)

**Option A: Using Docker (Recommended)**
```bash
docker-compose up
```
*Add `-d` flag to run in background: `docker-compose up -d`*

**Option B: Local PostgreSQL**
- Install PostgreSQL and ensure it's running on port 5433

*The backend will automatically create the database on first run*

### 3. Start Backend (New Terminal)

```bash
source venv/bin/activate  # On Windows: venv\Scripts\activate
uvicorn backend.main:app --reload
```

### 4. Start Frontend (New Terminal)

```bash
cd frontend
npm install
npm run dev
```

### 5. Access Application

- **Frontend**: http://localhost:5173
- **Backend API**: http://localhost:8000
- **API Docs**: http://localhost:8000/docs

## Project Structure

```
.
├── backend/          # FastAPI backend
├── frontend/         # React + Vite frontend  
├── prometheus/       # Monitoring configuration
├── docker-compose.yml
├── requirements.txt  # Python dependencies
├── .env.example     # Environment variables template
└── README.md
```

## Troubleshooting

- **Database Connection**: Check your `.env` file credentials match your PostgreSQL setup
- **Port Conflicts**: Update ports in `.env` or `docker-compose.yml` if needed
- **Dependencies**: Ensure Python 3.10+ and Node.js 14+ are installed

## Jetson Nano Deployment

This project includes full support for NVIDIA Jetson Nano deployment with hardware acceleration:

```bash
# Quick start for Jetson
cp .env.jetson .env
docker-compose -f docker-compose.jetson.yml up -d
```

See [JETSON_SETUP.md](JETSON_SETUP.md) for comprehensive setup instructions including:
- JetPack SDK installation
- CUDA/TensorRT configuration
- Performance optimization tips
- Camera setup (USB and CSI)
- Memory management

### Performance on Jetson Nano
- **YOLOv8n @ 416x416**: ~15-20 FPS with TensorRT
- **Power consumption**: ~10W (MAXN mode)
- **Supports**: USB and CSI cameras

## Docker Images

Pre-built images available:
- **Standard**: `ghcr.io/superman-arch/visionsystem:latest`
- **Jetson**: `ghcr.io/superman-arch/visionsystem:latest-jetson`

## Environment Variables

Key configuration options (see `.env.example` for full list):
- `DATABASE_URL` - PostgreSQL connection string
- `CUDA_VISIBLE_DEVICES` - GPU device selection
- `USE_TENSORRT` - Enable TensorRT optimization
- `CAMERA_TYPE` - Camera type (usb/csi)
- `MODEL_FP16` - Use FP16 precision for inference

## CI/CD

This project includes GitHub Actions workflows for:
- Automated testing (backend & frontend)
- Docker image building (multi-arch)
- Security scanning
- Release automation

## Contributing

Contributions are welcome! Please:
1. Fork the repository
2. Create a feature branch
3. Submit a pull request

## Support

- **Documentation**: See `/docs` folder
- **Issues**: [GitHub Issues](https://github.com/Superman-arch/visionsystem/issues)
- **Discussions**: [GitHub Discussions](https://github.com/Superman-arch/visionsystem/discussions)

## License

MIT License - see [LICENSE](LICENSE) file for details.
