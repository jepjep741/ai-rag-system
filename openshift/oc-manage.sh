#!/bin/bash

# OpenShift Management Script for AI RAG System

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

PROJECT="ai-rag"

# Show menu
show_menu() {
    echo ""
    echo -e "${BLUE}╔══════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║${NC}  🎯 AI RAG OpenShift Management             ${BLUE}║${NC}"
    echo -e "${BLUE}╚══════════════════════════════════════════════╝${NC}"
    echo ""
    echo "1)  📊 Show status"
    echo "2)  🚀 Deploy system"
    echo "3)  🛑 Stop system"
    echo "4)  🗑️  Delete project"
    echo "5)  📜 Show logs"
    echo "6)  🔌 Setup port forwarding"
    echo "7)  📥 Load models"
    echo "8)  🎯 Execute command in pod"
    echo "9)  📈 Show resource usage"
    echo "10) 🔄 Restart deployments"
    echo "11) 📦 Scale deployment"
    echo "12) 🔨 Manage builds"
    echo "13) 🚢 Trigger deployment"
    echo "14) 📝 Edit resources"
    echo "15) 🔍 Debug pod"
    echo "16) 🌐 Open console"
    echo "17) 📋 Export configuration"
    echo "18) 🔐 Manage secrets"
    echo "19) 🚦 Manage routes"
    echo "20) 📊 Show events"
    echo "0)  ❌ Exit"
    echo ""
    echo -e "${BLUE}═══════════════════════════════════════════════${NC}"
}

# Check connection
check_connection() {
    if ! oc whoami &> /dev/null; then
        echo -e "${RED}❌ Not logged in to OpenShift${NC}"
        echo "Login: oc login <cluster-url>"
        exit 1
    fi
}

# Show status
show_status() {
    echo -e "${BLUE}📊 System Status${NC}"
    echo "================"

    echo ""
    echo "Project: $PROJECT"
    echo "Cluster: $(oc whoami --show-server)"
    echo "User: $(oc whoami)"
    echo ""

    echo "Pods:"
    oc get pods -n $PROJECT

    echo ""
    echo "DeploymentConfigs:"
    oc get dc -n $PROJECT

    echo ""
    echo "Services:"
    oc get services -n $PROJECT

    echo ""
    echo "Routes:"
    oc get routes -n $PROJECT

    echo ""
    echo "PVCs:"
    oc get pvc -n $PROJECT

    echo ""
    echo "BuildConfigs:"
    oc get bc -n $PROJECT 2>/dev/null || echo "No BuildConfigs"
}

# Deploy system
deploy_system() {
    echo -e "${GREEN}🚀 Deploying AI RAG system...${NC}"

    if [ -f ./oc-deploy.sh ]; then
        ./oc-deploy.sh
    else
        echo "Deploy script not found. Applying manifests directly..."
        oc apply -f manifests/ -n $PROJECT
    fi
}

# Stop system
stop_system() {
    echo -e "${YELLOW}🛑 Stopping AI RAG system...${NC}"

    # Scale down DeploymentConfigs
    for dc in $(oc get dc -n $PROJECT -o jsonpath='{.items[*].metadata.name}'); do
        echo "Scaling down $dc..."
        oc scale dc/$dc --replicas=0 -n $PROJECT
    done

    # Scale down StatefulSets
    for sts in $(oc get statefulsets -n $PROJECT -o jsonpath='{.items[*].metadata.name}'); do
        echo "Scaling down $sts..."
        oc scale statefulset/$sts --replicas=0 -n $PROJECT
    done

    echo -e "${GREEN}✅ System stopped${NC}"
}

# Delete project
delete_project() {
    echo -e "${RED}🗑️ Deleting AI RAG project...${NC}"
    read -p "Are you sure? This will delete all resources and data! (yes/no): " confirm

    if [ "$confirm" = "yes" ]; then
        oc delete project $PROJECT
        echo -e "${GREEN}✅ Project deleted${NC}"
    else
        echo "Cancelled"
    fi
}

