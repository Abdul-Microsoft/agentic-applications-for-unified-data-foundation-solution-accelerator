# Deployment Guide

## Overview

This guide walks you through deploying this generated infrastructure composition to Azure using
`az deployment group create`. The composition was produced automatically from the request:

> I want to build a chat application where users can ask questions about our internal knowledge base and get grounded answers with citations. It should have a separate frontend web app and a backend API, and the backend agent needs to call external tools via MCP for some lookups. I need 2 storage accounts for documents and an AI Search index for retrieval.

## Step 1: Prerequisites

### 1.1 Azure account requirements

Ensure you have access to an [Azure subscription](https://azure.microsoft.com/free/) with the
following permissions:

| Required permission/role | Scope | Purpose |
|---|---|---|
| Contributor | Subscription or resource group | Create and manage Azure resources |
| User Access Administrator | Subscription or resource group | Assign RBAC roles to managed identities |
| Azure CLI (`az`) 2.60+ | Local/CI environment | Deploy with `az deployment group create` |
| Bicep CLI 0.33.0+ | Local/CI environment | Compile/validate the generated templates |

### 1.2 Service availability

Confirm the Azure region you plan to deploy to supports every resource type listed in
[Resources included](../README.md#resources-included) -- check the
[Azure Products by Region](https://azure.microsoft.com/explore/global-infrastructure/products-by-region/)
page if unsure.

## Step 2: Deploy

```bash
az login
az account set --subscription <subscription-id>
az group create --name <resource-group-name> --location <azure-region>
az deployment group create \
  --resource-group <resource-group-name> \
  --template-file main.bicep \
  --parameters solutionName=<your-solution-name> location=<azure-region>
```

Any parameter that could not be automatically wired to another module's output is declared as a
required top-level parameter in `main.bicep` -- pass it via `--parameters` (or the generated
`main.bicepparam` file) as shown above.

## Step 3: Verify

```bash
az deployment group show \
  --resource-group <resource-group-name> \
  --name <deployment-name> \
  --query properties.outputs
```

Confirm every resource in [Resources included](../README.md#resources-included) was created and that
the outputs above resolve to the expected resource IDs/names/endpoints.
