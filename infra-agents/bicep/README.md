# Generated Infrastructure Composition

I want to build a chat application where users can ask questions about our internal knowledge base and get grounded answers with citations. It should have a separate frontend web app and a backend API, and the backend agent needs to call external tools via MCP for some lookups. I need 2 storage accounts for documents and an AI Search index for retrieval.

This project was composed automatically by `infra_composer_agent` from the natural-language request
above, by reusing existing, previously-reviewed AVM Bicep modules instead of generating infrastructure
from scratch.

<br/>

<div align="center">

[**SOLUTION OVERVIEW**](#solution-overview) | [**QUICK DEPLOY**](#quick-deploy) | [**RESOURCES INCLUDED**](#resources-included)

</div>

<br/>

## Solution overview

### Solution architecture

```mermaid
flowchart LR
  agentic_apps_infra_bicep_modules_monitoring_log_analytics_bicep["Log Analytics"]
  agentic_apps_infra_bicep_modules_networking_landing_zone_bicep["Landing Zone"]
  agentic_apps_infra_bicep_modules_security_key_vault_bicep["Key Vault"]
  agentic_apps_infra_bicep_modules_identity_managed_identity_bicep["Managed Identity"]
  agentic_apps_infra_bicep_modules_compute_app_service_plan_bicep["App Service Plan"]
  agentic_apps_infra_bicep_modules_compute_app_service_bicep["App Service"]
  agentic_apps_infra_bicep_modules_compute_container_app_environment_bicep["Container App Environment"]
  agentic_apps_infra_bicep_modules_compute_container_app_bicep["Container App"]
  agentic_apps_infra_bicep_modules_data_storage_account_bicep["Storage Account"]
  agentic_apps_infra_bicep_modules_ai_ai_search_bicep["Ai Search"]
  agentic_apps_infra_bicep_modules_ai_ai_search_identity_bicep["Ai Search Identity"]
  agentic_apps_infra_bicep_modules_ai_ai_services_bicep["Ai Services"]
  agentic_apps_infra_bicep_modules_ai_ai_foundry_project_bicep["Ai Foundry Project"]
  agentic_apps_infra_bicep_modules_ai_ai_foundry_model_deployment_bicep["Ai Foundry Model Deployment"]
  agentic_apps_infra_bicep_modules_ai_ai_foundry_connection_bicep["Ai Foundry Connection"]
  agentic_apps_infra_bicep_modules_data_postgresql_flexible_server_bicep["Postgresql Flexible Server"]
  agentic_apps_infra_bicep_modules_monitoring_app_insights_bicep["App Insights"]
  agentic_apps_infra_bicep_modules_monitoring_portal_dashboard_bicep["Portal Dashboard"]
  agentic_apps_infra_bicep_modules_monitoring_workbook_bicep["Workbook"]
  agentic_apps_infra_bicep_modules_identity_role_assignments_bicep["Role Assignments"]
  agentic_apps_infra_bicep_modules_monitoring_log_analytics_bicep --> agentic_apps_infra_bicep_modules_networking_landing_zone_bicep
  agentic_apps_infra_bicep_modules_compute_app_service_plan_bicep --> agentic_apps_infra_bicep_modules_compute_app_service_bicep
  agentic_apps_infra_bicep_modules_monitoring_log_analytics_bicep --> agentic_apps_infra_bicep_modules_compute_container_app_environment_bicep
  agentic_apps_infra_bicep_modules_compute_container_app_environment_bicep --> agentic_apps_infra_bicep_modules_compute_container_app_bicep
  agentic_apps_infra_bicep_modules_monitoring_log_analytics_bicep --> agentic_apps_infra_bicep_modules_monitoring_app_insights_bicep
```

### Key features

<details open>
<summary>Click to learn more about the key features this composition enables</summary>

- Composed automatically from existing, previously-reviewed AVM Bicep modules -- no infrastructure was generated from scratch.
- Dependencies (managed identity, monitoring, networking, etc.) are detected from each module's required parameters and included automatically -- nothing is left dangling.
- RBAC role assignments are included so managed identities get least-privilege access to the resources they call, instead of relying on keys/connection strings.
- A managed identity is provisioned and threaded through every dependent module.
- Centralized monitoring via Log Analytics and Application Insights.
- Secrets/certificates are backed by Key Vault rather than being embedded in code.

</details>

### Additional resources

- [Azure Bicep documentation](https://learn.microsoft.com/azure/azure-resource-manager/bicep/)
- [Azure Verified Modules (AVM)](https://aka.ms/avm)

<br/>

## Quick deploy

Follow the step-by-step instructions in the [Deployment Guide](docs/DeploymentGuide.md), or run:

```bash
az login
az account set --subscription <subscription-id>
az group create --name <resource-group-name> --location <azure-region>
az deployment group create \
  --resource-group <resource-group-name> \
  --template-file main.bicep \
  --parameters solutionName=<your-solution-name> location=<azure-region>
```

### Prerequisites and costs

| Required permission/role | Scope | Purpose |
|---|---|---|
| Contributor | Subscription or resource group | Create and manage Azure resources |
| User Access Administrator | Subscription or resource group | Assign RBAC roles to managed identities |
| Azure CLI (`az`) 2.60+ | Local/CI environment | Deploy with `az deployment group create` |
| Bicep CLI 0.33.0+ | Local/CI environment | Compile/validate the generated templates |

Pricing varies per region/usage -- use the
[Azure pricing calculator](https://azure.microsoft.com/pricing/calculator) to estimate cost for the
specific resources listed below before deploying.

<br/>

## Resources included

| Resource | Category | Count | Included because |
|---|---|---|---|
| Log Analytics | monitoring | 1 | Explicitly requested |
| Landing Zone | networking | 1 | Explicitly requested |
| Key Vault | security | 1 | Explicitly requested |
| Managed Identity | identity | 3 | Explicitly requested |
| App Service Plan | compute | 1 | Explicitly requested |
| App Service | compute | 2 | Explicitly requested |
| Container App Environment | compute | 1 | Explicitly requested |
| Container App | compute | 1 | Explicitly requested |
| Storage Account | data | 2 | Explicitly requested |
| Ai Search | ai | 1 | Explicitly requested |
| Ai Search Identity | ai | 1 | Explicitly requested |
| Ai Services | ai | 1 | Explicitly requested |
| Ai Foundry Project | ai | 1 | Explicitly requested |
| Ai Foundry Model Deployment | ai | 1 | Explicitly requested |
| Ai Foundry Connection | ai | 2 | Explicitly requested |
| Postgresql Flexible Server | data | 1 | Explicitly requested |
| App Insights | monitoring | 1 | Explicitly requested |
| Portal Dashboard | monitoring | 1 | Explicitly requested |
| Workbook | monitoring | 1 | Explicitly requested |
| Role Assignments | identity | 1 | Explicitly requested |
