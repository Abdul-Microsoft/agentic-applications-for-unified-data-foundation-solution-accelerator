metadata name = 'main'
metadata description = 'Pure orchestrator for the composed solution.'

// ============================================================================
// main.bicep — Orchestrator
// Description: Pure orchestrator for chat app with grounded Q&A over internal
//              knowledge base, separate frontend/backend, MCP tool calls, two
//              storage accounts, AI Search, and observability.
//              All resource names are derived from params — no hardcoded names.
//              This file only calls modules; no inline resource definitions
//              except resource group tags.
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
/* Parameters — AI                                                        */
/* ---------------------------------------------------------------------- */

@description('Required. Name prefix for the AI Services account (e.g., cs, speech, cv, docintel).')
param aiServicesNamePrefix string

@description('Required. Kind of Cognitive Services to deploy for the chat application (e.g., OpenAI).')
param aiServicesKind string

@description('Required. Name of the AI model to deploy (e.g., gpt-4o, text-embedding-ada-002).')
param aiModelName string

@description('Required. SKU name for the AI model deployment (e.g., Standard, GlobalStandard).')
param aiModelSkuName string

@minValue(1)
@description('Required. SKU capacity for the AI model deployment (tokens per minute in thousands).')
param aiModelSkuCapacity int


/* ---------------------------------------------------------------------- */
/* Parameters — Compute                                                   */
/* ---------------------------------------------------------------------- */

@description('Required. Container definitions for the frontend web app.')
param frontendContainers array

@description('Required. Container definitions for the backend API app.')
param backendContainers array

@description('Required. Container definitions for the MCP tools worker app.')
param mcpWorkerContainers array

@description('Optional. Scale settings for the frontend container app.')
param frontendScaleSettings object = {}

@description('Optional. Scale settings for the backend container app.')
param backendScaleSettings object = {}

@description('Optional. Scale settings for the MCP worker container app.')
param mcpWorkerScaleSettings object = {}

@description('Optional. Workload profile name for the frontend container app.')
param frontendWorkloadProfileName string?

@description('Optional. Workload profile name for the backend container app.')
param backendWorkloadProfileName string?

@description('Optional. Workload profile name for the MCP worker container app.')
param mcpWorkerWorkloadProfileName string?


/* ---------------------------------------------------------------------- */
/* Parameters — Networking                                                */
/* ---------------------------------------------------------------------- */

@description('Optional. Virtual network address space for the landing zone.')
param landingZoneAddressPrefix string = '10.0.0.0/16'


/* ---------------------------------------------------------------------- */
/* Parameters — Storage                                                   */
/* ---------------------------------------------------------------------- */

@description('Optional. Container configuration for the primary documents storage account.')
param primaryStorageContainers array = []

@description('Optional. Container configuration for the secondary storage account (e.g., scratch or uploads).')
param secondaryStorageContainers array = []

@description('Optional. SKU name for the storage accounts.')
param storageSkuName string = 'Standard_LRS'

@description('Optional. Storage account kind.')
param storageKind string = 'StorageV2'

@description('Optional. Storage account access tier.')
param storageAccessTier string = 'Hot'


/* ---------------------------------------------------------------------- */
/* Parameters — Monitoring                                                */
/* ---------------------------------------------------------------------- */

@description('Optional. Retention period in days for Log Analytics workspace.')
param logAnalyticsRetentionInDays int = 365

@description('Optional. Log Analytics workspace SKU name.')
param logAnalyticsSkuName string = 'PerGB2018'

@description('Optional. Serialized JSON content of the monitoring workbook definition.')
param monitoringWorkbookSerializedData string

@description('Optional. Lenses (tile groups) to display on the Azure portal dashboard.')
param portalDashboardLenses array = []

@description('Optional. Dashboard metadata (time range, filters, etc.).')
param portalDashboardMetadata object = {}

@description('Optional. Application Insights application type.')
param appInsightsApplicationType string = 'web'

@description('Optional. Retention period in days for Application Insights.')
param appInsightsRetentionInDays int = 365


/* ---------------------------------------------------------------------- */
/* Parameters — Security                                                  */
/* ---------------------------------------------------------------------- */

@description('Optional. Whether to enable zone redundancy for the Container Apps environment.')
param containerAppsZoneRedundant bool = false


/* ---------------------------------------------------------------------- */
/* Parameters — Identity                                                  */
/* ---------------------------------------------------------------------- */

