#!/usr/bin/env bash
# Maps the Azure DevOps service connection (AzureCLI@2 with addSpnToEnvironment: true)
# to the ARM_* variables Terraform's azurerm provider and backend read.
# Works for workload identity federation (recommended) and for client-secret connections.
# Source it, don't run it: source pipelines/scripts/arm-env.sh

export ARM_CLIENT_ID="${servicePrincipalId}"
export ARM_TENANT_ID="${tenantId}"
export ARM_SUBSCRIPTION_ID="$(az account show --query id -o tsv)"

if [ -n "${idToken:-}" ]; then
  export ARM_USE_OIDC=true
  export ARM_OIDC_TOKEN="${idToken}"
else
  export ARM_CLIENT_SECRET="${servicePrincipalKey}"
fi
