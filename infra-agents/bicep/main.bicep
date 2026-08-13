metadata name = 'main'
metadata description = 'Pure orchestrator for the composed solution.' 

// ============================================================================
// main.bicep — Orchestrator
// Description: Pure orchestrator for chat application with grounded answers.
//              All resource names are derived from params — no hardcoded names.
//              This file only calls modules; no inline resource definitions.
// ============================================================================

targetScope = 'resourceGroup'

/* ---------------------------------------------------------------------- */
/* Parameters — Core                                                      */
/* ---------------------------------------------------------------------- */

@minLength(3)
@maxLength(20)
@description('Optional. A unique application/solution name for all resources in this deployment.')
param solutionName string = 'chatapp'

@maxLength(5)
@description('Optional. A unique text suffix appended to resource names for uniqueness.')
param solutionUniqueText string = substring(uniqueString(subscription().id, resourceGroup().name, solutionName), 0, 5)

@description('Optional. Primary Azure region for resource deployment. Defaults to resource group location.')
param location string = resourceGroup().location

@description('Optional. Tags to apply to all resources.')
param tags object = {}

/* ---------------------------------------------------------------------- */
/* Parameters — Compute                                                   */
/* ---------------------------------------------------------------------- */

@description('Required. Linux FX version for the backend App Service (e.g., DOTNETCORE|8.0).')
param backendLinuxFxVersion string

@description('Required. Linux FX version for the frontend App Service (e.g., NODE|18-lts).')
param frontendLinuxFxVersion string

@description('Required. Container definitions for the backend Container App.')
param backendContainerDefinitions array

/* ---------------------------------------------------------------------- */
/* Parameters — Data                                                      */
/* ---------------------------------------------------------------------- */

@description('Required. Blob containers configuration for the primary documents storage account.')
param documentsStorageContainers array

@description('Required. Blob containers configuration for the secondary documents storage account.')
param secondaryDocumentsStorageContainers array

@description('Required. Azure AD administrators for the PostgreSQL Flexible Server.')
param postgresAdministrators array

/* ---------------------------------------------------------------------- */
/* Parameters — Monitoring                                                */
/* ---------------------------------------------------------------------- */

@description('Required. Serialized JSON content of the monitoring workbook definition.')
param monitoringWorkbookSerializedData string

/* ---------------------------------------------------------------------- */
/* Parameters — AI                                                        */
/* ---------------------------------------------------------------------- */

@description('Required. Name prefix for the AI Services account used with AI Foundry.')
param aiServicesNamePrefix string

@description('Required. Kind for the AI Services account (e.g., CognitiveServices).')
param aiServicesKind string

@description('Required. Model name for the AI Foundry deployment (e.g., gpt-4o).')
param aiFoundryModelName string

@description('Required. SKU name for the AI Foundry model deployment (e.g., GlobalStandard).')
param aiFoundryModelSkuName string

@description('Required. SKU capacity for the AI Foundry model deployment (tokens per minute in thousands).')
param aiFoundryModelSkuCapacity int

/* ---------------------------------------------------------------------- */
/* Variables                                                              */
/* ---------------------------------------------------------------------- */

var solutionSuffix string = toLower(trim(replace(
  replace(
    replace(replace(replace(replace('${solutionName}${solutionUniqueText}', '-', ''), '_', ''), '.', ''), '/', ''),
    ' ',
    ''
  ),
  '*',
  ''
)))

var deployerInfo object = deployer()
var deployingUserPrincipalId string = deployerInfo.objectId
var createdBy string = contains(deployerInfo, 'userPrincipalName') ? split(deployerInfo.userPrincipalName, '@')[0] : deployerInfo.objectId

var deployingUserPrincipalType 'ServicePrincipal' | 'User' = 'User'

var existingTags object = resourceGroup().tags ?? {}
var resourceTags object = union(existingTags, tags, {
  TemplateName: 'Chat Knowledge Base Application'
  CreatedBy: createdBy
  DeploymentName: deployment().name
  Type: 'Non-WAF'
})

/* ---------------------------------------------------------------------- */
/* Resource Group Tags                                                    */
/* ---------------------------------------------------------------------- */

