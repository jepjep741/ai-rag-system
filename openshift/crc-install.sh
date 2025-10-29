#!/bin/bash

# OpenShift Local (CodeReady Containers) Installation Script

echo "🚀 OpenShift Local (CRC) Installation for AI RAG System"
echo "========================================================"
echo ""

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Variables
CRC_VERSION="2.30.0"
CRC_MEMORY="16384"
CRC_CPUS="6"
CRC_DISK="40"
PULL_SECRET_URL="https://console.redhat.com/openshift/create/local"

# Detect system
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

# Check prerequisites
check_prerequisites() {
    echo ""
    echo "📋 Checking prerequisites..."

    # Check memory
    total_mem=$(free -g 2>/dev/null | awk '/^Mem:/{print $2}' || sysctl -n hw.memsize | awk '{print int($1/1024/1024/1024)}')
    if [ "$total_mem" -lt 12 ]; then
        echo -e "${YELLOW}⚠️  Minimum 12GB RAM required (16GB recommended)${NC}"
        echo "   Current: ${total_mem}GB"
    else
        echo -e "${GREEN}✅ RAM: ${total_mem}GB${NC}"
    fi

    # Check virtualization
    if [[ "$OS" == "linux" ]]; then
        if grep -E '(vmx|svm)' /proc/cpuinfo > /dev/null; then
            echo -e "${GREEN}✅ Virtualization enabled${NC}"
        else
            echo -e "${RED}❌ Virtualization not enabled in BIOS${NC}"
            exit 1
        fi
    fi

    # Check if Docker/Podman is running (conflict)
    if systemctl is-active --quiet docker || systemctl is-active --quiet podman; then
        echo -e "${YELLOW}⚠️  Docker/Podman is running. May conflict with CRC${NC}"
        echo "   Consider stopping: sudo systemctl stop docker podman"
    fi

    echo -e "${GREEN}✅ Prerequisites check complete${NC}"
}

# Install oc CLI
install_oc() {
    echo ""
    echo "📦 Installing OpenShift CLI (oc)..."

    if command -v oc &> /dev/null; then
        echo -e "${GREEN}✅ oc is already installed${NC}"
        oc version --client
        return 0
    fi

    # Download oc
    OC_URL="https://mirror.openshift.com/pub/openshift-v4/clients/ocp/latest/openshift-client-$OS-$ARCH.tar.gz"

    curl -L $OC_URL -o oc.tar.gz
    tar -xzf oc.tar.gz
    sudo mv oc /usr/local/bin/
    sudo mv kubectl /usr/local/bin/
    rm -f oc.tar.gz

    if command -v oc &> /dev/null; then
        echo -e "${GREEN}✅ oc installed successfully${NC}"
        oc version --client
    else
        echo -e "${RED}❌ oc installation failed${NC}"
        exit 1
    fi
}

# Install CRC
install_crc() {
    echo ""
    echo "📦 Installing OpenShift Local (CRC)..."

    if command -v crc &> /dev/null; then
        echo -e "${GREEN}✅ CRC is already installed${NC}"
        crc version
        return 0
    fi

    # Download CRC
    CRC_URL="https://developers.redhat.com/content-gateway/file/pub/openshift-v4/clients/crc/$CRC_VERSION/crc-$OS-$ARCH.tar.xz"

    echo "Downloading CRC $CRC_VERSION..."
    curl -L $CRC_URL -o crc.tar.xz

    # Extract and install
    tar -xf crc.tar.xz
    sudo mv crc-$OS-*-$ARCH/crc /usr/local/bin/
    rm -rf crc.tar.xz crc-$OS-*-$ARCH

    if command -v crc &> /dev/null; then
        echo -e "${GREEN}✅ CRC installed successfully${NC}"
        crc version
    else
        echo -e "${RED}❌ CRC installation failed${NC}"
        exit 1
    fi
}

# Setup CRC
setup_crc() {
    echo ""
    echo "⚙️  Setting up OpenShift Local..."

    # Clean previous setup if exists
    if [ -d "$HOME/.crc" ]; then
        echo "Found existing CRC installation"
        read -p "Clean and reinstall? (y/n): " clean
        if [ "$clean" = "y" ]; then
            crc delete --force
            crc cleanup
        fi
    fi

    # Setup CRC
    echo "Running CRC setup..."
    crc setup

    if [ $? -ne 0 ]; then
        echo -e "${RED}❌ CRC setup failed${NC}"
        exit 1
    fi

    echo -e "${GREEN}✅ CRC setup complete${NC}"
}

# Configure CRC
configure_crc() {
    echo ""
    echo "🔧 Configuring CRC..."

    # Set configuration
    crc config set memory $CRC_MEMORY
    crc config set cpus $CRC_CPUS
    crc config set disk-size $CRC_DISK
    crc config set enable-cluster-monitoring false  # Save resources
    crc config set kubeadmin-password "ai-rag-admin"  # Set known password

    # Enable experimental features
    crc config set enable-experimental-features true

    echo "Current configuration:"
    crc config view

    echo -e "${GREEN}✅ CRC configured${NC}"
}

# Get pull secret
get_pull_secret() {
    echo ""
    echo "🔑 Pull Secret Required"
    echo "======================="
    echo ""
    echo "OpenShift Local requires a pull secret from Red Hat."
    echo ""
    echo "1. Open your browser and go to:"
    echo "   ${BLUE}$PULL_SECRET_URL${NC}"
    echo ""
    echo "2. Log in with your Red Hat account (free registration if needed)"
    echo ""
    echo "3. Download or copy the pull secret"
    echo ""

    # Check if pull secret file exists
    if [ -f "$HOME/pull-secret.txt" ]; then
        echo -e "${GREEN}✅ Found pull secret at ~/pull-secret.txt${NC}"
        PULL_SECRET="$HOME/pull-secret.txt"
    else
        read -p "Enter path to pull secret file: " PULL_SECRET

        if [ ! -f "$PULL_SECRET" ]; then
            echo -e "${RED}❌ Pull secret file not found${NC}"
            exit 1
        fi
    fi
}