# Show logs
show_logs() {
    echo "Select pod to view logs:"

    # Get pod list
    pods=($(oc get pods -n $PROJECT -o jsonpath='{.items[*].metadata.name}'))

    if [ ${#pods[@]} -eq 0 ]; then
        echo -e "${RED}No pods found${NC}"
        return
    fi

    # Display pods
    for i in "${!pods[@]}"; do
        echo "$((i+1))) ${pods[$i]}"
    done
    echo "a) All pods (last 50 lines each)"
    echo "b) All builds"

    read -p "Select: " selection

    if [ "$selection" = "a" ]; then
        for pod in "${pods[@]}"; do
            echo ""
            echo "=== Logs for $pod ==="
            oc logs -n $PROJECT $pod --tail=50
        done
    elif [ "$selection" = "b" ]; then
        for bc in $(oc get bc -n $PROJECT -o jsonpath='{.items[*].metadata.name}'); do
            echo ""
            echo "=== Build logs for $bc ==="
            oc logs -n $PROJECT bc/$bc --tail=50
        done
    else
        pod_index=$((selection-1))
        if [ $pod_index -ge 0 ] && [ $pod_index -lt ${#pods[@]} ]; then
            oc logs -n $PROJECT ${pods[$pod_index]} -f
        else
            echo "Invalid selection"
        fi
    fi
}

# Setup port forwarding
setup_port_forwarding() {
    echo -e "${BLUE}🔌 Setting up port forwarding...${NC}"

    # Kill existing
    pkill -f "oc port-forward" 2>/dev/null

    # Forward services
    oc port-forward -n $PROJECT service/open-webui 8080:8080 &
    oc port-forward -n $PROJECT service/ollama 11434:11434 &
    oc port-forward -n $PROJECT service/chromadb 8000:8000 &
    oc port-forward -n $PROJECT service/qdrant-lb 6333:6333 &

    echo -e "${GREEN}✅ Port forwarding active${NC}"
    echo ""
    echo "Services available at:"
    echo "- Open WebUI: http://localhost:8080"
    echo "- Ollama: http://localhost:11434"
    echo "- ChromaDB: http://localhost:8000"
    echo "- Qdrant: http://localhost:6333"
}

# Load models
load_models() {
    echo -e "${BLUE}📥 Loading models...${NC}"

    # Get Ollama pod
    OLLAMA_POD=$(oc get pods -n $PROJECT -l app=ollama -o jsonpath='{.items[0].metadata.name}')

    if [ -z "$OLLAMA_POD" ]; then
        echo -e "${RED}Ollama pod not found${NC}"
        return
    fi

    echo "Available models:"
    echo "1) phi3:mini (2GB)"
    echo "2) llama3.2:latest (5GB)"
    echo "3) mistral:latest (5GB)"
    echo "4) codellama:7b (5GB)"
    echo "5) Custom model"
    echo "6) List loaded models"

    read -p "Select option: " model_choice

    case $model_choice in
        1) model="phi3:mini" ;;
        2) model="llama3.2:latest" ;;
        3) model="mistral:latest" ;;
        4) model="codellama:7b" ;;
        5) read -p "Enter model name: " model ;;
        6)
            echo "Loaded models:"
            oc exec -n $PROJECT $OLLAMA_POD -- ollama list
            return
            ;;
        *) echo "Invalid choice"; return ;;
    esac

    echo "Loading $model..."
    oc exec -n $PROJECT $OLLAMA_POD -- ollama pull $model
}