resource resourceGroupTags 'Microsoft.Resources/tags@2024-11-01' = {
  name: 'default'
  properties: {
    tags: resourceTags
  }
}

/* ---------------------------------------------------------------------- */
/* Module: Monitoring                                                     */
/* ---------------------------------------------------------------------- */

module log_analytics './modules/monitoring/log-analytics.bicep' = {
  params: {
    solutionName: solutionSuffix
    location: location
    tags: resourceTags
  }
  scope: resourceGroup(resourceGroup().name)
}

module app_insights './modules/monitoring/app-insights.bicep' = {
  params: {
    solutionName: solutionSuffix
    location: location
    tags: resourceTags
    workspaceResourceId: log_analytics.outputs.resourceId
  }
  scope: resourceGroup(resourceGroup().name)
}

module portal_dashboard './modules/monitoring/portal-dashboard.bicep' = {
  params: {
    solutionName: solutionSuffix
    location: location
    tags: resourceTags
  }
  scope: resourceGroup(resourceGroup().name)
}

module workbook './modules/monitoring/workbook.bicep' = {
  params: {
    solutionName: solutionSuffix
    location: location
    tags: resourceTags
    serializedData: monitoringWorkbookSerializedData
    sourceId: log_analytics.outputs.resourceId
  }
  scope: resourceGroup(resourceGroup().name)
}

/* ---------------------------------------------------------------------- */
/* Module: Networking                                                     */
/* ---------------------------------------------------------------------- */

module landing_zone './modules/networking/landing-zone.bicep' = {
  params: {
    solutionName: solutionSuffix
    location: location
    logAnalyticsWorkspaceResourceId: log_analytics.outputs.resourceId
    tags: resourceTags
  }
  scope: resourceGroup(resourceGroup().name)
}

/* ---------------------------------------------------------------------- */
/* Module: Security                                                       */
/* ---------------------------------------------------------------------- */

module key_vault './modules/security/key-vault.bicep' = {
  params: {
    solutionName: solutionSuffix
    location: location
    tags: resourceTags
  }
  scope: resourceGroup(resourceGroup().name)
}

/* ---------------------------------------------------------------------- */
/* Module: Identity                                                       */
/* ---------------------------------------------------------------------- */

module mi_backend './modules/identity/managed-identity.bicep' = {
  params: {
    solutionName: solutionSuffix
    location: location
    tags: resourceTags
  }
  scope: resourceGroup(resourceGroup().name)
}

module mi_frontend './modules/identity/managed-identity.bicep' = {
  params: {
    solutionName: solutionSuffix
    location: location
    tags: resourceTags
  }
  scope: resourceGroup(resourceGroup().name)
}

module mi_agents './modules/identity/managed-identity.bicep' = {
  params: {
    solutionName: solutionSuffix
    location: location
    tags: resourceTags
  }
  scope: resourceGroup(resourceGroup().name)
}

/* ---------------------------------------------------------------------- */
/* Module: Compute — App Service                                          */
/* ---------------------------------------------------------------------- */

module app_service_plan './modules/compute/app-service-plan.bicep' = {
  params: {
    solutionName: solutionSuffix
    location: location
    tags: resourceTags
  }
  scope: resourceGroup(resourceGroup().name)
}

module app_service_backend './modules/compute/app-service.bicep' = {
  params: {
    solutionName: '${solutionSuffix}-api'
    location: location
    tags: resourceTags
    serverFarmResourceId: app_service_plan.outputs.resourceId
    linuxFxVersion: backendLinuxFxVersion
    appSettings: {
      APPINSIGHTS_CONNECTION_STRING: app_insights.outputs.connectionString
      APPLICATIONINSIGHTS_CONNECTION_STRING: app_insights.outputs.connectionString
      DOCUMENTS_STORAGE_ACCOUNT_NAME: storage_documents.outputs.name
      DOCUMENTS_STORAGE_BLOB_ENDPOINT: storage_documents.outputs.blobEndpoint
      SECONDARY_DOCUMENTS_STORAGE_ACCOUNT_NAME: storage_documents_secondary.outputs.name
      SECONDARY_DOCUMENTS_STORAGE_BLOB_ENDPOINT: storage_documents_secondary.outputs.blobEndpoint
      AI_SEARCH_ENDPOINT: ai_search.outputs.endpoint
      AI_SEARCH_NAME: ai_search.outputs.name
      AI_FOUNDRY_PROJECT_ENDPOINT: ai_foundry_project.outputs.projectEndpoint
      AI_FOUNDRY_PROJECT_NAME: ai_foundry_project.outputs.projectName
      POSTGRES_SERVER_FQDN: postgres_server.outputs.serverFqdn
    }
    identity: {
      type: 'SystemAssigned'
    }
  }
  scope: resourceGroup(resourceGroup().name)
}

