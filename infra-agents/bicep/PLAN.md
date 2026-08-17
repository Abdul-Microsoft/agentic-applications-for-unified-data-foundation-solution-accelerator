# Infrastructure build plan

**Request:** I want to build a chat application where users can ask questions about our internal knowledge base and get grounded answers with citations. It should have a separate frontend web app and a backend API, and the backend agent needs to call external tools via MCP for some lookups. I need 2 storage accounts for documents and an AI Search index for retrieval.

**Matched technical pattern:** _none -- planned from the free-text request alone_

## Capability inventory

| Module / parameter | Status | Count | Detail |
|---|---|---|---|
| `agentic-apps/infra/bicep/modules/monitoring/log-analytics.bicep` | Found (requested) | 1 | Provides a Log Analytics workspace required for container app environments and central monitoring. |
| `agentic-apps/infra/bicep/modules/networking/landing-zone.bicep` | Found (requested) | 1 | Creates a basic VNet, private endpoint subnet, and Key Vault suitable for a publicly reachable but networked landing zone. |
| `agentic-apps/infra/bicep/modules/compute/container-app-environment.bicep` | Found (requested) | 1 | Provides a Container Apps environment as the hosting platform for frontend, backend API, and MCP tool server. |
| `agentic-apps/infra/bicep/modules/compute/container-app.bicep` | Found (requested) | 3 | One container app for the frontend web UI, one for the backend API/agent, and one for hosting the MCP tool server, all Internet-accessible via ingress. |
| `agentic-apps/infra/bicep/modules/data/storage-account.bicep` | Found (requested) | 2 | Two storage accounts to store internal documents and related artifacts for grounding and citations. |
| `agentic-apps/infra/bicep/modules/ai/ai-search.bicep` | Found (requested) | 1 | Creates an AI Search service and index endpoint used for retrieval-augmented grounding over the internal knowledge base. |
| `agentic-apps/infra/bicep/modules/ai/ai-services.bicep` | Found (requested) | 1 | Provision an AI Services account (e.g. Azure OpenAI or Cognitive Services) used by the backend agent for chat and grounding. |
| `agentic-apps/infra/bicep/modules/ai/ai-foundry-project.bicep` | Found (requested) | 1 | Creates an AI Foundry project to manage the chat agent, prompts, and related AI assets. |
| `agentic-apps/infra/bicep/modules/ai/ai-foundry-model-deployment.bicep` | Found (requested) | 1 | Deploys a chat-capable model under the AI Services account for use by the AI Foundry project and backend API. |
| `agentic-apps/infra/bicep/modules/ai/ai-foundry-connection.bicep` | Found (requested) | 2 | Creates AI Foundry connections: one to AI Search for retrieval and one to storage or the MCP tool backend as needed for the grounded agent. |
| `agentic-apps/infra/bicep/modules/identity/managed-identity.bicep` | Found (requested) | 3 | Assigns user-managed identities for frontend, backend, and MCP tool apps so they can securely access AI, Search, and storage. |
| `agentic-apps/infra/bicep/modules/identity/role-assignments.bicep` | Found (requested) | 1 | Grants the necessary RBAC permissions between the AI project, AI Search, storage accounts, and app identities. |
| `agentic-apps/infra/bicep/modules/monitoring/app-insights.bicep` | Found (requested) | 1 | Provides Application Insights wired to the apps for telemetry, traces, and performance monitoring. |
| `agentic-apps/infra/bicep/modules/monitoring/portal-dashboard.bicep` | Found (requested) | 1 | Creates a basic Azure Portal dashboard to visualize app and AI health metrics in the dev environment. |
| `agentic-apps/infra/bicep/modules/monitoring/workbook.bicep` | Found (requested) | 1 | Adds a monitoring workbook to analyze chat usage, latency, and errors across frontend, backend, and MCP services. |

## Notes

This plan was produced by the Infra Composer Agent's conversational planner before main.bicep was authored. Every "Found" module key is copied verbatim from the real module catalog on disk -- nothing here is invented. Review this file before deploying; if changes are needed, edit modules/, main.bicep, or main.bicepparam directly and re-run if you want the plan regenerated.
