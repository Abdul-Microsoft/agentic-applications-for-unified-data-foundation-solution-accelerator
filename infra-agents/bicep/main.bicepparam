using 'main.bicep'

param backendLinuxFxVersion = '<REPLACE_ME>'

param frontendLinuxFxVersion = '<REPLACE_ME>'

// Required. Container definitions for the backend Container App.
param backendContainerDefinitions = []

// Required. Blob containers configuration for the primary documents storage account.
param documentsStorageContainers = []

// Required. Blob containers configuration for the secondary documents storage account.
param secondaryDocumentsStorageContainers = []

// Required. Azure AD administrators for the PostgreSQL Flexible Server.
param postgresAdministrators = []

// Required. Serialized JSON content of the monitoring workbook definition.
param monitoringWorkbookSerializedData = '<REPLACE_ME>'

// Required. Name prefix for the AI Services account used with AI Foundry.
param aiServicesNamePrefix = '<REPLACE_ME>'

// Required. Kind for the AI Services account (e.g., CognitiveServices).
param aiServicesKind = '<REPLACE_ME>'

// Required. Model name for the AI Foundry deployment (e.g., gpt-4o).
param aiFoundryModelName = '<REPLACE_ME>'

// Required. SKU name for the AI Foundry model deployment (e.g., GlobalStandard).
param aiFoundryModelSkuName = '<REPLACE_ME>'

// Required. SKU capacity for the AI Foundry model deployment (tokens per minute in thousands).
param aiFoundryModelSkuCapacity = 0