# Start CRC
start_crc() {
    echo ""
    echo "🚀 Starting OpenShift Local cluster..."
    echo "This may take 10-15 minutes on first start..."

    crc start --pull-secret-file "$PULL_SECRET"

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ OpenShift Local started successfully${NC}"
    else
        echo -e "${RED}❌ Failed to start OpenShift Local${NC}"
        exit 1
    fi
}

# Setup environment
setup_environment() {
    echo ""
    echo "🔧 Setting up environment..."

    # Setup oc environment
    eval $(crc oc-env)

    # Login as kubeadmin
    echo "Logging in to OpenShift..."
    oc login -u kubeadmin -p $(crc console --credentials | grep kubeadmin | awk '{print $NF}') https://api.crc.testing:6443

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ Logged in to OpenShift${NC}"
    else
        echo -e "${RED}❌ Login failed${NC}"
        exit 1
    fi

    # Create AI-RAG project
    echo "Creating ai-rag project..."
    oc new-project ai-rag --description="AI RAG System" --display-name="AI RAG"

    echo -e "${GREEN}✅ Environment setup complete${NC}"
}

# Install OpenShift operators
install_operators() {
    echo ""
    echo "📦 Installing OpenShift Operators..."

    # Install Red Hat OpenShift Pipelines (Tekton)
    cat <<EOF | oc apply -f -
apiVersion: operators.coreos.com/v1alpha1
kind: Subscription
metadata:
  name: openshift-pipelines-operator
  namespace: openshift-operators
spec:
  channel: stable
  name: openshift-pipelines-operator-rh
  source: redhat-operators
  sourceNamespace: openshift-marketplace
EOF

    # Install Red Hat OpenShift GitOps (ArgoCD)
    cat <<EOF | oc apply -f -
apiVersion: operators.coreos.com/v1alpha1
kind: Subscription
metadata:
  name: openshift-gitops-operator
  namespace: openshift-operators
spec:
  channel: stable
  name: openshift-gitops-operator
  source: redhat-operators
  sourceNamespace: openshift-marketplace
EOF

    echo -e "${GREEN}✅ Operators installation initiated${NC}"
}

# Configure registry
configure_registry() {
    echo ""
    echo "🔧 Configuring internal registry..."

    # Enable internal registry
    oc patch configs.imageregistry.operator.openshift.io cluster --type merge --patch '{"spec":{"managementState":"Managed","storage":{"emptyDir":{}}}}'

    # Expose registry
    oc patch configs.imageregistry.operator.openshift.io cluster --type merge --patch '{"spec":{"defaultRoute":true}}'

    echo -e "${GREEN}✅ Registry configured${NC}"
}

# Show cluster info
show_info() {
    echo ""
    echo "📊 OpenShift Local Information"
    echo "=============================="
    echo ""

    echo "Status:"
    crc status

    echo ""
    echo "Console Credentials:"
    crc console --credentials

    echo ""
    echo "Access URLs:"
    echo "  Console: $(crc console --url)"
    echo "  API: https://api.crc.testing:6443"

    echo ""
    echo "Projects:"
    oc get projects

    echo ""
    echo "Nodes:"
    oc get nodes

    echo ""
    echo "Storage Classes:"
    oc get storageclass
}

# Create shortcuts
create_shortcuts() {
    echo ""
    echo "📝 Creating convenience scripts..."

    # Create start script
    cat > crc-start.sh <<'EOF'
#!/bin/bash
crc start
eval $(crc oc-env)
oc login -u kubeadmin -p $(crc console --credentials | grep kubeadmin | awk '{print $NF}') https://api.crc.testing:6443
oc project ai-rag
echo "Ready! Console: $(crc console --url)"
EOF

    # Create stop script
    cat > crc-stop.sh <<'EOF'
#!/bin/bash
crc stop
echo "OpenShift Local stopped"
EOF

    # Create console script
    cat > crc-console.sh <<'EOF'
#!/bin/bash
crc console
EOF

    chmod +x crc-*.sh

    echo -e "${GREEN}✅ Scripts created${NC}"
}

# Main installation
main() {
    echo -e "${BLUE}Installing OpenShift Local for AI RAG System${NC}"
    echo ""

    # Detect system
    detect_system

    # Check prerequisites
    check_prerequisites

    # Install components
    install_oc
    install_crc

    # Setup CRC
    setup_crc
    configure_crc

    # Get pull secret
    get_pull_secret

    # Start cluster
    start_crc

    # Setup environment
    setup_environment

    # Install operators
    install_operators

    # Configure registry
    configure_registry

    # Create shortcuts
    create_shortcuts

    # Show info
    show_info

    echo ""
    echo "=========================================="
    echo -e "${GREEN}✅ OpenShift Local installation complete!${NC}"
    echo "=========================================="
    echo ""
    echo "Next steps:"
    echo "1. Deploy AI RAG: ./oc-deploy.sh"
    echo "2. Access console: $(crc console --url)"
    echo "3. Login: kubeadmin / $(crc console --credentials | grep kubeadmin | awk '{print $NF}')"
    echo ""
    echo "Quick commands:"
    echo "  Start: ./crc-start.sh"
    echo "  Stop: ./crc-stop.sh"
    echo "  Console: ./crc-console.sh"
    echo ""
    echo "Environment setup:"
    echo "  eval \$(crc oc-env)"
    echo "  oc login -u kubeadmin -p <password>"
}

# Run main
main