module app_service_frontend './modules/compute/app-service.bicep' = {
  params: {
    solutionName: '${solutionSuffix}-web'
    location: location
    tags: resourceTags
    serverFarmResourceId: app_service_plan.outputs.resourceId
    linuxFxVersion: frontendLinuxFxVersion
    appSettings: {
      APPINSIGHTS_CONNECTION_STRING: app_insights.outputs.connectionString
      APPLICATIONINSIGHTS_CONNECTION_STRING: app_insights.outputs.connectionString
      BACKEND_API_URL: app_service_backend.outputs.appUrl
    }
    webSocketsEnabled: true
    identity: {
      type: 'SystemAssigned'
    }
  }
  scope: resourceGroup(resourceGroup().name)
}

/* ---------------------------------------------------------------------- */
/* Module: Compute — Container Apps                                       */
/* ---------------------------------------------------------------------- */

module container_app_environment './modules/compute/container-app-environment.bicep' = {
  params: {
    solutionName: solutionSuffix
    location: location
    tags: resourceTags
    logAnalyticsWorkspaceResourceId: log_analytics.outputs.resourceId
  }
  scope: resourceGroup(resourceGroup().name)
}

module container_app_backend_agents './modules/compute/container-app.bicep' = {
  params: {
    name: 'agents-${solutionSuffix}'
    location: location
    tags: resourceTags
    environmentResourceId: container_app_environment.outputs.resourceId
    containers: backendContainerDefinitions
    ingressExternal: true
    ingressTargetPort: 80
  }
  scope: resourceGroup(resourceGroup().name)
}

/* ---------------------------------------------------------------------- */
/* Module: Data                                                           */
/* ---------------------------------------------------------------------- */

module storage_documents './modules/data/storage-account.bicep' = {
  params: {
    solutionName: '${solutionSuffix}docs'
    location: location
    tags: resourceTags
    containers: documentsStorageContainers
  }
  scope: resourceGroup(resourceGroup().name)
}

module storage_documents_secondary './modules/data/storage-account.bicep' = {
  params: {
    solutionName: '${solutionSuffix}docs2'
    location: location
    tags: resourceTags
    containers: secondaryDocumentsStorageContainers
  }
  scope: resourceGroup(resourceGroup().name)
}

module postgres_server './modules/data/postgresql-flexible-server.bicep' = {
  params: {
    solutionName: solutionSuffix
    location: location
    tags: resourceTags
    administrators: postgresAdministrators
    databases: [
      {
        name: 'chatdb'
      }
    ]
  }
  scope: resourceGroup(resourceGroup().name)
}

/* ---------------------------------------------------------------------- */
/* Module: AI                                                             */
/* ---------------------------------------------------------------------- */

module ai_search './modules/ai/ai-search.bicep' = {
  params: {
    solutionName: solutionSuffix
    location: location
    tags: resourceTags
  }
  scope: resourceGroup(resourceGroup().name)
}

module ai_search_identity './modules/ai/ai-search-identity.bicep' = {
  params: {
    name: ai_search.outputs.name
    location: location
    tags: resourceTags
  }
  scope: resourceGroup(resourceGroup().name)
}

module ai_services './modules/ai/ai-services.bicep' = {
  params: {
    solutionName: solutionSuffix
    namePrefix: aiServicesNamePrefix
    kind: aiServicesKind
    location: location
    tags: resourceTags
  }
  scope: resourceGroup(resourceGroup().name)
}

module ai_foundry_project './modules/ai/ai-foundry-project.bicep' = {
  params: {
    solutionName: solutionSuffix
    location: location
    tags: resourceTags
  }
  scope: resourceGroup(resourceGroup().name)
}

