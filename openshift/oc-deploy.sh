#!/bin/bash

# OpenShift Deployment Script for AI RAG System

echo "🚀 Deploying AI RAG System to OpenShift"
echo "======================================="
echo ""

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Variables
PROJECT_NAME="ai-rag"
MANIFESTS_DIR="./manifests"
TEMPLATES_DIR="./templates"
OPERATORS_DIR="./operators"

# Check prerequisites
check_prerequisites() {
    echo "📋 Checking prerequisites..."

    # Check oc CLI
    if ! command -v oc &> /dev/null; then
        echo -e "${RED}❌ oc CLI not found${NC}"
        echo "Please install OpenShift CLI first"
        exit 1
    fi

    # Check if logged in
    if ! oc whoami &> /dev/null; then
        echo -e "${RED}❌ Not logged in to OpenShift${NC}"
        echo "Please login: oc login <cluster-url>"
        exit 1
    fi

    # Check if CRC is running (if using CRC)
    if command -v crc &> /dev/null; then
        if ! crc status | grep -q "Running"; then
            echo -e "${YELLOW}⚠️  CRC not running${NC}"
            echo "Start CRC: crc start"
            exit 1
        fi
    fi

    echo -e "${GREEN}✅ Prerequisites check passed${NC}"
    echo "Cluster: $(oc whoami --show-server)"
    echo "User: $(oc whoami)"
}

# Create project
create_project() {
    echo ""
    echo "📦 Creating project..."

    # Check if project exists
    if oc get project $PROJECT_NAME &> /dev/null; then
        echo "Project $PROJECT_NAME already exists"
        read -p "Delete and recreate? (y/n): " recreate
        if [ "$recreate" = "y" ]; then
            oc delete project $PROJECT_NAME
            echo "Waiting for project deletion..."
            while oc get project $PROJECT_NAME &> /dev/null; do
                sleep 2
            done
        else
            echo "Using existing project"
            oc project $PROJECT_NAME
            return
        fi
    fi

    # Create project
    oc new-project $PROJECT_NAME \
        --description="AI RAG System with Ollama and Vector Databases" \
        --display-name="AI RAG System"

    echo -e "${GREEN}✅ Project created${NC}"
}

# Deploy using manifests
deploy_manifests() {
    echo ""
    echo "📦 Deploying with manifests..."

    # Apply manifests in order
    echo "Creating RBAC..."
    oc apply -f $MANIFESTS_DIR/rbac.yaml

    echo "Creating ImageStreams..."
    oc apply -f $MANIFESTS_DIR/imagestreams.yaml

    echo "Deploying Ollama..."
    oc apply -f $MANIFESTS_DIR/ollama-deploymentconfig.yaml

    echo "Deploying ChromaDB..."
    oc apply -f $MANIFESTS_DIR/chromadb-deploymentconfig.yaml

    echo "Deploying Qdrant..."
    oc apply -f $MANIFESTS_DIR/qdrant-statefulset.yaml

    echo "Deploying Open WebUI..."
    oc apply -f $MANIFESTS_DIR/open-webui-deploymentconfig.yaml

    echo "Creating Routes..."
    oc apply -f $MANIFESTS_DIR/routes.yaml

    echo -e "${GREEN}✅ Manifests deployed${NC}"
}

# Deploy using template
deploy_template() {
    echo ""
    echo "📦 Deploying with template..."

    # Process and apply template
    oc process -f $TEMPLATES_DIR/ai-rag-template.yaml \
        -p APPLICATION_NAME=ai-rag \
        -p APPLICATION_DOMAIN=ai-rag.apps.crc.testing \
        | oc apply -f -

    echo -e "${GREEN}✅ Template deployed${NC}"
}

# Install operators
install_operators() {
    echo ""
    echo "📦 Installing operators..."

    read -p "Install recommended operators? (y/n): " install_ops
    if [ "$install_ops" != "y" ]; then
        return
    fi

    # Apply operator subscriptions
    oc apply -f $OPERATORS_DIR/operator-subscriptions.yaml

    echo "Waiting for operators to install..."
    sleep 30

    echo -e "${GREEN}✅ Operators installed${NC}"
}

# Wait for deployments
wait_for_deployments() {
    echo ""
    echo "⏳ Waiting for deployments to be ready..."

    # Wait for DeploymentConfigs
    for dc in ollama open-webui chromadb; do
        echo "Waiting for $dc..."
        oc rollout status dc/$dc -n $PROJECT_NAME --timeout=300s || true
    done

    # Wait for StatefulSet
    echo "Waiting for qdrant..."
    oc rollout status statefulset/qdrant -n $PROJECT_NAME --timeout=300s || true

    # Check pod status
    echo ""
    echo "Pod Status:"
    oc get pods -n $PROJECT_NAME
}