# Execute command
exec_command() {
    echo "Select pod:"

    # Get pod list
    pods=($(oc get pods -n $PROJECT -o jsonpath='{.items[*].metadata.name}'))

    for i in "${!pods[@]}"; do
        echo "$((i+1))) ${pods[$i]}"
    done

    read -p "Select: " pod_selection
    pod_index=$((pod_selection-1))

    if [ $pod_index -ge 0 ] && [ $pod_index -lt ${#pods[@]} ]; then
        read -p "Enter command: " command
        oc exec -it -n $PROJECT ${pods[$pod_index]} -- $command
    else
        echo "Invalid selection"
    fi
}

# Show resource usage
show_resources() {
    echo -e "${BLUE}📈 Resource Usage${NC}"
    echo "=================="

    # Get node resources
    echo "Node Resources:"
    oc adm top nodes

    echo ""
    echo "Pod Resources:"
    oc adm top pods -n $PROJECT
}

# Restart deployments
restart_deployments() {
    echo -e "${YELLOW}🔄 Restarting deployments...${NC}"

    # Rollout latest for all DCs
    for dc in $(oc get dc -n $PROJECT -o jsonpath='{.items[*].metadata.name}'); do
        echo "Rolling out $dc..."
        oc rollout latest dc/$dc -n $PROJECT
    done

    # Restart StatefulSets
    for sts in $(oc get statefulsets -n $PROJECT -o jsonpath='{.items[*].metadata.name}'); do
        echo "Restarting $sts..."
        oc rollout restart statefulset/$sts -n $PROJECT
    done

    echo -e "${GREEN}✅ Restart initiated${NC}"
}

# Scale deployment
scale_deployment() {
    echo "Select resource to scale:"
    echo "1) open-webui"
    echo "2) ollama"
    echo "3) chromadb"
    echo "4) qdrant"

    read -p "Select: " resource_choice

    case $resource_choice in
        1) resource="dc/open-webui" ;;
        2) resource="dc/ollama" ;;
        3) resource="dc/chromadb" ;;
        4) resource="statefulset/qdrant" ;;
        *) echo "Invalid choice"; return ;;
    esac

    read -p "Number of replicas: " replicas

    oc scale $resource --replicas=$replicas -n $PROJECT
    echo -e "${GREEN}✅ Scaled to $replicas replicas${NC}"
}

# Manage builds
manage_builds() {
    echo -e "${BLUE}🔨 Build Management${NC}"
    echo "=================="

    echo "1) Show builds"
    echo "2) Start build"
    echo "3) Cancel build"
    echo "4) Show build logs"

    read -p "Select: " build_choice

    case $build_choice in
        1)
            echo "Builds:"
            oc get builds -n $PROJECT
            ;;
        2)
            echo "Available BuildConfigs:"
            oc get bc -n $PROJECT
            read -p "Enter BuildConfig name: " bc_name
            oc start-build $bc_name -n $PROJECT
            ;;
        3)
            oc get builds -n $PROJECT
            read -p "Enter build name to cancel: " build_name
            oc cancel-build $build_name -n $PROJECT
            ;;
        4)
            oc get builds -n $PROJECT
            read -p "Enter build name: " build_name
            oc logs -f build/$build_name -n $PROJECT
            ;;
        *)
            echo "Invalid choice"
            ;;
    esac
}

# Trigger deployment
trigger_deployment() {
    echo "Select DeploymentConfig to trigger:"

    dcs=($(oc get dc -n $PROJECT -o jsonpath='{.items[*].metadata.name}'))

    for i in "${!dcs[@]}"; do
        echo "$((i+1))) ${dcs[$i]}"
    done

    read -p "Select: " dc_selection
    dc_index=$((dc_selection-1))

    if [ $dc_index -ge 0 ] && [ $dc_index -lt ${#dcs[@]} ]; then
        oc rollout latest dc/${dcs[$dc_index]} -n $PROJECT
        echo -e "${GREEN}✅ Deployment triggered${NC}"
    else
        echo "Invalid selection"
    fi
}

# Edit resources
edit_resources() {
    echo "Select resource type to edit:"
    echo "1) DeploymentConfig"
    echo "2) Service"
    echo "3) Route"
    echo "4) ConfigMap"
    echo "5) Secret"

    read -p "Select: " resource_type

    case $resource_type in
        1) type="dc" ;;
        2) type="service" ;;
        3) type="route" ;;
        4) type="configmap" ;;
        5) type="secret" ;;
        *) echo "Invalid choice"; return ;;
    esac

    echo "Available $type:"
    oc get $type -n $PROJECT

    read -p "Enter resource name: " resource_name
    oc edit $type/$resource_name -n $PROJECT
}