module ai_foundry_model './modules/ai/ai-foundry-model-deployment.bicep' = {
  params: {
    aiServicesAccountName: ai_foundry_project.outputs.name
    deploymentName: 'chat-model-${solutionSuffix}'
    modelName: aiFoundryModelName
    skuName: aiFoundryModelSkuName
    skuCapacity: aiFoundryModelSkuCapacity
  }
  scope: resourceGroup(resourceGroup().name)
}

module ai_connection_search './modules/ai/ai-foundry-connection.bicep' = {
  params: {
    aiServicesAccountName: ai_foundry_project.outputs.name
    projectName: ai_foundry_project.outputs.projectName
    solutionName: solutionSuffix
    category: 'CognitiveSearch'
    target: ai_search.outputs.resourceId
    authType: 'AAD'
    isDefault: true
    metadata: {
      description: 'Connection to Azure AI Search for RAG retrieval.'
    }
  }
  scope: resourceGroup(resourceGroup().name)
}

module ai_connection_storage './modules/ai/ai-foundry-connection.bicep' = {
  params: {
    aiServicesAccountName: ai_foundry_project.outputs.name
    projectName: ai_foundry_project.outputs.projectName
    solutionName: solutionSuffix
    category: 'AzureBlob'
    target: storage_documents.outputs.resourceId
    authType: 'AAD'
    metadata: {
      description: 'Connection to primary documents storage for ingestion.'
    }
  }
  scope: resourceGroup(resourceGroup().name)
}

/* ---------------------------------------------------------------------- */
/* Module: Identity — Role Assignments                                    */
/* ---------------------------------------------------------------------- */

module role_assignments './modules/identity/role-assignments.bicep' = {
  params: {
    solutionName: solutionSuffix
    useExistingAIProject: false
    aiProjectPrincipalId: ai_foundry_project.outputs.projectIdentityPrincipalId
    aiSearchPrincipalId: ai_search_identity.outputs.systemAssignedMIPrincipalId
    backendAppServicePrincipalId: app_service_backend.outputs.identityPrincipalId
    frontendAppServicePrincipalId: app_service_frontend.outputs.identityPrincipalId
    deployerPrincipalId: deployingUserPrincipalId
    deployerPrincipalType: deployingUserPrincipalType
    aiFoundryResourceId: ai_foundry_project.outputs.resourceId
    aiSearchResourceId: ai_search.outputs.resourceId
    storageAccountResourceId: storage_documents.outputs.resourceId
  }
  scope: resourceGroup(resourceGroup().name)
}

/* ---------------------------------------------------------------------- */
/* Outputs                                                                */
/* ---------------------------------------------------------------------- */

@description('The default hostname URL of the frontend web App Service.')
output FRONTEND_APP_URL string = app_service_frontend.outputs.appUrl

@description('The default hostname URL of the backend API App Service.')
output BACKEND_APP_URL string = app_service_backend.outputs.appUrl

@description('The FQDN of the backend agents Container App.')
output AGENTS_CONTAINER_APP_FQDN string = container_app_backend_agents.outputs.fqdn

@description('The name of the primary documents storage account.')
output DOCUMENTS_STORAGE_ACCOUNT_NAME string = storage_documents.outputs.name

@description('The name of the secondary documents storage account.')
output SECONDARY_DOCUMENTS_STORAGE_ACCOUNT_NAME string = storage_documents_secondary.outputs.name

@description('The endpoint of the Azure AI Search service.')
output AI_SEARCH_ENDPOINT string = ai_search.outputs.endpoint

@description('The endpoint of the AI Foundry project used for chat orchestration.')
output AI_FOUNDRY_PROJECT_ENDPOINT string = ai_foundry_project.outputs.projectEndpoint

@description('The resource ID of the PostgreSQL Flexible Server.')
output POSTGRES_SERVER_RESOURCE_ID string = postgres_server.outputs.resourceId

@description('The resource ID of the Log Analytics workspace.')
output LOG_ANALYTICS_WORKSPACE_RESOURCE_ID string = log_analytics.outputs.resourceId

@description('The resource ID of the Application Insights instance.')
output APP_INSIGHTS_RESOURCE_ID string = app_insights.outputs.resourceId
