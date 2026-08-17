# Infrastructure build plan

**Request:** I want to build a chat application where users can ask questions about our internal knowledge base and get grounded answers with citations.

**Matched technical pattern:** chat-with-data

## Capability inventory

| Module / parameter | Status | Count | Detail |
|---|---|---|---|
| `agentic-apps/infra/bicep/modules/monitoring/log-analytics.bicep` | Found (requested) | 1 | Provides a central Log Analytics workspace for diagnostics and is required by other modules like container app environment or landing zone. |
| `microsoft-iq/infra/bicep/modules/observability.bicep` | Found (auto-included dependency) | 1 |  |
| `agentic-apps/infra/bicep/modules/monitoring/app-insights.bicep` | Found (requested) | 1 | Adds Application Insights for telemetry and tracing of the chat application, wired to the Log Analytics workspace. |
| `agentic-apps/infra/bicep/modules/data/storage-account.bicep` | Found (requested) | 1 | Stores the internal knowledge base documents that will be ingested into AI Search for RAG. |
| `agentic-apps/infra/bicep/modules/ai/ai-search.bicep` | Found (requested) | 1 | Creates the Azure AI Search service that hosts the vector/knowledge index for grounded retrieval. |
| `agentic-apps/infra/bicep/modules/ai/ai-services.bicep` | Found (requested) | 1 | Provision Azure AI Services/OpenAI account used for chat completions and embeddings. |
| `agentic-apps/infra/bicep/modules/ai/ai-foundry-project.bicep` | Found (requested) | 1 | Creates an AI Foundry project to host agents/config for the chat-with-data scenario. |
| `agentic-apps/infra/bicep/modules/ai/ai-foundry-connection.bicep` | Found (requested) | 2 | Establishes AI Foundry connections to AI Search and AI Services so the project/agents can call them securely. |
| `agentic-apps/infra/bicep/modules/ai/ai-foundry-model-deployment.bicep` | Found (requested) | 2 | Deploys at least one chat model and one embedding model on the AI Services account for use by the app and AI Foundry. |
| `agentic-apps/infra/bicep/modules/data/cosmos-db-nosql.bicep` | Found (requested) | 1 | Stores chat history and conversation state for the chat application. |
| `agentic-apps/infra/bicep/modules/security/key-vault.bicep` | Found (requested) | 1 | Holds secrets/connection strings (e.g., Cosmos DB, AI endpoints) for the app and services. |
| `agentic-apps/infra/bicep/modules/identity/managed-identity.bicep` | Found (requested) | 3 | Provides user-assigned managed identities for frontend, backend, and possibly AI Search/AI Foundry where needed for RBAC. |
| `agentic-apps/infra/bicep/modules/compute/app-service-plan.bicep` | Found (requested) | 1 | Creates the App Service Plan hosting both frontend and backend App Services in a dev-friendly SKU. |
| `agentic-apps/infra/bicep/modules/compute/app-service.bicep` | Found (requested) | 2 | One App Service for the chat frontend UI and one for the backend API implementing RAG logic, both publicly accessible. |
| `agentic-apps/infra/bicep/modules/monitoring/portal-dashboard.bicep` | Found (requested) | 1 | Provides a unified Azure Portal dashboard to monitor the chat-with-data solution components. |
| `agentic-apps/infra/bicep/modules/monitoring/workbook.bicep` | Found (requested) | 1 | Adds a monitoring workbook for deeper insights into chat usage and performance. |
| `agentic-apps/infra/bicep/modules/networking/landing-zone.bicep` | Found (requested) | 1 | Sets up a basic virtual network, private endpoint subnet, and Key Vault wiring to support secure connectivity even though the app is publicly reachable. |
| `agentic-apps/infra/bicep/modules/identity/role-assignments.bicep` | Found (requested) | 1 | Grants RBAC permissions between managed identities and resources such as AI Foundry, AI Search, Storage Account, Cosmos DB, and Container Registry if used. |

## Notes

This plan was produced by the Infra Composer Agent's conversational planner before main.bicep was authored. Every "Found" module key is copied verbatim from the real module catalog on disk -- nothing here is invented. Review this file before deploying; if changes are needed, edit modules/, main.bicep, or main.bicepparam directly and re-run if you want the plan regenerated.
