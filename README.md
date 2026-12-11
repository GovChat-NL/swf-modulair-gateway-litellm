> # ⚠️ NOTE: temporary name
> This repository has the name `swf-modulair-gateway-litellm` because this is a pilot for a
> modular GovChat. Súdwest-Fryslân started the pilot with the approval of GovChat-NL. If the
> pilot is a success and all parties agree, the name can become `GovChat-NL-gateway-litellm`.

# swf-modulair-gateway-litellm

The LiteLLM gateway of the modular GovChat: one address for the language models of all
providers. It is an app with a Helm chart. It is also the example of a gateway. The rules
for a gateway are in `CONTRACT.md` of
[`swf-modulair-manager`](https://github.com/GovChat-NL/swf-modulair-manager).

This is one of five repositories that belong together:

| Repository | Function |
|---|---|
| [`swf-modulair-kern`](https://github.com/GovChat-NL/swf-modulair-kern) | The basic chat. |
| [`swf-modulair-app-time`](https://github.com/GovChat-NL/swf-modulair-app-time) | The trial app, and the example of an app. |
| **`swf-modulair-gateway-litellm`** | The LiteLLM gateway (optional), and the example of a gateway (this repository). |
| [`swf-modulair-manager`](https://github.com/GovChat-NL/swf-modulair-manager) | The `govchat` command, and the rules for an app. |
| [`swf-modulair-deploy-template`](https://github.com/GovChat-NL/swf-modulair-deploy-template) | The start point for the deploy repository of an organisation. |

Add it to an environment of a deploy repository:

```sh
./govchat app add litellm --env acceptatie
```

## The use case

- **For whom:** an organisation that wants models of a provider that is not Azure, or one place for the connections to all models.
- **What:** [LiteLLM](https://github.com/BerriAI/litellm) version 1.113.2 as one pod. The chat and the apps with `ai: true` connect to it. It connects to the providers.
- **Why an app:** an organisation that uses only Azure does not need it. Without this app, the chat connects directly to Azure.

The models and their parameters come from `shared/models.yaml` of the deploy repository.
The `govchat` command gives them to this chart in `govchat-values.yaml`. Do not write a
LiteLLM configuration manually.

| `provider` in `shared/models.yaml` | What LiteLLM uses |
|---|---|
| `azure` | The Azure resource of `shared/kern.yaml` and the key `AZURE_MODEL_KEY` of the kern Secret. |
| `openai`, `anthropic`, `mistral`, `gemini` | The standard address of the provider, or `baseUrl`. The key is in the Secret `litellm`, with the name in `key`. |

## A test question

Ask in the chat: "Welk model ben je?" with each model selected. Then run
`./govchat verify --env <environment>`: the line "LibreChat gets ... models from the
gateway" shows the models that the gateway knows.

## The short check

| Question | Answer |
|---|---|
| Does the app process personal data? | Each question and each answer go through the gateway. It does not change them. |
| Does data go to an external service or to a different language model? | Yes: to the providers of the models in `shared/models.yaml`. The organisation selects them. |
| Does the app keep data? | No. LiteLLM runs without a database. It writes the path and the status of each request in the log, not the content. |
| Which Secrets are necessary? | The Secret `litellm`: `LITELLM_MASTER_KEY` (the command makes it) and one key for each provider that is not Azure. |
| What does the language model see of the app? | Nothing of the app. It sees the conversation. |
| Who owns the server? | The organisation. The pod runs in the namespace of GovChat. |

## Limits

- There are no budgets, no usage reports and no keys for each user. These need a database.
- The screen of LiteLLM is not available from the outside. There is no ingress.
- To get a newer LiteLLM, add a newer version of this app: `./govchat app add litellm --version <version> --env <environment>`.

## The files

| File | Function |
|---|---|
| `app.yaml` | Tells the `govchat` command what the gateway is: the port, the key and the providers. |
| `chart/` | The Helm chart: a ConfigMap with the LiteLLM configuration, a Deployment, a Service and a NetworkPolicy. |
| `test.sh` | Renders the chart with example models and checks the result. It needs `helm`. |

## Versions

A version is a tag `vX.Y.Z`, the same as `version` in `app.yaml`. A tag does not change
after it is made.

| Version | LiteLLM | Changes |
|---|---|---|
| `1.0.0` | `1.113.2` | The first version. |

## Tests

Run `./test.sh`. These tests were done manually on 11 December 2026, on a local cluster
(kind, arm64) with kern 0.2.1 and LibreChat v0.8.9. A replacement model recorded each
request:

| Test | Result |
|---|---|
| `app add litellm`, `local up`, `verify` | OK. LibreChat gets the models from the gateway. |
| One question to each assistant | OK. The request goes LibreChat → LiteLLM → replacement model, with the parameters of `shared/models.yaml`. |
| An Azure model `gpt-6.1-terra` with `api: responses` | OK. LiteLLM uses the Responses API with `"reasoning":{"effort":"none"}`. |
| A Mistral model with a test key | The request goes to the address of Mistral. The answer was 401, as expected. |
| An app with `ai: true` | OK. The app gets an answer from the gateway. |

Not tested: a real Azure resource, a real key of a provider, and the providers `openai`,
`anthropic` and `gemini`.

## Origin

Written on 11 December 2026. The licence is not chosen yet. The proposal is EUPL-1.2. The
maintainers of GovChat-NL make the decision.
