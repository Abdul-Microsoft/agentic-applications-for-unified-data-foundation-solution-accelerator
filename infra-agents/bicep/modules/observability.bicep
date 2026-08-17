
@minLength(4)
@maxLength(63)
@description('The name of the Log Analytics workspace to create.')
param logAnalyticsWorkspaceName string

@minLength(1)
@maxLength(255)
@description('The name of the Application Insights instance to create.')
param applicationInsightsName string

@description('The location the resources will be deployed to.')
param location string = resourceGroup().location

resource logAnalytics 'Microsoft.OperationalInsights/workspaces@2025-07-01' = {
  name: logAnalyticsWorkspaceName
  location: location
  properties: {
    retentionInDays: 30
    sku: {
      name: 'PerGB2018'
    }
  }
}

resource applicationInsights 'Microsoft.Insights/components@2020-02-02' = {
  name: applicationInsightsName
  location: location
  kind: 'web'
  properties: {
    Application_Type: 'web'
    publicNetworkAccessForIngestion: 'Enabled'
    publicNetworkAccessForQuery: 'Enabled'
    WorkspaceResourceId: logAnalytics.id
  }
}

@description('Application Insights resource ID.')
output appInsightsResourceId string = applicationInsights.id

@description('Application Insights resource name.')
output appInsightsName string = applicationInsights.name

@description('Log Analytics workspace resource ID.')
output logAnalyticsWorkspaceResourceId string = logAnalytics.id

@description('Log Analytics workspace resource name.')
output logAnalyticsWorkspaceName string = logAnalytics.name

@description('Application Insights connection string.')
output appInsightsConnectionString string = applicationInsights.properties.ConnectionString

@description('Instrumentation key for the Application Insights instance.')
output instrumentationKey string = applicationInsights.properties.InstrumentationKey

