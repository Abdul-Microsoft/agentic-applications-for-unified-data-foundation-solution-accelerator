metadata name = 'main'
metadata description = 'Pure orchestrator for the composed solution.'

// ============================================================================
// main.bicep — Orchestrator
// Description: Pure orchestrator for chat application over internal knowledge base.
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
param solutionName string = 'chatkb'

@maxLength(5)
@description('Optional. A unique text suffix appended to resource names for uniqueness.')
param solutionUniqueText string = substring(uniqueString(subscription().id, resourceGroup().name, solutionName), 0, 5)

@description('Optional. Primary Azure region for resource deployment. Defaults to resource group location.')
param location string = resourceGroup().location

@description('Optional. Tags to apply to all resources.')
param tags object = {}

/* ---------------------------------------------------------------------- */
/* Parameters — AI                                                        */
/* ---------------------------------------------------------------------- */

@allowed([
  'OpenAI'
  'TextAnalytics'
])
@description('Required. The kind of Cognitive Service to deploy (e.g., OpenAI, TextAnalytics).')
param aiServicesKind string

@description('Required. Name prefix for the AI Services account (e.g., cs for Cognitive Services).')
param aiServicesNamePrefix string

@description('Required. Model name for the chat completion deployment (e.g., gpt-4o).')
param chatModelName string

@description('Required. SKU name for the chat model deployment (e.g., Standard, GlobalStandard).')
param chatModelSkuName string

@minValue(1)
@description('Required. SKU capacity for the chat model deployment (tokens per minute in thousands).')
param chatModelSkuCapacity int

@description('Required. Model name for the embedding deployment (e.g., text-embedding-ada-002).')
param embeddingModelName string

@description('Required. SKU name for the embedding model deployment (e.g., Standard, GlobalStandard).')
param embeddingModelSkuName string

@minValue(1)
@description('Required. SKU capacity for the embedding model deployment (tokens per minute in thousands).')
param embeddingModelSkuCapacity int

/* ---------------------------------------------------------------------- */
/* Parameters — Compute                                                   */
/* ---------------------------------------------------------------------- */

@description('Required. Linux FX version for the backend App Service (e.g., DOTNET|8.0, NODE|18-lts).')
param backendLinuxFxVersion string

@description('Required. Linux FX version for the frontend App Service (e.g., NODE|18-lts).')
param frontendLinuxFxVersion string

/* ---------------------------------------------------------------------- */
/* Parameters — Monitoring                                                */
/* ---------------------------------------------------------------------- */

@description('Required. Serialized JSON content of the monitoring workbook definition.')
param monitoringWorkbookSerializedData string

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
  TemplateName: 'ChatKB Application'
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
    sourceId: app_insights.outputs.resourceId
  }
  scope: resourceGroup(resourceGroup().name)
}

/* ---------------------------------------------------------------------- */
/* Module: Observability                                                  */
/* ---------------------------------------------------------------------- */

