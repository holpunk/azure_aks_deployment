#!/bin/bash

# Exit immediately if a command exits with a non-zero status
set -e

IMAGE_NAME="spring-boot-app"

echo "========================================="
echo "  Deploying Spring Boot App to Azure AKS "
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

# 4. Get AKS credentials to use with kubectl
echo "Getting AKS Credentials..."
az aks get-credentials --resource-group $RESOURCE_GROUP --name $CLUSTER_NAME --overwrite-existing

# 5. Build the Docker image using ACR Tasks (no local Docker daemon required)
echo "Building Docker image..."
az acr build --registry $ACR_NAME --image $IMAGE_NAME:latest .

# 6. Update the deployment manifest with the newly created ACR login server
echo "Updating Kubernetes deployment manifest with the correct ACR repository..."
# Using perl for cross-platform in-place replacement
perl -pi -e "s#<ACR_LOGIN_SERVER>#$ACR_LOGIN_SERVER#g" k8s/deployment.yaml

# 7. Deploy to AKS
echo "Deploying to AKS..."
kubectl apply -f k8s/deployment.yaml
kubectl apply -f k8s/service.yaml

echo "========================================="
echo "Deployment initiated successfully!"
echo "Run the following command to get your application's Public IP:"
echo "kubectl get service spring-boot-app-service --watch"
echo "========================================="