# Debug pod
debug_pod() {
    echo "Select pod to debug:"

    # Get pod list
    pods=($(oc get pods -n $PROJECT -o jsonpath='{.items[*].metadata.name}'))

    for i in "${!pods[@]}"; do
        echo "$((i+1))) ${pods[$i]}"
    done

    read -p "Select: " pod_selection
    pod_index=$((pod_selection-1))

    if [ $pod_index -ge 0 ] && [ $pod_index -lt ${#pods[@]} ]; then
        echo ""
        echo "1) Describe pod"
        echo "2) Debug with shell"
        echo "3) Show events"
        echo "4) Copy files from pod"

        read -p "Select action: " action

        case $action in
            1)
                oc describe pod -n $PROJECT ${pods[$pod_index]}
                ;;
            2)
                oc debug ${pods[$pod_index]} -n $PROJECT
                ;;
            3)
                oc get events -n $PROJECT --field-selector involvedObject.name=${pods[$pod_index]}
                ;;
            4)
                read -p "Source path in pod: " src
                read -p "Destination path: " dest
                oc cp -n $PROJECT ${pods[$pod_index]}:$src $dest
                ;;
            *)
                echo "Invalid choice"
                ;;
        esac
    else
        echo "Invalid selection"
    fi
}

# Open console
open_console() {
    echo -e "${BLUE}🌐 Opening OpenShift console...${NC}"

    # Get console URL
    if command -v crc &> /dev/null; then
        crc console
    else
        CONSOLE_URL=$(oc whoami --show-console)
        echo "Console URL: $CONSOLE_URL"

        # Try to open in browser
        if command -v xdg-open &> /dev/null; then
            xdg-open $CONSOLE_URL
        elif command -v open &> /dev/null; then
            open $CONSOLE_URL
        fi
    fi
}

# Export configuration
export_config() {
    echo -e "${BLUE}📋 Exporting configuration...${NC}"

    timestamp=$(date +%Y%m%d_%H%M%S)
    export_dir="oc-export-$timestamp"
    mkdir -p $export_dir

    # Export all resources
    oc get all,pvc,configmap,secret,route,imagestream,buildconfig -n $PROJECT -o yaml > $export_dir/resources.yaml

    # Export individual resources
    for type in dc service route pvc configmap secret; do
        mkdir -p $export_dir/$type
        for resource in $(oc get $type -n $PROJECT -o jsonpath='{.items[*].metadata.name}'); do
            oc get $type/$resource -n $PROJECT -o yaml > $export_dir/$type/$resource.yaml
        done
    done

    echo -e "${GREEN}✅ Configuration exported to $export_dir${NC}"
}

# Manage secrets
manage_secrets() {
    echo -e "${BLUE}🔐 Secret Management${NC}"
    echo "==================="

    echo "1) List secrets"
    echo "2) View secret"
    echo "3) Create secret"
    echo "4) Edit secret"
    echo "5) Delete secret"

    read -p "Select: " secret_choice

    case $secret_choice in
        1)
            oc get secrets -n $PROJECT
            ;;
        2)
            oc get secrets -n $PROJECT
            read -p "Enter secret name: " secret_name
            oc get secret $secret_name -n $PROJECT -o yaml
            ;;
        3)
            echo "Select secret type:"
            echo "1) Generic"
            echo "2) Docker registry"
            read -p "Select: " type_choice

            read -p "Secret name: " secret_name

            if [ "$type_choice" = "1" ]; then
                read -p "Key: " key
                read -p "Value: " value
                oc create secret generic $secret_name --from-literal=$key=$value -n $PROJECT
            else
                read -p "Docker server: " server
                read -p "Username: " username
                read -s -p "Password: " password
                echo ""
                oc create secret docker-registry $secret_name \
                    --docker-server=$server \
                    --docker-username=$username \
                    --docker-password=$password \
                    -n $PROJECT
            fi
            ;;
        4)
            oc get secrets -n $PROJECT
            read -p "Enter secret name: " secret_name
            oc edit secret/$secret_name -n $PROJECT
            ;;
        5)
            oc get secrets -n $PROJECT
            read -p "Enter secret name to delete: " secret_name
            oc delete secret/$secret_name -n $PROJECT
            ;;
        *)
            echo "Invalid choice"
            ;;
    esac
}

