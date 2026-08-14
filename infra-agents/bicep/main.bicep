metadata name = 'main'
metadata description = 'Pure orchestrator for the composed solution.'

// ============================================================================
// main.bicep — Orchestrator
// Description: Pure orchestrator for chat application with RAG over internal KB.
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

@description('Required. Linux FX version for the backend App Service (e.g., DOTNET|8.0).')
param backendLinuxFxVersion string

@description('Required. Linux FX version for the frontend App Service (e.g., NODE|20-lts).')
param frontendLinuxFxVersion string

@description('Required. Linux FX version for the MCP tools App Service (e.g., PYTHON|3.11).')
param mcpToolsLinuxFxVersion string


/* ---------------------------------------------------------------------- */
/* Parameters — Data                                                      */
/* ---------------------------------------------------------------------- */

@description('Optional. Cosmos DB containers configuration. Used for conversation history storage.')
param cosmosContainers array = []

@description('Optional. Storage account blob containers for documents in the primary account.')
param primaryStorageContainers array = []

@description('Optional. Storage account blob containers for documents in the secondary account.')
param secondaryStorageContainers array = []


/* ---------------------------------------------------------------------- */
/* Parameters — Monitoring                                                */
/* ---------------------------------------------------------------------- */

@description('Required. Serialized JSON content of the monitoring workbook definition.')
param workbookSerializedData string

@description('Optional. Lenses (tile groups) to display on the Azure portal dashboard.')
param portalDashboardLenses array = []

@description('Optional. Dashboard metadata (time range, filters, etc.).')
param portalDashboardMetadata object = {}

@description('Optional. Retention period in days for Log Analytics workspace.')
param logAnalyticsRetentionInDays int = 365


/* ---------------------------------------------------------------------- */
/* Parameters — AI                                                        */
/* ---------------------------------------------------------------------- */

@allowed([
  'cs'
])
@description('Required. Name prefix for the AI Services account (e.g., cs for Cognitive Services).')
param aiServicesNamePrefix string

@allowed([
  'OpenAI'
])
@description('Required. Model format for the AI Foundry model deployment.')
param aiModelFormat string

@description('Required. Model name for the AI Foundry deployment (e.g., gpt-4o).')
param aiModelName string

@description('Optional. Model version for the AI Foundry deployment. Empty string means latest.')
param aiModelVersion string = ''

@description('Required. SKU name for the AI Foundry model deployment (e.g., Standard, GlobalStandard).')
param aiModelSkuName string

@minValue(1)
@description('Required. SKU capacity (tokens per minute in thousands) for the AI Foundry model deployment.')
param aiModelSkuCapacity int

@description('Optional. Semantic search tier for AI Search.')
param aiSearchSemanticSearch string = 'free'


/* ---------------------------------------------------------------------- */
/* Parameters — Configuration                                             */
/* ---------------------------------------------------------------------- */

@description('Optional. Key-value pairs to store in Azure App Configuration.')
param appConfigurationKeyValues array = []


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
var deployingUserPrincipalType 'ServicePrincipal' | 'User' = 'User'
var createdBy string = contains(deployerInfo, 'userPrincipalName') ? split(deployerInfo.userPrincipalName, '@')[0] : deployerInfo.objectId

var existingTags object = resourceGroup().tags ?? {}
var resourceTags object = union(existingTags, tags, {
  TemplateName: 'Chat RAG Application'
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
    retentionInDays: logAnalyticsRetentionInDays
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
    lenses: portalDashboardLenses
    metadata: portalDashboardMetadata
  }
  scope: resourceGroup(resourceGroup().name)
}

