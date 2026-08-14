# Infrastructure build plan

**Request:** I want to build a chat application where users can ask questions about our internal knowledge base and get grounded answers with citations. It should have a separate frontend web app and a backend API, and the backend agent needs to call external tools via MCP for some lookups. I need 2 storage accounts for documents and an AI Search index for retrieval.

**Matched technical pattern:** chat-with-data

## Capability inventory

| Module / parameter | Status | Count | Detail |
|---|---|---|---|
| `agentic-apps/infra/bicep/modules/monitoring/log-analytics.bicep` | Found (requested) | 1 | Provides the central Log Analytics workspace needed for diagnostics, Container App environments, and App Insights. |
| `agentic-apps/infra/bicep/modules/networking/landing-zone.bicep` | Found (requested) | 1 | Creates the private virtual network, private endpoint subnet, and a baseline Key Vault for a locked-down/private setup. |
| `agentic-apps/infra/bicep/modules/monitoring/app-insights.bicep` | Found (requested) | 1 | Adds Application Insights for telemetry and tracing for the chat frontend, backend API, and MCP App Service. |
| `agentic-apps/infra/bicep/modules/monitoring/portal-dashboard.bicep` | Found (requested) | 1 | Provides a unified Azure portal dashboard to view app, AI, search, and storage health for the solution. |
| `agentic-apps/infra/bicep/modules/monitoring/workbook.bicep` | Found (requested) | 1 | Creates a monitoring workbook to visualize logs/metrics from the chat app, AI services, search, and data stores. |
| `agentic-apps/infra/bicep/modules/compute/app-service-plan.bicep` | Found (requested) | 1 | Provisions the shared App Service Plan hosting the frontend web app, backend API, and MCP App Service on dev-friendly SKU. |
| `agentic-apps/infra/bicep/modules/compute/app-service.bicep` | Found (requested) | 3 | Creates three App Services: one for the chat frontend UI, one for the backend API, and one for the MCP server, all integrated with private networking and App Insights. |
| `agentic-apps/infra/bicep/modules/data/storage-account.bicep` | Found (requested) | 2 | Provision two storage accounts: one for source documents and another for auxiliary data such as processed chunks or file staging. |
| `agentic-apps/infra/bicep/modules/ai/ai-search.bicep` | Found (requested) | 1 | Deploys Azure AI Search to host the vector/knowledge index for RAG-style retrieval over the internal knowledge base. |
| `agentic-apps/infra/bicep/modules/ai/ai-services.bicep` | Found (requested) | 1 | Creates Azure AI Services (Azure OpenAI) for chat/completions and embeddings used by the backend agent. |
| `agentic-apps/infra/bicep/modules/ai/ai-foundry-project.bicep` | Found (requested) | 1 | Sets up the AI Foundry project to host agents/orchestration for the chat-with-data scenario, including private network access configuration. |
| `agentic-apps/infra/bicep/modules/ai/ai-foundry-connection.bicep` | Found (requested) | 2 | Creates AI Foundry connections: one to Azure AI Services and one to AI Search (and/or storage), enabling the project to call these resources securely. |
| `agentic-apps/infra/bicep/modules/ai/ai-foundry-model-deployment.bicep` | Found (requested) | 1 | Configures a specific Azure OpenAI model deployment (e.g., chat model) for the agent to use within the AI Services account. |
| `agentic-apps/infra/bicep/modules/data/cosmos-db-nosql.bicep` | Found (requested) | 1 | Provides Cosmos DB NoSQL for chat history and conversation state persistence for the application. |
| `agentic-apps/infra/bicep/modules/security/key-vault.bicep` | Found (requested) | 1 | Adds a dedicated Key Vault (in addition to the landing-zone one if needed) for secrets, keys, and certificates used by the apps and agents. |
| `agentic-apps/infra/bicep/modules/identity/managed-identity.bicep` | Found (requested) | 3 | Creates user-assigned managed identities for the frontend app, backend API, and MCP App Service to access AI, search, storage, Cosmos DB, and Key Vault without secrets in code. |
| `agentic-apps/infra/bicep/modules/data/app-configuration.bicep` | Found (requested) | 1 | Provides Azure App Configuration for centralized configuration (connection endpoints, feature flags) shared by frontend, backend, and MCP services. |
| `agentic-apps/infra/bicep/modules/identity/role-assignments.bicep` | Found (requested) | 1 | Applies RBAC role assignments wiring AI Foundry, AI Search, storage accounts, Cosmos DB, and container registry access to the apps and identities. |

## Notes

This plan was produced by the Infra Composer Agent's conversational planner before main.bicep was authored. Every "Found" module key is copied verbatim from the real module catalog on disk -- nothing here is invented. Review this file before deploying; if changes are needed, edit modules/, main.bicep, or main.bicepparam directly and re-run if you want the plan regenerated.