# Manage routes
manage_routes() {
    echo -e "${BLUE}🚦 Route Management${NC}"
    echo "=================="

    echo "1) List routes"
    echo "2) Create route"
    echo "3) Edit route"
    echo "4) Delete route"
    echo "5) Show route details"

    read -p "Select: " route_choice

    case $route_choice in
        1)
            oc get routes -n $PROJECT
            ;;
        2)
            read -p "Route name: " route_name
            read -p "Service name: " service_name
            read -p "Target port: " port
            read -p "Hostname (optional): " hostname

            if [ -z "$hostname" ]; then
                oc expose service/$service_name --port=$port --name=$route_name -n $PROJECT
            else
                oc expose service/$service_name --port=$port --name=$route_name --hostname=$hostname -n $PROJECT
            fi
            ;;
        3)
            oc get routes -n $PROJECT
            read -p "Enter route name: " route_name
            oc edit route/$route_name -n $PROJECT
            ;;
        4)
            oc get routes -n $PROJECT
            read -p "Enter route name to delete: " route_name
            oc delete route/$route_name -n $PROJECT
            ;;
        5)
            oc get routes -n $PROJECT
            read -p "Enter route name: " route_name
            oc describe route/$route_name -n $PROJECT
            echo ""
            echo "Route URL: http://$(oc get route $route_name -n $PROJECT -o jsonpath='{.spec.host}')"
            ;;
        *)
            echo "Invalid choice"
            ;;
    esac
}

# Show events
show_events() {
    echo -e "${BLUE}📊 Recent Events${NC}"
    echo "==============="

    echo "1) All events"
    echo "2) Warning events only"
    echo "3) Events for specific pod"
    echo "4) Watch events"

    read -p "Select: " event_choice

    case $event_choice in
        1)
            oc get events -n $PROJECT --sort-by='.lastTimestamp'
            ;;
        2)
            oc get events -n $PROJECT --field-selector type=Warning --sort-by='.lastTimestamp'
            ;;
        3)
            oc get pods -n $PROJECT
            read -p "Enter pod name: " pod_name
            oc get events -n $PROJECT --field-selector involvedObject.name=$pod_name --sort-by='.lastTimestamp'
            ;;
        4)
            oc get events -n $PROJECT --watch
            ;;
        *)
            echo "Invalid choice"
            ;;
    esac
}

# Handle command line arguments
if [ $# -gt 0 ]; then
    case $1 in
        status) show_status; exit 0 ;;
        deploy) deploy_system; exit 0 ;;
        stop) stop_system; exit 0 ;;
        delete) delete_project; exit 0 ;;
        logs) show_logs; exit 0 ;;
        port-forward) setup_port_forwarding; exit 0 ;;
        *) echo "Unknown command: $1"; exit 1 ;;
    esac
fi

# Main loop
while true; do
    show_menu
    read -p "Select option: " choice

    check_connection

    case $choice in
        1) show_status ;;
        2) deploy_system ;;
        3) stop_system ;;
        4) delete_project ;;
        5) show_logs ;;
        6) setup_port_forwarding ;;
        7) load_models ;;
        8) exec_command ;;
        9) show_resources ;;
        10) restart_deployments ;;
        11) scale_deployment ;;
        12) manage_builds ;;
        13) trigger_deployment ;;
        14) edit_resources ;;
        15) debug_pod ;;
        16) open_console ;;
        17) export_config ;;
        18) manage_secrets ;;
        19) manage_routes ;;
        20) show_events ;;
        0) echo -e "${GREEN}Goodbye! 👋${NC}"; exit 0 ;;
        *) echo -e "${RED}Invalid option${NC}" ;;
    esac

    if [ "$choice" != "5" ] && [ "$choice" != "0" ]; then
        echo ""
        read -p "Press Enter to continue..."
    fi
done