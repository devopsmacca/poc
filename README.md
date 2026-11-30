# Azure Container Apps – infra and app pipelines

Two folders, meant to become **two Azure DevOps repos**: the same split as our Function Apps.

| Folder | Owner | Pipeline | What it does |
|---|---|---|---|
| [infra/](infra/) | DevOps team | [infra/azure-pipelines.yml](infra/azure-pipelines.yml) | Terraform plan → approval → apply. Creates the resource group, Log Analytics, ACR, the managed identity, the Container Apps Environment and the Container App (placeholder image). |
| [app/](app/) | Application team | [app/azure-pipelines.yml](app/azure-pipelines.yml) | On the self-hosted Ubuntu agent: docker build → push to ACR → `az containerapp update --image` → smoke test. |

```
Infra pipeline (rarely)                          App pipeline (every commit)
terraform plan → approval → apply                docker build (dotnet publish inside Dockerfile)
        │                                                 │
        ▼                                                 ▼ docker push (AcrPush)
 RG ─ Log Analytics ─ ACR ◄───────────────────────────── ACR  <acr>.azurecr.io/helloaca:<BuildId>
      Managed identity (AcrPull on ACR)                   │
      Container Apps Environment                          ▼ az containerapp update --image ...:<BuildId>
      Container App (placeholder image,           Container App → new revision → pulls from ACR
                     Terraform ignores image)             │       (managed identity)
                                                          ▼
                                                  smoke test https://<fqdn>/health
```

Terraform never changes the running image (`lifecycle { ignore_changes = [image] }`), and the app pipeline never changes the infrastructure.

## Layout

```
infra/
  azure-pipelines.yml                 plan → approval → apply (parameter: dev/test/prod)
  pipelines/templates/terraform-setup.yml   installs pinned Terraform + terraform init
  pipelines/scripts/arm-env.sh        service connection → ARM_* variables (OIDC or secret)
  terraform/                          versions.tf, variables.tf, main.tf, outputs.tf
  terraform/envs/dev.tfvars           per-environment values
app/
  azure-pipelines.yml                 build → push → deploy dev (test/prod stages ready to uncomment)
  pipelines/templates/deploy-containerapp.yml   update image + wait for /health
  Dockerfile                          multi-stage .NET 8 build, listens on port 80
  src/HelloAca/                       minimal .NET 8 sample (/ and /health)
```

## One-time setup

### 1. Terraform state storage (if you don't already have one)
A storage account + blob container for state, e.g. `rg-terraform-state / sttfstate001 / tfstate`.
The infra service connection needs **Storage Blob Data Contributor** on that container (the backend uses Entra ID, not access keys).

### 2. Service connections (Project settings → Service connections → Azure Resource Manager, workload identity federation)

| Name (change in the YAML) | Used by | Rights it needs |
|---|---|---|
| `sc-aca-infra` | infra pipeline | **Contributor** on the subscription or a target scope (Terraform creates no role assignments) |
| `sc-aca-app` | app pipeline | **AcrPush** on the ACR and **Contributor** on the Container App (assign in the portal after the infra apply) |

### Role assignments (manual, in the portal, after the first infra apply)

| Who | Role | Scope |
|---|---|---|
| Managed identity `id-<app>-<env>` (`terraform output app_identity_name`) | **AcrPull** | The ACR |
| `sc-aca-app` service principal | **AcrPush** | The ACR |
| `sc-aca-app` service principal | **Contributor** | The Container App |

Do these before running the app pipeline, or the image push / pull fails.

### 3. Self-hosted Ubuntu agent
- Docker Engine installed, and the agent's user in the `docker` group:
  `sudo usermod -aG docker <agent-user>` then restart the agent service.
- Azure CLI installed (`az`). The `containerapp` extension installs itself on first use.
- `curl`, plus `unzip` or `python3` (to install Terraform the first time).
- Outbound access to `*.azurecr.io`, `mcr.microsoft.com`, `releases.hashicorp.com`, `management.azure.com`.
- Pool name in both YAML files: `SelfHosted-Ubuntu` (change it to yours).

### 4. Environments (Pipelines → Environments)
Created automatically on the first run. Add **Approvals and checks** to:
- `aca-infra-dev` (and `-test`, `-prod`): approval before `terraform apply`.
- `aca-app-test`, `aca-app-prod`: approval before deploying to those environments.

### 5. Values to change
- [infra/terraform/envs/dev.tfvars](infra/terraform/envs/dev.tfvars): `app_name`, `location`, **`acr_name` (must be globally unique)**.
- [infra/azure-pipelines.yml](infra/azure-pipelines.yml): service connection, agent pool, Terraform state storage names.
- [app/azure-pipelines.yml](app/azure-pipelines.yml): service connection, agent pool, `acrName`, resource group and Container App names (they're printed by `terraform output` at the end of the infra apply).

## Run order
1. Run the **infra pipeline** (environment = dev). Approve the apply. The Container App comes up with Microsoft's hello-world placeholder; its URL is in `terraform output container_app_url`.
2. Do the **role assignments** in the portal (see above).
3. Run the **app pipeline**. It builds the sample image, pushes `helloaca:<BuildId>` to ACR, updates the Container App and waits until `/health` reports that build ID.
4. Open the URL: the JSON shows `version` = the build ID and the revision name.

**Rollback:** `az containerapp update -n <app> -g <rg> --image <acr>.azurecr.io/helloaca:<older BuildId>`, or re-run an older app pipeline run's Deploy stage.

## Notes
- **Linux only:** Container Apps runs Linux containers. The real app must be .NET Core / .NET 6+; .NET Framework 4.x needs porting first.
- **Ports:** the placeholder image and the sample listen on **80**, matching `target_port` in Terraform. If the real app listens on 8080 (the .NET 8 non-root default), change `target_port` and the Dockerfile together.
- **Multiple environments:** Terraform creates one ACR per environment. To build once and deploy the same image everywhere, either use one shared ACR (move it to its own Terraform stack), or copy the tag into the next registry during promotion with `az acr import`.
- **Private networking** (later): Premium ACR with a private endpoint in the agent's VNet, and the Container Apps Environment in a VNet (`infrastructure_subnet_id`).
- **ACR cleanup:** add a retention / `acr purge` task so old tags don't pile up.
- **Cost (PoC):** the Container Apps monthly free grant covers a small app with `min_replicas = 0`; ACR Basic is about USD 5 per month. `terraform destroy` removes everything.
