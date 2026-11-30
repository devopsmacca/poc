# Dev environment. Copy this file to test.tfvars / prod.tfvars for the other environments.
app_name    = "helloaca"
environment = "dev"
location    = "centralindia"

# Must be globally unique across Azure: lowercase letters and numbers only.
acr_name = "acrhelloacadev001"

min_replicas = 0
max_replicas = 3

tags = {
  owner = "devops"
}