# Load models
load_models() {
    echo ""
    echo "📥 Loading models into Ollama..."

    # Get Ollama pod
    OLLAMA_POD=$(oc get pods -n $PROJECT_NAME -l app=ollama -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)

    if [ -z "$OLLAMA_POD" ]; then
        echo -e "${YELLOW}⚠️  Ollama pod not ready yet${NC}"
        return
    fi

    # Load models in background
    models=("phi3:mini" "llama3.2:latest" "nomic-embed-text:latest")

    for model in "${models[@]}"; do
        echo "Loading $model..."
        oc exec -n $PROJECT_NAME $OLLAMA_POD -- ollama pull $model &
    done

    echo -e "${YELLOW}Models loading in background...${NC}"
}

# Setup builds
setup_builds() {
    echo ""
    echo "🔨 Setting up builds..."

    read -p "Create BuildConfigs? (y/n): " create_builds
    if [ "$create_builds" != "y" ]; then
        return
    fi

    # Apply BuildConfigs
    oc apply -f $MANIFESTS_DIR/buildconfig.yaml

    # Start a build
    read -p "Start Ollama models loader build? (y/n): " start_build
    if [ "$start_build" = "y" ]; then
        oc start-build ollama-models-loader -n $PROJECT_NAME
        echo "Build started. Check status: oc logs -f bc/ollama-models-loader"
    fi

    echo -e "${GREEN}✅ Builds configured${NC}"
}

# Get access information
get_access_info() {
    echo ""
    echo "📊 Access Information"
    echo "===================="
    echo ""

    # Get routes
    echo "🌐 Routes:"
    oc get routes -n $PROJECT_NAME

    echo ""
    echo "📝 Access URLs:"

    # Get route URLs
    WEBUI_URL=$(oc get route open-webui -n $PROJECT_NAME -o jsonpath='{.spec.host}' 2>/dev/null)
    OLLAMA_URL=$(oc get route ollama-api -n $PROJECT_NAME -o jsonpath='{.spec.host}' 2>/dev/null)

    if [ ! -z "$WEBUI_URL" ]; then
        echo "  Open WebUI: https://$WEBUI_URL"
    fi
    if [ ! -z "$OLLAMA_URL" ]; then
        echo "  Ollama API: https://$OLLAMA_URL"
    fi

    echo ""
    echo "🔑 Default Credentials:"
    echo "  Open WebUI: No auth (set WEBUI_AUTH=true to enable)"

    echo ""
    echo "💾 Storage:"
    oc get pvc -n $PROJECT_NAME
}

# Show status
show_status() {
    echo ""
    echo "📋 Deployment Status"
    echo "==================="
    echo ""

    echo "Pods:"
    oc get pods -n $PROJECT_NAME

    echo ""
    echo "Services:"
    oc get svc -n $PROJECT_NAME

    echo ""
    echo "Routes:"
    oc get routes -n $PROJECT_NAME

    echo ""
    echo "PVCs:"
    oc get pvc -n $PROJECT_NAME

    echo ""
    echo "DeploymentConfigs:"
    oc get dc -n $PROJECT_NAME

    echo ""
    echo "BuildConfigs:"
    oc get bc -n $PROJECT_NAME 2>/dev/null || echo "No BuildConfigs"
}

# Deployment menu
deployment_menu() {
    echo ""
    echo "Select deployment method:"
    echo "1) Deploy with manifests"
    echo "2) Deploy with template"
    echo "3) Full deployment (manifests + operators + builds)"

    read -p "Choice (1-3): " choice

    case $choice in
        1)
            deploy_manifests
            ;;
        2)
            deploy_template
            ;;
        3)
            deploy_manifests
            install_operators
            setup_builds
            ;;
        *)
            echo "Invalid choice"
            exit 1
            ;;
    esac
}

# Main deployment
main() {
    echo -e "${BLUE}OpenShift AI RAG System Deployment${NC}"
    echo ""

    # Check prerequisites
    check_prerequisites

    # Create project
    create_project

    # Deployment
    deployment_menu

    # Wait for deployments
    wait_for_deployments

    # Load models
    load_models

    # Show status
    show_status

    # Get access info
    get_access_info

    echo ""
    echo "=========================================="
    echo -e "${GREEN}✅ Deployment successful!${NC}"
    echo "=========================================="
    echo ""
    echo "Next steps:"
    echo "1. Access Open WebUI at the URL shown above"
    echo "2. Monitor pods: oc get pods -n $PROJECT_NAME --watch"
    echo "3. View logs: oc logs -f <pod-name> -n $PROJECT_NAME"
    echo "4. Manage with: ./oc-manage.sh"
    echo ""
    echo "Tips:"
    echo "- Port forward: oc port-forward svc/open-webui 8080:8080 -n $PROJECT_NAME"
    echo "- Debug pod: oc debug <pod-name> -n $PROJECT_NAME"
    echo "- Get console: oc console"
}

# Handle command line arguments
if [ $# -gt 0 ]; then
    case $1 in
        status)
            check_prerequisites
            oc project $PROJECT_NAME 2>/dev/null || echo "Project not found"
            show_status
            ;;
        delete)
            check_prerequisites
            oc delete project $PROJECT_NAME
            echo "Project deleted"
            ;;
        *)
            echo "Usage: $0 [status|delete]"
            exit 1
            ;;
    esac
    exit 0
fi

# Run main
main