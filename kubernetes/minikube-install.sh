#!/bin/bash

# Minikube Installation and Setup Script

echo "🚀 Minikube Installation for AI RAG System"
echo "==========================================="
echo ""

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Detect OS and architecture
detect_system() {
    if [[ "$OSTYPE" == "linux-gnu"* ]]; then
        OS="linux"
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        OS="darwin"
    else
        echo -e "${RED}Unsupported OS: $OSTYPE${NC}"
        exit 1
    fi

    ARCH=$(uname -m)
    if [[ "$ARCH" == "x86_64" ]]; then
        ARCH="amd64"
    elif [[ "$ARCH" == "aarch64" || "$ARCH" == "arm64" ]]; then
        ARCH="arm64"
    fi

    echo "System detected: $OS-$ARCH"
}

# Check if tool is installed
check_installed() {
    if command -v $1 &> /dev/null; then
        echo -e "${GREEN}✅ $1 is already installed: $(command -v $1)${NC}"
        return 0
    else
        return 1
    fi
}

# Install kubectl
install_kubectl() {
    echo ""
    echo "📦 Installing kubectl..."

    if check_installed kubectl; then
        return 0
    fi

    # Download latest kubectl
    curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/$OS/$ARCH/kubectl"

    # Install
    chmod +x kubectl
    sudo mv kubectl /usr/local/bin/

    # Verify
    if kubectl version --client &> /dev/null; then
        echo -e "${GREEN}✅ kubectl installed successfully${NC}"
    else
        echo -e "${RED}❌ kubectl installation failed${NC}"
        exit 1
    fi
}

# Install Minikube
install_minikube() {
    echo ""
    echo "📦 Installing Minikube..."

    if check_installed minikube; then
        return 0
    fi

    # Download Minikube
    curl -LO "https://storage.googleapis.com/minikube/releases/latest/minikube-$OS-$ARCH"

    # Install
    chmod +x minikube-$OS-$ARCH
    sudo mv minikube-$OS-$ARCH /usr/local/bin/minikube

    # Verify
    if minikube version &> /dev/null; then
        echo -e "${GREEN}✅ Minikube installed successfully${NC}"
        minikube version
    else
        echo -e "${RED}❌ Minikube installation failed${NC}"
        exit 1
    fi
}

# Install Helm
install_helm() {
    echo ""
    echo "📦 Installing Helm..."

    if check_installed helm; then
        return 0
    fi

    # Download Helm installer
    curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

    # Verify
    if helm version &> /dev/null; then
        echo -e "${GREEN}✅ Helm installed successfully${NC}"
    else
        echo -e "${YELLOW}⚠️ Helm installation may have issues${NC}"
    fi
}

# Configure Minikube
configure_minikube() {
    echo ""
    echo "⚙️ Configuring Minikube..."

    # Set memory and CPU
    minikube config set memory 8192
    minikube config set cpus 4
    minikube config set disk-size 40g

    # Set driver based on system
    if [[ "$OS" == "linux" ]]; then
        # Check for virtualization support
        if systemctl is-active --quiet docker; then
            echo "Using Docker driver"
            minikube config set driver docker
        elif command -v kvm2 &> /dev/null; then
            echo "Using KVM2 driver"
            minikube config set driver kvm2
        elif command -v podman &> /dev/null; then
            echo "Using Podman driver"
            minikube config set driver podman
        else
            echo "Using default driver"
        fi
    elif [[ "$OS" == "darwin" ]]; then
        echo "Using Docker driver for macOS"
        minikube config set driver docker
    fi

    echo -e "${GREEN}✅ Minikube configured${NC}"
    minikube config view
}

# Start Minikube cluster
start_minikube() {
    echo ""
    echo "🌟 Starting Minikube cluster..."

    # Check if already running
    if minikube status | grep -q "Running"; then
        echo -e "${YELLOW}Minikube is already running${NC}"
        return 0
    fi

    # Start with specific configuration
    minikube start \
        --memory=8192 \
        --cpus=4 \
        --disk-size=40g \
        --kubernetes-version=v1.28.3 \
        --addons=ingress,metrics-server,storage-provisioner,dashboard

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ Minikube cluster started successfully${NC}"
    else
        echo -e "${RED}❌ Failed to start Minikube${NC}"
        exit 1
    fi
}

