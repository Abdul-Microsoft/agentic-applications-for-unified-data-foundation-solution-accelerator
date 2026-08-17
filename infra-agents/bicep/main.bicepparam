using 'main.bicep'

// Required. Name prefix for the AI Services account (e.g., cs, speech, cv, docintel).
param aiServicesNamePrefix = '<REPLACE_ME>'

// Required. Kind of Cognitive Services to deploy for the chat application (e.g., OpenAI).
param aiServicesKind = '<REPLACE_ME>'

// Required. Name of the AI model to deploy (e.g., gpt-4o, text-embedding-ada-002).
param aiModelName = '<REPLACE_ME>'

// Required. SKU name for the AI model deployment (e.g., Standard, GlobalStandard).
param aiModelSkuName = '<REPLACE_ME>'

// Required. SKU capacity for the AI model deployment (tokens per minute in thousands).
param aiModelSkuCapacity = 0

// Required. Container definitions for the frontend web app.
param frontendContainers = []

// Required. Container definitions for the backend API app.
param backendContainers = []

// Required. Container definitions for the MCP tools worker app.
param mcpWorkerContainers = []

// Optional. Workload profile name for the frontend container app.
param frontendWorkloadProfileName = '<REPLACE_ME>'

// Optional. Workload profile name for the backend container app.
param backendWorkloadProfileName = '<REPLACE_ME>'

// Optional. Workload profile name for the MCP worker container app.
param mcpWorkerWorkloadProfileName = '<REPLACE_ME>'

// Optional. Serialized JSON content of the monitoring workbook definition.
param monitoringWorkbookSerializedData = '<REPLACE_ME>'
