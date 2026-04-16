# Azure AKS Deployment for a Multi-Service Spring Boot Application

This project provides a complete, production-ready setup to deploy a multi-service application to Azure Kubernetes Service (AKS). It uses Terraform for infrastructure provisioning, Helm for package management, and a full monitoring stack with Prometheus and Grafana.

## Architecture

This project provisions and configures the following components:

- **Azure Kubernetes Service (AKS)**: A managed Kubernetes cluster where the application services will run.
- **Azure Container Registry (ACR)**: A private Docker registry to store the application images.
- **Azure Log Analytics Workspace**: Centralized logging and monitoring for the AKS cluster.
- **Azure Application Insights**: Application Performance Management (APM) for the Spring Boot application, providing distributed tracing and deep telemetry.
- **NGINX Ingress Controller**: A robust Ingress controller to manage all external traffic and route it to the appropriate services based on hostname and path.
- **Prometheus & Grafana**: A complete monitoring stack to scrape metrics from the cluster and applications, and visualize them in comprehensive dashboards.

The application layer consists of:
- A main **Spring Boot application**.
- Five additional microservices (`service-a` through `service-e`) running different public images to demonstrate routing.

## Prerequisites

Before you begin, ensure you have the following tools installed and configured:

- **Azure CLI**: [Installation Guide](https://docs.microsoft.com/en-us/cli/azure/install-azure-cli)
- **Terraform**: [Installation Guide](https://learn.hashicorp.com/tutorials/terraform/install-cli)
- **Helm**: The deployment script will install Helm automatically if it's not found.
- **kubectl**: [Installation Guide](https://kubernetes.io/docs/tasks/tools/install-kubectl/)
- An active **Azure Subscription**.

## How to Deploy

The entire deployment process is automated with a single script.

1.  **Clone the repository**:
    ```sh
    git clone <your-repo-url>
    cd azure_aks_deployment
    ```

2.  **Log in to Azure**:
    Ensure you are logged into the correct Azure account.
    ```sh
    az login
    az account set --subscription "<Your-Subscription-ID>"
    ```

3.  **Run the deployment script**:
    This script will handle everything from provisioning the infrastructure with Terraform to deploying the applications.
    ```sh
    chmod +x deploy-to-aks.sh
    ./deploy-to-aks.sh
    ```

The script will perform the following steps:
- Initialize and apply the Terraform configuration to create the AKS cluster, ACR, and Log Analytics Workspace.
- Install the NGINX Ingress Controller and the Prometheus/Grafana monitoring stack using Helm.
- Build the main Spring Boot application's Docker image and push it to ACR.
- Deploy all application services, Ingress rules, and the ServiceMonitor to the AKS cluster.

## Accessing the Services

Once the deployment is complete, follow these steps to access your applications:

1.  **Get the Ingress Controller's Public IP**:
    Run the command provided in the script's output and wait for the `EXTERNAL-IP` to be assigned.
    ```sh
    kubectl get service -n ingress-basic ingress-nginx-controller --watch
    ```

2.  **Update Your Local Hosts File**:
    To use the host-based routing, you need to map the Ingress IP to the example domains. Edit your local hosts file (`/etc/hosts` on macOS/Linux or `C:\Windows\System32\drivers\etc\hosts` on Windows) and add the following lines, replacing `<INGRESS_IP>` with the actual IP from the previous step:
    ```
    <INGRESS_IP> app.example.com
    <INGRESS_IP> api.example.com
    ```

3.  **Access the Endpoints**:
    You can now access the different services in your browser:
    - **Main App**: `http://app.example.com`
    - **Service A (Web)**: `http://api.example.com/hello`
    - **Service B (API)**: `http://api.example.com/api`
    - **Service C (Web)**: `http://api.example.com/web`
    - **Service D (Info)**: `http://api.example.com/info`
    - **Service E (Echo)**: `http://api.example.com/echo`

## Accessing the Monitoring Dashboard

The monitoring stack includes a Grafana instance with pre-configured dashboards.

1.  **Port-Forward to Grafana**:
    Run the following command to make the Grafana service accessible on your local machine:
    ```sh
    kubectl port-forward -n monitoring service/prometheus-grafana 3000:80
    ```

2.  **Open Grafana**:
    - Navigate to `http://localhost:3000` in your browser.
    - Log in with the username `admin` and the password `prom-operator`.

You can now explore the pre-built dashboards for cluster and application monitoring.