# Setup kubectl context
setup_kubectl() {
    echo ""
    echo "🔧 Setting up kubectl context..."

    # Set context
    kubectl config use-context minikube

    # Verify connection
    if kubectl cluster-info &> /dev/null; then
        echo -e "${GREEN}✅ kubectl connected to Minikube${NC}"
        kubectl get nodes
    else
        echo -e "${RED}❌ kubectl connection failed${NC}"
        exit 1
    fi
}

# Enable required addons
enable_addons() {
    echo ""
    echo "🔌 Enabling Minikube addons..."

    addons=(
        "ingress"
        "metrics-server"
        "storage-provisioner"
        "dashboard"
        "registry"
    )

    for addon in "${addons[@]}"; do
        echo "Enabling $addon..."
        minikube addons enable $addon
    done

    echo -e "${GREEN}✅ Addons enabled${NC}"
    minikube addons list | grep enabled
}

# Create namespaces
create_namespaces() {
    echo ""
    echo "📁 Creating Kubernetes namespaces..."

    kubectl create namespace ai-rag --dry-run=client -o yaml | kubectl apply -f -
    kubectl create namespace monitoring --dry-run=client -o yaml | kubectl apply -f -

    echo -e "${GREEN}✅ Namespaces created${NC}"
    kubectl get namespaces
}

# Install NVIDIA GPU support (optional)
install_gpu_support() {
    echo ""
    read -p "Do you want to install NVIDIA GPU support? (y/n): " install_gpu

    if [ "$install_gpu" = "y" ]; then
        echo "Installing NVIDIA device plugin..."

        # Add NVIDIA device plugin
        kubectl apply -f https://raw.githubusercontent.com/NVIDIA/k8s-device-plugin/v0.14.0/nvidia-device-plugin.yml

        echo -e "${GREEN}✅ GPU support installed${NC}"
    fi
}

# Show cluster info
show_cluster_info() {
    echo ""
    echo "📊 Cluster Information"
    echo "====================="
    echo ""

    echo "Cluster status:"
    minikube status

    echo ""
    echo "Cluster info:"
    kubectl cluster-info

    echo ""
    echo "Nodes:"
    kubectl get nodes -o wide

    echo ""
    echo "Storage classes:"
    kubectl get storageclass

    echo ""
    echo "Enabled addons:"
    minikube addons list | grep enabled

    echo ""
    echo "Dashboard URL:"
    echo "Run: minikube dashboard"

    echo ""
    echo "Service URLs will be available at:"
    echo "- Minikube IP: $(minikube ip)"
    echo "- Services can be accessed via: minikube service <service-name> -n ai-rag"
}

# Main installation
main() {
    echo -e "${BLUE}This script will install and configure Minikube for the AI RAG system${NC}"
    echo ""

    # Detect system
    detect_system

    # Install components
    install_kubectl
    install_minikube
    install_helm

    # Configure and start
    configure_minikube
    start_minikube
    setup_kubectl

    # Setup cluster
    enable_addons
    create_namespaces
    install_gpu_support

    # Show info
    show_cluster_info

    echo ""
    echo "=========================================="
    echo -e "${GREEN}✅ Minikube installation complete!${NC}"
    echo "=========================================="
    echo ""
    echo "Next steps:"
    echo "1. Deploy AI RAG system: ./k8s-deploy.sh"
    echo "2. Access dashboard: minikube dashboard"
    echo "3. Check services: kubectl get all -n ai-rag"
    echo ""
    echo "Useful commands:"
    echo "- Stop cluster: minikube stop"
    echo "- Delete cluster: minikube delete"
    echo "- SSH to node: minikube ssh"
    echo "- View logs: minikube logs"
}

# Run main
main