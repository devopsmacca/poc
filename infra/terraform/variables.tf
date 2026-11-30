variable "app_name" {
  description = "Short application name used in resource names (lowercase letters, numbers, hyphens)."
  type        = string
}

variable "environment" {
  description = "Environment name: dev, test or prod."
  type        = string
}

variable "location" {
  description = "Azure region, e.g. centralindia or eastus."
  type        = string
}

variable "acr_name" {
  description = "Container registry name. Must be globally unique, 5-50 lowercase letters and numbers only."
  type        = string
}

variable "acr_sku" {
  description = "ACR tier: Basic, Standard or Premium (Premium is needed for private endpoints)."
  type        = string
  default     = "Basic"
}

variable "placeholder_image" {
  description = "Image used only when the Container App is first created. The app pipeline replaces it."
  type        = string
  default     = "mcr.microsoft.com/k8se/quickstart:latest"
}

variable "target_port" {
  description = "Port the container listens on. The placeholder image and the sample app both use 80."
  type        = number
  default     = 80
}

variable "cpu" {
  description = "vCPU per replica (0.25, 0.5, 0.75, 1, ...)."
  type        = number
  default     = 0.25
}

variable "memory" {
  description = "Memory per replica; must match the CPU ratio (0.25 -> 0.5Gi, 0.5 -> 1Gi, 1 -> 2Gi)."
  type        = string
  default     = "0.5Gi"
}

variable "min_replicas" {
  description = "Minimum replicas. 0 lets the app scale to zero when idle (cold start on first request)."
  type        = number
  default     = 0
}

variable "max_replicas" {
  description = "Maximum replicas."
  type        = number
  default     = 3
}

variable "tags" {
  description = "Tags added to every resource."
  type        = map(string)
  default     = {}
}
