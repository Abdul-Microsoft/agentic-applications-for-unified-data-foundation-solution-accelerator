using 'main.bicep'

// Required. The kind of Cognitive Service to deploy (e.g., OpenAI, TextAnalytics).
param aiServicesKind = '<REPLACE_ME>'

// Required. Name prefix for the AI Services account (e.g., cs for Cognitive Services).
param aiServicesNamePrefix = '<REPLACE_ME>'

// Required. Model name for the chat completion deployment (e.g., gpt-4o).
param chatModelName = '<REPLACE_ME>'

// Required. SKU name for the chat model deployment (e.g., Standard, GlobalStandard).
param chatModelSkuName = '<REPLACE_ME>'

// Required. SKU capacity for the chat model deployment (tokens per minute in thousands).
param chatModelSkuCapacity = 0

// Required. Model name for the embedding deployment (e.g., text-embedding-ada-002).
param embeddingModelName = '<REPLACE_ME>'

// Required. SKU name for the embedding model deployment (e.g., Standard, GlobalStandard).
param embeddingModelSkuName = '<REPLACE_ME>'

// Required. SKU capacity for the embedding model deployment (tokens per minute in thousands).
param embeddingModelSkuCapacity = 0

param backendLinuxFxVersion = '<REPLACE_ME>'

param frontendLinuxFxVersion = '<REPLACE_ME>'

// Required. Serialized JSON content of the monitoring workbook definition.
param monitoringWorkbookSerializedData = '<REPLACE_ME>'