@description('Optional. Whether to use an existing AI Foundry project instead of creating a new one.')
param shouldUseExistingAIProject bool = false

@description('Optional. Resource ID of an existing AI Foundry project to use when shouldUseExistingAIProject is true.')
param existingFoundryProjectResourceId string = ''


/* Variables ------------------------------------------------------------- */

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
  TemplateName: 'ChatApp Grounded QnA'
  CreatedBy: createdBy
  DeploymentName: deployment().name
  Type: 'Non-WAF'
})

var useExistingAIProject bool = shouldUseExistingAIProject

var frontendAppName string = 'frontend-${solutionSuffix}'
var backendAppName string = 'backend-${solutionSuffix}'
var mcpWorkerAppName string = 'mcpworker-${solutionSuffix}'

var primaryStorageSolutionName string = '${solutionSuffix}doc'
var secondaryStorageSolutionName string = '${solutionSuffix}aux'

var aiSearchSolutionName string = solutionSuffix


/* Resource Group Tags --------------------------------------------------- */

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
    skuName: logAnalyticsSkuName
  }
  scope: resourceGroup(resourceGroup().name)
}

module app_insights './modules/monitoring/app-insights.bicep' = {
  params: {
    solutionName: solutionSuffix
    location: location
    tags: resourceTags
    workspaceResourceId: log_analytics.outputs.resourceId
    applicationType: appInsightsApplicationType
    retentionInDays: appInsightsRetentionInDays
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

module monitoring_workbook './modules/monitoring/workbook.bicep' = {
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
/* Module: Networking                                                     */
/* ---------------------------------------------------------------------- */

module landing_zone './modules/networking/landing-zone.bicep' = {
  params: {
    solutionName: solutionSuffix
    location: location
    addressPrefix: landingZoneAddressPrefix
    logAnalyticsWorkspaceResourceId: log_analytics.outputs.resourceId
    tags: resourceTags
  }
  scope: resourceGroup(resourceGroup().name)
}


/* ---------------------------------------------------------------------- */
/* Module: Identity                                                       */
/* ---------------------------------------------------------------------- */

module managed_identity_frontend './modules/identity/managed-identity.bicep' = {
  params: {
    solutionName: solutionSuffix
    location: location
    tags: resourceTags
  }
  scope: resourceGroup(resourceGroup().name)
}

module managed_identity_backend './modules/identity/managed-identity.bicep' = {
  params: {
    solutionName: solutionSuffix
    location: location
    tags: resourceTags
  }
  scope: resourceGroup(resourceGroup().name)
}

module managed_identity_mcp './modules/identity/managed-identity.bicep' = {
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

module storage_primary './modules/data/storage-account.bicep' = {
  params: {
    solutionName: primaryStorageSolutionName
    location: location
    tags: resourceTags
    skuName: storageSkuName
    kind: storageKind
    accessTier: storageAccessTier
    containers: primaryStorageContainers
  }
  scope: resourceGroup(resourceGroup().name)
}

module storage_secondary './modules/data/storage-account.bicep' = {
  params: {
    solutionName: secondaryStorageSolutionName
    location: location
    tags: resourceTags
    skuName: storageSkuName
    kind: storageKind
    accessTier: storageAccessTier
    containers: secondaryStorageContainers
  }
  scope: resourceGroup(resourceGroup().name)
}


/* ---------------------------------------------------------------------- */
/* Module: AI                                                             */
/* ---------------------------------------------------------------------- */

module ai_search './modules/ai/ai-search.bicep' = {
  params: {
    solutionName: aiSearchSolutionName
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

module ai_foundry_project './modules/ai/ai-foundry-project.bicep' = if (!useExistingAIProject) {
  params: {
    solutionName: solutionSuffix
    location: location
    tags: resourceTags
  }
  scope: resourceGroup(resourceGroup().name)
}

var aiFoundryResourceId string = useExistingAIProject ? existingFoundryProjectResourceId : ai_foundry_project!.outputs.resourceId
var aiFoundryProjectName string = useExistingAIProject ? split(existingFoundryProjectResourceId, '/')[8] : ai_foundry_project!.outputs.projectName
var aiProjectPrincipalId string = useExistingAIProject ? '' : ai_foundry_project!.outputs.projectIdentityPrincipalId

module ai_model_deployment './modules/ai/ai-foundry-model-deployment.bicep' = {
  params: {
    aiServicesAccountName: ai_services.outputs.name
    deploymentName: 'chatmodel-${solutionSuffix}'
    modelName: aiModelName
    skuName: aiModelSkuName
    skuCapacity: aiModelSkuCapacity
  }
  scope: resourceGroup(resourceGroup().name)
}

module ai_connection_search './modules/ai/ai-foundry-connection.bicep' = {
  params: {
    aiServicesAccountName: ai_services.outputs.name
    projectName: aiFoundryProjectName
    solutionName: solutionSuffix
    category: 'CognitiveSearch'
    target: ai_search.outputs.resourceId
    authType: 'AAD'
    isDefault: true
  }
  scope: resourceGroup(resourceGroup().name)
}

module ai_connection_storage './modules/ai/ai-foundry-connection.bicep' = {
  params: {
    aiServicesAccountName: ai_services.outputs.name
    projectName: aiFoundryProjectName
    solutionName: solutionSuffix
    category: 'AzureBlob'
    target: storage_primary.outputs.resourceId
    authType: 'AAD'
    isDefault: false
  }
  scope: resourceGroup(resourceGroup().name)
}


/* ---------------------------------------------------------------------- */
/* Module: Compute                                                        */
/* ---------------------------------------------------------------------- */

module container_app_environment './modules/compute/container-app-environment.bicep' = {
  params: {
    solutionName: solutionSuffix
    location: location
    tags: resourceTags
    logAnalyticsWorkspaceResourceId: log_analytics.outputs.resourceId
    zoneRedundant: containerAppsZoneRedundant
    workloadProfiles: []
  }
  scope: resourceGroup(resourceGroup().name)
}

module container_app_frontend './modules/compute/container-app.bicep' = {
  params: {
    name: frontendAppName
    location: location
    tags: resourceTags
    environmentResourceId: container_app_environment.outputs.resourceId
    containers: frontendContainers
    ingressExternal: true
    ingressTargetPort: 80
    ingressTransport: 'auto'
    ingressAllowInsecure: false
    disableIngress: false
    scaleSettings: frontendScaleSettings
    workloadProfileName: frontendWorkloadProfileName
    identity: {
      type: 'SystemAssigned'
    }
    corsPolicy: {}
  }
  scope: resourceGroup(resourceGroup().name)
}

module container_app_backend './modules/compute/container-app.bicep' = {
  params: {
    name: backendAppName
    location: location
    tags: resourceTags
    environmentResourceId: container_app_environment.outputs.resourceId
    containers: backendContainers
    ingressExternal: true
    ingressTargetPort: 80
    ingressTransport: 'auto'
    ingressAllowInsecure: false
    disableIngress: false
    scaleSettings: backendScaleSettings
    workloadProfileName: backendWorkloadProfileName
    identity: {
      type: 'SystemAssigned'
    }
    corsPolicy: {}
  }
  scope: resourceGroup(resourceGroup().name)
}

module container_app_mcpworker './modules/compute/container-app.bicep' = {
  params: {
    name: mcpWorkerAppName
    location: location
    tags: resourceTags
    environmentResourceId: container_app_environment.outputs.resourceId
    containers: mcpWorkerContainers
    ingressExternal: false
    disableIngress: true
    scaleSettings: mcpWorkerScaleSettings
    workloadProfileName: mcpWorkerWorkloadProfileName
    identity: {
      type: 'SystemAssigned'
    }
    corsPolicy: {}
  }
  scope: resourceGroup(resourceGroup().name)
}


/* ---------------------------------------------------------------------- */
/* Module: Identity — Role Assignments                                   */
/* ---------------------------------------------------------------------- */

module role_assignments './modules/identity/role-assignments.bicep' = {
  params: {
    solutionName: solutionSuffix
    useExistingAIProject: useExistingAIProject
    existingFoundryProjectResourceId: useExistingAIProject ? existingFoundryProjectResourceId : ''
    aiProjectPrincipalId: aiProjectPrincipalId
    aiSearchPrincipalId: ai_search.outputs.identityPrincipalId
    backendAppServicePrincipalId: container_app_backend.outputs.principalId
    frontendAppServicePrincipalId: container_app_frontend.outputs.principalId
    deployerPrincipalId: deployingUserPrincipalId
    deployerPrincipalType: deployingUserPrincipalType
    aiFoundryResourceId: aiFoundryResourceId
    aiSearchResourceId: ai_search.outputs.resourceId
    storageAccountResourceId: storage_primary.outputs.resourceId
    cosmosDbAccountName: ''
    containerRegistryResourceId: ''
  }
  scope: resourceGroup(resourceGroup().name)
}


/* Outputs --------------------------------------------------------------- */

@description('The sanitized solution name suffix used for resource naming.')
output SOLUTION_SUFFIX string = solutionSuffix

@description('Resource ID of the Log Analytics workspace.')
output LOG_ANALYTICS_RESOURCE_ID string = log_analytics.outputs.resourceId

@description('Resource ID of the Application Insights instance.')
output APP_INSIGHTS_RESOURCE_ID string = app_insights.outputs.resourceId

@description('Resource ID of the virtual network.')
output VIRTUAL_NETWORK_RESOURCE_ID string = landing_zone.outputs.virtualNetworkResourceId

@description('Resource ID of the private endpoint subnet.')
output PRIVATE_ENDPOINT_SUBNET_RESOURCE_ID string = landing_zone.outputs.privateEndpointSubnetResourceId

@description('Resource ID of the key vault in the landing zone.')
output LANDING_ZONE_KEYVAULT_RESOURCE_ID string = landing_zone.outputs.keyVaultResourceId

@description('Resource ID of the primary documents storage account.')
output PRIMARY_STORAGE_ACCOUNT_RESOURCE_ID string = storage_primary.outputs.resourceId

@description('Blob endpoint of the primary documents storage account.')
output PRIMARY_STORAGE_ACCOUNT_BLOB_ENDPOINT string = storage_primary.outputs.blobEndpoint

@description('Resource ID of the secondary storage account.')
output SECONDARY_STORAGE_ACCOUNT_RESOURCE_ID string = storage_secondary.outputs.resourceId

@description('Resource ID of the AI Search service.')
output AI_SEARCH_RESOURCE_ID string = ai_search.outputs.resourceId

@description('Endpoint of the AI Search service.')
output AI_SEARCH_ENDPOINT string = ai_search.outputs.endpoint

@description('Resource ID of the AI Services account.')
output AI_SERVICES_RESOURCE_ID string = ai_services.outputs.resourceId

@description('Endpoint of the AI Services account.')
output AI_SERVICES_ENDPOINT string = ai_services.outputs.endpoint

@description('Resource ID of the AI Foundry project used by the chat application.')
output AI_FOUNDRY_PROJECT_RESOURCE_ID string = aiFoundryResourceId

@description('Name of the AI Foundry project used by the chat application.')
output AI_FOUNDRY_PROJECT_NAME string = aiFoundryProjectName

@description('Resource ID of the Container Apps environment.')
output CONTAINER_APP_ENVIRONMENT_RESOURCE_ID string = container_app_environment.outputs.resourceId

@description('FQDN of the frontend container app.')
output FRONTEND_CONTAINER_APP_FQDN string = container_app_frontend.outputs.fqdn

@description('FQDN of the backend container app.')
output BACKEND_CONTAINER_APP_FQDN string = container_app_backend.outputs.fqdn

@description('Resource ID of the frontend container app.')
output FRONTEND_CONTAINER_APP_RESOURCE_ID string = container_app_frontend.outputs.resourceId

@description('Resource ID of the backend container app.')
output BACKEND_CONTAINER_APP_RESOURCE_ID string = container_app_backend.outputs.resourceId

@description('Resource ID of the MCP worker container app.')
output MCP_WORKER_CONTAINER_APP_RESOURCE_ID string = container_app_mcpworker.outputs.resourceId

@description('Resource ID of the frontend managed identity.')
output FRONTEND_MANAGED_IDENTITY_RESOURCE_ID string = managed_identity_frontend.outputs.resourceId

@description('Resource ID of the backend managed identity.')
output BACKEND_MANAGED_IDENTITY_RESOURCE_ID string = managed_identity_backend.outputs.resourceId

@description('Resource ID of the MCP worker managed identity.')
output MCP_WORKER_MANAGED_IDENTITY_RESOURCE_ID string = managed_identity_mcp.outputs.resourceId

@description('Resource ID of the monitoring workbook.')
output MONITORING_WORKBOOK_RESOURCE_ID string = monitoring_workbook.outputs.resourceId

@description('Resource ID of the Azure portal dashboard.')
output PORTAL_DASHBOARD_RESOURCE_ID string = portal_dashboard.outputs.resourceId