module workbook './modules/monitoring/workbook.bicep' = {
  params: {
    solutionName: solutionSuffix
    location: location
    tags: resourceTags
    serializedData: workbookSerializedData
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
/* Module: Compute                                                        */
/* ---------------------------------------------------------------------- */

module app_service_plan './modules/compute/app-service-plan.bicep' = {
  params: {
    solutionName: solutionSuffix
    location: location
    tags: resourceTags
  }
  scope: resourceGroup(resourceGroup().name)
}

module backend_app_service './modules/compute/app-service.bicep' = {
  params: {
    solutionName: '${solutionSuffix}-backend'
    location: location
    tags: resourceTags
    serverFarmResourceId: app_service_plan.outputs.resourceId
    linuxFxVersion: backendLinuxFxVersion
    appSettings: {
      APPINSIGHTS_CONNECTION_STRING: app_insights.outputs.connectionString
      COSMOS_DB_ENDPOINT: cosmos_db.outputs.endpoint
      COSMOS_DB_DATABASE_NAME: cosmos_db.outputs.databaseName
      COSMOS_DB_CONTAINER_NAME: cosmos_db.outputs.containerName
      AI_SEARCH_ENDPOINT: ai_search.outputs.endpoint
      AI_SERVICES_ENDPOINT: ai_services.outputs.endpoint
      AI_FOUNDRY_PROJECT_ENDPOINT: ai_foundry_project.outputs.projectEndpoint
      APP_CONFIGURATION_ENDPOINT: app_configuration.outputs.endpoint
      DOCUMENTS_PRIMARY_BLOB_ENDPOINT: storage_account_primary.outputs.blobEndpoint
      DOCUMENTS_SECONDARY_BLOB_ENDPOINT: storage_account_secondary.outputs.blobEndpoint
    }
  }
  scope: resourceGroup(resourceGroup().name)
}

module frontend_app_service './modules/compute/app-service.bicep' = {
  params: {
    solutionName: '${solutionSuffix}-frontend'
    location: location
    tags: resourceTags
    serverFarmResourceId: app_service_plan.outputs.resourceId
    linuxFxVersion: frontendLinuxFxVersion
    appSettings: {
      APPINSIGHTS_CONNECTION_STRING: app_insights.outputs.connectionString
      BACKEND_API_URL: backend_app_service.outputs.appUrl
    }
    webSocketsEnabled: true
  }
  scope: resourceGroup(resourceGroup().name)
}

module mcp_tools_app_service './modules/compute/app-service.bicep' = {
  params: {
    solutionName: '${solutionSuffix}-mcp'
    location: location
    tags: resourceTags
    serverFarmResourceId: app_service_plan.outputs.resourceId
    linuxFxVersion: mcpToolsLinuxFxVersion
    appSettings: {
      APPINSIGHTS_CONNECTION_STRING: app_insights.outputs.connectionString
      AI_FOUNDRY_PROJECT_ENDPOINT: ai_foundry_project.outputs.projectEndpoint
    }
  }
  scope: resourceGroup(resourceGroup().name)
}


/* ---------------------------------------------------------------------- */
/* Module: Data                                                           */
/* ---------------------------------------------------------------------- */

module storage_account_primary './modules/data/storage-account.bicep' = {
  params: {
    solutionName: '${solutionSuffix}pri'
    location: location
    tags: resourceTags
    containers: primaryStorageContainers
  }
  scope: resourceGroup(resourceGroup().name)
}

module storage_account_secondary './modules/data/storage-account.bicep' = {
  params: {
    solutionName: '${solutionSuffix}sec'
    location: location
    tags: resourceTags
    containers: secondaryStorageContainers
  }
  scope: resourceGroup(resourceGroup().name)
}

module cosmos_db './modules/data/cosmos-db-nosql.bicep' = {
  params: {
    solutionName: solutionSuffix
    location: location
    tags: resourceTags
    containers: cosmosContainers
  }
  scope: resourceGroup(resourceGroup().name)
}

module app_configuration './modules/data/app-configuration.bicep' = {
  params: {
    solutionName: solutionSuffix
    location: location
    tags: resourceTags
    keyValues: appConfigurationKeyValues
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
    semanticSearch: aiSearchSemanticSearch
  }
  scope: resourceGroup(resourceGroup().name)
}

module ai_services './modules/ai/ai-services.bicep' = {
  params: {
    solutionName: solutionSuffix
    namePrefix: aiServicesNamePrefix
    kind: 'OpenAI'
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

module ai_foundry_connection_search './modules/ai/ai-foundry-connection.bicep' = {
  params: {
    aiServicesAccountName: ai_services.outputs.name
    projectName: ai_foundry_project.outputs.projectName
    solutionName: solutionSuffix
    category: 'CognitiveSearch'
    target: ai_search.outputs.resourceId
    authType: 'AAD'
    isDefault: true
    metadata: {}
  }
  scope: resourceGroup(resourceGroup().name)
}

module ai_foundry_connection_appinsights './modules/ai/ai-foundry-connection.bicep' = {
  params: {
    aiServicesAccountName: ai_services.outputs.name
    projectName: ai_foundry_project.outputs.projectName
    solutionName: solutionSuffix
    category: 'AppInsights'
    target: app_insights.outputs.resourceId
    authType: 'AAD'
    metadata: {}
  }
  scope: resourceGroup(resourceGroup().name)
}

module ai_foundry_model_deployment './modules/ai/ai-foundry-model-deployment.bicep' = {
  params: {
    aiServicesAccountName: ai_services.outputs.name
    deploymentName: '${solutionSuffix}-chat-model'
    modelFormat: aiModelFormat
    modelName: aiModelName
    modelVersion: aiModelVersion
    skuName: aiModelSkuName
    skuCapacity: aiModelSkuCapacity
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

module managed_identity_backend './modules/identity/managed-identity.bicep' = {
  params: {
    solutionName: '${solutionSuffix}-backend'
    location: location
    tags: resourceTags
  }
  scope: resourceGroup(resourceGroup().name)
}

module managed_identity_frontend './modules/identity/managed-identity.bicep' = {
  params: {
    solutionName: '${solutionSuffix}-frontend'
    location: location
    tags: resourceTags
  }
  scope: resourceGroup(resourceGroup().name)
}

module managed_identity_mcp './modules/identity/managed-identity.bicep' = {
  params: {
    solutionName: '${solutionSuffix}-mcp'
    location: location
    tags: resourceTags
  }
  scope: resourceGroup(resourceGroup().name)
}

module role_assignments './modules/identity/role-assignments.bicep' = {
  params: {
    solutionName: solutionSuffix
    useExistingAIProject: false
    aiProjectPrincipalId: ai_foundry_project.outputs.projectIdentityPrincipalId
    aiSearchPrincipalId: ai_search.outputs.identityPrincipalId
    backendAppServicePrincipalId: backend_app_service.outputs.identityPrincipalId
    frontendAppServicePrincipalId: frontend_app_service.outputs.identityPrincipalId
    deployerPrincipalId: deployingUserPrincipalId
    deployerPrincipalType: deployingUserPrincipalType
    aiFoundryResourceId: ai_foundry_project.outputs.resourceId
    aiSearchResourceId: ai_search.outputs.resourceId
    storageAccountResourceId: storage_account_primary.outputs.resourceId
    cosmosDbAccountName: cosmos_db.outputs.name
  }
  scope: resourceGroup(resourceGroup().name)
}


/* ---------------------------------------------------------------------- */
/* Outputs                                                               */
/* ---------------------------------------------------------------------- */

@description('The resource ID of the Log Analytics workspace.')
output LOG_ANALYTICS_WORKSPACE_RESOURCE_ID string = log_analytics.outputs.resourceId

@description('The resource ID of the Application Insights resource.')
output APP_INSIGHTS_RESOURCE_ID string = app_insights.outputs.resourceId

@description('The connection string of the Application Insights resource.')
output APP_INSIGHTS_CONNECTION_STRING string = app_insights.outputs.connectionString

@description('The resource ID of the virtual network.')
output VNET_RESOURCE_ID string = landing_zone.outputs.virtualNetworkResourceId

@description('The resource ID of the private endpoint subnet.')
output PRIVATE_ENDPOINT_SUBNET_RESOURCE_ID string = landing_zone.outputs.privateEndpointSubnetResourceId

@description('The resource ID of the Key Vault created for the landing zone.')
output LANDING_ZONE_KEY_VAULT_RESOURCE_ID string = landing_zone.outputs.keyVaultResourceId

@description('The URI of the Key Vault.')
output KEY_VAULT_URI string = key_vault.outputs.uri

@description('The resource ID of the App Service Plan.')
output APP_SERVICE_PLAN_RESOURCE_ID string = app_service_plan.outputs.resourceId

@description('The URL of the backend App Service.')
output BACKEND_APP_SERVICE_URL string = backend_app_service.outputs.appUrl

@description('The URL of the frontend App Service.')
output FRONTEND_APP_SERVICE_URL string = frontend_app_service.outputs.appUrl

@description('The URL of the MCP tools App Service.')
output MCP_TOOLS_APP_SERVICE_URL string = mcp_tools_app_service.outputs.appUrl

@description('The blob endpoint of the primary storage account for documents.')
output PRIMARY_STORAGE_BLOB_ENDPOINT string = storage_account_primary.outputs.blobEndpoint

@description('The blob endpoint of the secondary storage account for documents.')
output SECONDARY_STORAGE_BLOB_ENDPOINT string = storage_account_secondary.outputs.blobEndpoint

@description('The endpoint URL of the AI Search service.')
output AI_SEARCH_ENDPOINT string = ai_search.outputs.endpoint

@description('The endpoint URL of the AI Services account.')
output AI_SERVICES_ENDPOINT string = ai_services.outputs.endpoint

@description('The endpoint URL of the AI Foundry project.')
output AI_FOUNDRY_PROJECT_ENDPOINT string = ai_foundry_project.outputs.projectEndpoint

@description('The resource ID of the Cosmos DB account.')
output COSMOS_DB_RESOURCE_ID string = cosmos_db.outputs.resourceId

@description('The endpoint URL of the Cosmos DB account.')
output COSMOS_DB_ENDPOINT string = cosmos_db.outputs.endpoint

@description('The name of the Cosmos DB database used for conversation history.')
output COSMOS_DB_DATABASE_NAME string = cosmos_db.outputs.databaseName

@description('The name of the Cosmos DB container used for conversation history.')
output COSMOS_DB_CONTAINER_NAME string = cosmos_db.outputs.containerName

@description('The endpoint URL of the App Configuration store.')
output APP_CONFIGURATION_ENDPOINT string = app_configuration.outputs.endpoint

@description('The resource ID of the Azure portal dashboard.')
output PORTAL_DASHBOARD_RESOURCE_ID string = portal_dashboard.outputs.resourceId

@description('The resource ID of the monitoring workbook.')
output WORKBOOK_RESOURCE_ID string = workbook.outputs.resourceId