module observability './modules/observability.bicep' = {
  params: {
    logAnalyticsWorkspaceName: log_analytics.outputs.name
    applicationInsightsName: app_insights.outputs.name
    location: location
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

module managed_identity_backend './modules/identity/managed-identity.bicep' = {
  params: {
    solutionName: solutionSuffix
    location: location
    tags: resourceTags
  }
  scope: resourceGroup(resourceGroup().name)
}

module managed_identity_frontend './modules/identity/managed-identity.bicep' = {
  params: {
    solutionName: solutionSuffix
    location: location
    tags: resourceTags
  }
  scope: resourceGroup(resourceGroup().name)
}

module managed_identity_agent './modules/identity/managed-identity.bicep' = {
  params: {
    solutionName: solutionSuffix
    location: location
    tags: resourceTags
  }
  scope: resourceGroup(resourceGroup().name)
}

/* ---------------------------------------------------------------------- */
/* Module: Data                                                           */
/* ---------------------------------------------------------------------- */

module storage_account './modules/data/storage-account.bicep' = {
  params: {
    solutionName: solutionSuffix
    location: location
    tags: resourceTags
    enableHierarchicalNamespace: true
  }
  scope: resourceGroup(resourceGroup().name)
}

module cosmos_db './modules/data/cosmos-db-nosql.bicep' = {
  params: {
    solutionName: solutionSuffix
    location: location
    tags: resourceTags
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

var aiFoundryProjectName string = ai_foundry_project.outputs.projectName
var aiServicesAccountName string = ai_services.outputs.name

module ai_foundry_connection_search './modules/ai/ai-foundry-connection.bicep' = {
  params: {
    aiServicesAccountName: aiServicesAccountName
    projectName: aiFoundryProjectName
    solutionName: solutionSuffix
    category: 'CognitiveSearch'
    target: ai_search.outputs.resourceId
    authType: 'AAD'
    isDefault: true
    metadata: {
      endpoint: ai_search.outputs.endpoint
    }
    useWorkspaceManagedIdentity: true
  }
  scope: resourceGroup(resourceGroup().name)
}

module ai_foundry_connection_storage './modules/ai/ai-foundry-connection.bicep' = {
  params: {
    aiServicesAccountName: aiServicesAccountName
    projectName: aiFoundryProjectName
    solutionName: solutionSuffix
    category: 'AzureBlob'
    target: storage_account.outputs.resourceId
    authType: 'AAD'
    metadata: {
      blobEndpoint: storage_account.outputs.blobEndpoint
    }
    useWorkspaceManagedIdentity: true
  }
  scope: resourceGroup(resourceGroup().name)
}

module ai_foundry_model_chat './modules/ai/ai-foundry-model-deployment.bicep' = {
  params: {
    aiServicesAccountName: aiServicesAccountName
    deploymentName: 'chat-${solutionSuffix}'
    modelName: chatModelName
    skuName: chatModelSkuName
    skuCapacity: chatModelSkuCapacity
  }
  scope: resourceGroup(resourceGroup().name)
}

module ai_foundry_model_embedding './modules/ai/ai-foundry-model-deployment.bicep' = {
  params: {
    aiServicesAccountName: aiServicesAccountName
    deploymentName: 'embed-${solutionSuffix}'
    modelName: embeddingModelName
    skuName: embeddingModelSkuName
    skuCapacity: embeddingModelSkuCapacity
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

module app_service_backend './modules/compute/app-service.bicep' = {
  params: {
    solutionName: '${solutionSuffix}-backend'
    location: location
    tags: resourceTags
    serverFarmResourceId: app_service_plan.outputs.resourceId
    linuxFxVersion: backendLinuxFxVersion
    appSettings: {
      APPINSIGHTS_CONNECTION_STRING: app_insights.outputs.connectionString
      APPLICATIONINSIGHTS_CONNECTION_STRING: app_insights.outputs.connectionString
      AI_SEARCH_ENDPOINT: ai_search.outputs.endpoint
      AI_SEARCH_RESOURCE_ID: ai_search.outputs.resourceId
      AI_SERVICES_ENDPOINT: ai_services.outputs.endpoint
      AI_SERVICES_RESOURCE_ID: ai_services.outputs.resourceId
      AI_FOUNDRY_PROJECT_ENDPOINT: ai_foundry_project.outputs.projectEndpoint
      AI_FOUNDRY_PROJECT_RESOURCE_ID: ai_foundry_project.outputs.projectResourceId
      STORAGE_ACCOUNT_BLOB_ENDPOINT: storage_account.outputs.blobEndpoint
      STORAGE_ACCOUNT_RESOURCE_ID: storage_account.outputs.resourceId
      COSMOS_DB_ENDPOINT: cosmos_db.outputs.endpoint
      COSMOS_DB_ACCOUNT_NAME: cosmos_db.outputs.name
      COSMOS_DB_DATABASE_NAME: cosmos_db.outputs.databaseName
      COSMOS_DB_CONTAINER_NAME: cosmos_db.outputs.containerName
      CHAT_MODEL_DEPLOYMENT_NAME: ai_foundry_model_chat.outputs.name
      EMBEDDING_MODEL_DEPLOYMENT_NAME: ai_foundry_model_embedding.outputs.name
      KEY_VAULT_URI: key_vault.outputs.uri
    }
    healthCheckPath: '/health'
    webSocketsEnabled: true
  }
  scope: resourceGroup(resourceGroup().name)
}

module app_service_frontend './modules/compute/app-service.bicep' = {
  params: {
    solutionName: '${solutionSuffix}-frontend'
    location: location
    tags: resourceTags
    serverFarmResourceId: app_service_plan.outputs.resourceId
    linuxFxVersion: frontendLinuxFxVersion
    appSettings: {
      BACKEND_URL: app_service_backend.outputs.appUrl
      APPINSIGHTS_CONNECTION_STRING: app_insights.outputs.connectionString
      APPLICATIONINSIGHTS_CONNECTION_STRING: app_insights.outputs.connectionString
    }
    webSocketsEnabled: true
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
    aiSearchPrincipalId: ai_search.outputs.identityPrincipalId
    backendAppServicePrincipalId: app_service_backend.outputs.identityPrincipalId
    frontendAppServicePrincipalId: app_service_frontend.outputs.identityPrincipalId
    deployerPrincipalId: deployingUserPrincipalId
    deployerPrincipalType: deployingUserPrincipalType
    aiFoundryResourceId: ai_foundry_project.outputs.resourceId
    aiSearchResourceId: ai_search.outputs.resourceId
    storageAccountResourceId: storage_account.outputs.resourceId
    cosmosDbAccountName: cosmos_db.outputs.name
  }
  scope: resourceGroup(resourceGroup().name)
}

/* ---------------------------------------------------------------------- */
/* Outputs                                                                */
/* ---------------------------------------------------------------------- */

@description('The URL of the frontend App Service.')
output FRONTEND_APP_URL string = app_service_frontend.outputs.appUrl

@description('The URL of the backend App Service.')
output BACKEND_APP_URL string = app_service_backend.outputs.appUrl

@description('The resource ID of the AI Search service.')
output AI_SEARCH_RESOURCE_ID string = ai_search.outputs.resourceId

@description('The endpoint of the AI Search service.')
output AI_SEARCH_ENDPOINT string = ai_search.outputs.endpoint

@description('The resource ID of the AI Services account.')
output AI_SERVICES_RESOURCE_ID string = ai_services.outputs.resourceId

@description('The endpoint of the AI Services account.')
output AI_SERVICES_ENDPOINT string = ai_services.outputs.endpoint

@description('The resource ID of the AI Foundry project.')
output AI_FOUNDRY_PROJECT_RESOURCE_ID string = ai_foundry_project.outputs.projectResourceId

@description('The endpoint of the AI Foundry project.')
output AI_FOUNDRY_PROJECT_ENDPOINT string = ai_foundry_project.outputs.projectEndpoint

@description('The resource ID of the Storage Account.')
output STORAGE_ACCOUNT_RESOURCE_ID string = storage_account.outputs.resourceId

@description('The blob endpoint of the Storage Account.')
output STORAGE_ACCOUNT_BLOB_ENDPOINT string = storage_account.outputs.blobEndpoint

@description('The endpoint of the Cosmos DB account.')
output COSMOS_DB_ENDPOINT string = cosmos_db.outputs.endpoint

@description('The name of the Cosmos DB account.')
output COSMOS_DB_ACCOUNT_NAME string = cosmos_db.outputs.name

@description('The name of the Cosmos DB database for conversation history.')
output COSMOS_DB_DATABASE_NAME string = cosmos_db.outputs.databaseName

@description('The name of the Cosmos DB container for conversation history.')
output COSMOS_DB_CONTAINER_NAME string = cosmos_db.outputs.containerName

@description('The resource ID of the Log Analytics workspace.')
output LOG_ANALYTICS_RESOURCE_ID string = log_analytics.outputs.resourceId

@description('The name of the Log Analytics workspace.')
output LOG_ANALYTICS_WORKSPACE_NAME string = log_analytics.outputs.name

@description('The resource ID of the Application Insights instance.')
output APP_INSIGHTS_RESOURCE_ID string = app_insights.outputs.resourceId

@description('The name of the Application Insights instance.')
output APP_INSIGHTS_NAME string = app_insights.outputs.name

@description('The resource ID of the Key Vault.')
output KEY_VAULT_RESOURCE_ID string = key_vault.outputs.resourceId

@description('The URI of the Key Vault.')
output KEY_VAULT_URI string = key_vault.outputs.uri
