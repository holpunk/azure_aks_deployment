#!/bin/bash

# Exit immediately if a command exits with a non-zero status
set -e

IMAGE_NAME="spring-boot-app"

echo "========================================="
echo "  Deploying Multi-Service App to Azure AKS "
echo "========================================="

# 1. Login to Azure (if not already logged in)
echo "Logging in to Azure..."
# Uncomment the line below if you aren't logged in already
# az login

# 2. Provision infrastructure with Terraform
echo "Provisioning infrastructure with Terraform..."
cd terraform
terraform init
terraform apply -auto-approve
cd ..

# 3. Get output variables from Terraform
echo "Getting output variables from Terraform..."
RESOURCE_GROUP=$(terraform -chdir=terraform output -raw resource_group_name)
ACR_NAME=$(terraform -chdir=terraform output -raw acr_name)
CLUSTER_NAME=$(terraform -chdir=terraform output -raw kubernetes_cluster_name)
ACR_LOGIN_SERVER=$(terraform -chdir=terraform output -raw acr_login_server)
APP_INSIGHTS_CONNECTION_STRING=$(terraform -chdir=terraform output -raw app_insights_connection_string)

# 4. Get AKS credentials to use with kubectl
echo "Getting AKS Credentials..."
az aks get-credentials --resource-group $RESOURCE_GROUP --name $CLUSTER_NAME --overwrite-existing

# 5. Install Helm if not already installed
if ! [ -x "$(command -v helm)" ]; then
  echo "Helm not found. Installing Helm..."
  curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
fi

# 6. Create Namespaces
echo "Creating Kubernetes Namespaces..."
kubectl create namespace spring-boot-app-ns --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace api-services-ns --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace ingress-basic --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace monitoring --dry-run=client -o yaml | kubectl apply -f -

# Label namespaces for Network Policies
kubectl label namespace ingress-basic name=ingress-basic --overwrite
kubectl label namespace monitoring name=monitoring --overwrite

# 7. Add and install the NGINX Ingress Controller via Helm
echo "Installing NGINX Ingress Controller..."
helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
helm repo update
helm upgrade --install ingress-nginx ingress-nginx/ingress-nginx \
  --namespace ingress-basic \
  --set controller.replicaCount=2 \
  --set controller.nodeSelector."kubernetes\.io/os"=linux \
  --set defaultBackend.nodeSelector."kubernetes\.io/os"=linux

# 8. Add and install the Prometheus and Grafana monitoring stack
echo "Installing Prometheus and Grafana..."
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update
helm upgrade --install prometheus prometheus-community/kube-prometheus-stack \
  --namespace monitoring \
  --set prometheus.prometheusSpec.serviceMonitorSelectorNilUsesHelmValues=false \
  --set prometheus.prometheusSpec.podMonitorSelectorNilUsesHelmValues=false \
  --set prometheus.prometheusSpec.probeSelectorNilUsesHelmValues=false \
  --set prometheus.prometheusSpec.ruleSelectorNilUsesHelmValues=false

# 9. Build the main Spring Boot Docker image
echo "Building Docker image for the main application..."
az acr build --registry $ACR_NAME --image $IMAGE_NAME:latest .

# 10. Update Kubernetes manifests with configuration
echo "Updating Kubernetes manifests with configuration..."
for file in k8s/*.yaml; do
  # Using perl for cross-platform in-place replacement.
  perl -pi -e "s#<ACR_LOGIN_SERVER>#$ACR_LOGIN_SERVER#g" "$file"
  perl -pi -e "s#<APPLICATIONINSIGHTS_CONNECTION_STRING>#$APP_INSIGHTS_CONNECTION_STRING#g" "$file"
done

# 11. Deploy all services and ingress rules to AKS
echo "Deploying all applications and services to AKS..."
# Apply all K8s manifests. kubectl will use the 'namespace' field in each resource.
kubectl apply -f k8s/

echo "======================================================================"
echo " Deployment Complete! Next Steps:"
echo "======================================================================"
echo
echo "1. Get your Ingress Controller's Public IP. It may take a minute."
echo "   Run this command and wait for the 'EXTERNAL-IP' to appear:"
echo "   ------------------------------------------------------------------"
echo "   kubectl get service -n ingress-basic ingress-nginx-controller --watch"
echo "   ------------------------------------------------------------------"
echo
echo "2. Once you have the IP, map it to the hostnames in your local hosts file."
echo "   For macOS/Linux, edit /etc/hosts. For Windows, C:\Windows\System32\drivers\etc\hosts"
echo "   Add these lines (replace <INGRESS_IP> with the actual IP):"
echo "   ------------------------------------------------------------------"
echo "   <INGRESS_IP> app.example.com"
echo "   <INGRESS_IP> api.example.com"
echo "   ------------------------------------------------------------------"
echo
echo "3. Access your different services in the browser:"
echo "   - Main App:      http://app.example.com"
echo "   - Service A (Web): http://api.example.com/hello"
echo "   - Service B (API): http://api.example.com/api"
echo "   - Service C (Web): http://api.example.com/web"
echo "   - Service D (Info):http://api.example.com/info"
echo "   - Service E (Echo):http://api.example.com/echo"
echo
echo "4. Access your Grafana Dashboard for monitoring:"
echo "   Run this command to port-forward Grafana to your local machine:"
echo "   ------------------------------------------------------------------"
echo "   kubectl port-forward -n monitoring service/prometheus-grafana 3000:80"
echo "   ------------------------------------------------------------------"
echo "   Then, open http://localhost:3000 in your browser."
echo "   Login with username 'admin' and password 'prom-operator'."
echo
echo "======================================================================"
