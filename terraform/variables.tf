variable "resource_group_name" {
  type        = string
  description = "The name of the resource group"
  default     = "spring-boot-aks-rg"
}

variable "location" {
  type        = string
  description = "The Azure region to deploy resources"
  default     = "East US"
}

variable "cluster_name" {
  type        = string
  description = "The name of the AKS cluster"
  default     = "springboot-aks-cluster"
}

variable "acr_name" {
  type        = string
  description = "The name of the Azure Container Registry (must be globally unique, alphanumeric only)"
  default     = "springbootacrunique123" 
}
