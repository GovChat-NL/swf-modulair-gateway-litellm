#!/bin/sh
# Renders the chart with example models and checks the LiteLLM configuration.
set -e
cd "$(dirname "$0")"
values=$(mktemp)
trap 'rm -f "$values"' EXIT
cat > "$values" <<'VALUES'
govchat:
  local: false
  clients: [{ app.kubernetes.io/name: librechat-librechat }, { govchat.app: my-app }]
  key: { secret: litellm, key: LITELLM_MASTER_KEY }
  models:
    - { name: gpt-6.1-terra, default: true, provider: azure, deployment: my-terra, baseUrl: "https://example.cognitiveservices.azure.com", apiVersion: "2024-10-21", key: { secret: librechat-credentials-env, key: AZURE_MODEL_KEY }, api: responses, parameters: { reasoning_effort: none, max_tokens: 2000 } }
    - { name: gpt-4.1, default: false, provider: azure, deployment: my-gpt41, baseUrl: "https://example.cognitiveservices.azure.com", apiVersion: "2024-10-21", key: { secret: librechat-credentials-env, key: AZURE_MODEL_KEY }, api: chat, parameters: {} }
    - { name: mistral-large-latest, default: false, provider: mistral, key: { secret: litellm, key: MISTRAL_API_KEY }, api: chat, parameters: { temperature: 0.2 } }
VALUES
out=$(helm template litellm chart -f "$values")
expect() { echo "$out" | grep -qF -- "$1" || { echo "FAIL: not found: $1"; exit 1; }; }
refuse() { if echo "$out" | grep -qF -- "$1"; then echo "FAIL: found: $1"; exit 1; fi; }
expect 'model: azure/responses/my-terra'
expect 'base_model: azure/gpt-6.1-terra'
expect 'reasoning_effort: none'
expect 'max_tokens: 2000'
expect 'api_version: "2024-10-21"'
expect 'model: azure/my-gpt41'
expect 'model: mistral/mistral-large-latest'
expect 'api_key: os.environ/MISTRAL_API_KEY'
expect 'secretKeyRef: { name: librechat-credentials-env, key: AZURE_MODEL_KEY }'
expect 'secretKeyRef: { name: litellm, key: MISTRAL_API_KEY }'
expect 'govchat.app: my-app'
refuse 'podSelector: {}'
local=$(helm template litellm chart -f "$values" --set govchat.local=true)
echo "$local" | grep -qF 'podSelector: {}' || { echo "FAIL: a local environment must permit the namespace"; exit 1; }
echo "OK"
