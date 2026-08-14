using 'main.bicep'

param backendLinuxFxVersion = '<REPLACE_ME>'

param frontendLinuxFxVersion = '<REPLACE_ME>'

param mcpToolsLinuxFxVersion = '<REPLACE_ME>'

// Required. Serialized JSON content of the monitoring workbook definition.
param workbookSerializedData = '<REPLACE_ME>'

// Required. Name prefix for the AI Services account (e.g., cs for Cognitive Services).
param aiServicesNamePrefix = '<REPLACE_ME>'

// Required. Model format for the AI Foundry model deployment.
param aiModelFormat = '<REPLACE_ME>'

// Required. Model name for the AI Foundry deployment (e.g., gpt-4o).
param aiModelName = '<REPLACE_ME>'

// Required. SKU name for the AI Foundry model deployment (e.g., Standard, GlobalStandard).
param aiModelSkuName = '<REPLACE_ME>'

// Required. SKU capacity (tokens per minute in thousands) for the AI Foundry model deployment.
param aiModelSkuCapacity = 0
