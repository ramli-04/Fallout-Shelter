# ESSAIM AI service

The FastAPI application in `main.py` uses `AsyncRuntime`. Run the commands below
from the project root. Keep local credentials in the root `.env` file, which
Git ignores. Environment variables already set in the shell take precedence.

## LangChain and LangGraph cognition

The async runtime uses the `langgraph` cognitive workflow by default. Set
`ESSAIM_COGNITIVE_ENGINE=legacy` to select the earlier single-prompt path during
comparison or recovery. The LangGraph nodes observe, retrieve private memory,
retain belief provenance, evaluate needs, route to a situation branch, plan,
select one structured action, validate it through permission-checked LangChain
tools, and commit the existing Godot decision contract.

LangChain's `init_chat_model` adapts the configured Ollama, Gemini, OpenAI, and
OpenAI-compatible providers. The existing provider checks, cloud opt-in,
concurrency, request/token budgets, health status, and Godot-side action checks
remain in force. Cloud providers still require `ESSAIM_CLOUD_ENABLED=true`,
`ESSAIM_LOCAL_ONLY=false`, and credentials. Provider errors, invalid output,
stale results, or exhausted capacity use the existing deterministic Godot
fallback path. Pending inference does not stop physical simulation.

Each graph invocation has ephemeral run/agent state and receives only the
validated private observation plus that actor's bounded memory. Retrieval uses
a local lexical retriever over that agent's memories, known shelter beliefs,
known road/traffic claims, delivered messages, and public procedure notes. Every
retrieved item includes provenance. The private map view contains only facts
the agent already knows; it never includes the complete Godot map. No embedding
service, cloud vector store, or LangSmith tracing is enabled by default.

When Kafka is enabled, the runtime publishes observations, belief provenance,
communications, authority orders, decisions, and Godot-reported vehicle,
shelter, and other world events. Events include schema version, simulation and
wall timestamps, run ID, source, and correlation ID. Physical consequences
remain Godot-owned.

## Docker Compose

With Docker Desktop running, use `docker compose up -d --build ai-service`.
Compose reads the root `.env` for substitutions. The service uses port 8765.

## Manual Python alternative

Run these commands in PowerShell from the ESSAIM folder if not using Docker:

```powershell
py -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r ai_service/requirements.txt
ollama list
Invoke-RestMethod http://127.0.0.1:11434/api/tags
.\.venv\Scripts\python.exe -m uvicorn ai_service.main:app --host 127.0.0.1 --port 8765 --workers 1
```

For this manual alternative, Ollama must already be running on Windows. No model is downloaded automatically. Check `http://127.0.0.1:8765/health` in your browser.

## Verification

Check `http://127.0.0.1:8765/health` for service and model status. The inspector
is at `http://127.0.0.1:8765/inspector`. The standard decision endpoint is
`POST /decide`. Keep one Uvicorn worker to preserve global scheduling limits.

Provider groups are configured in `config/llm_groups.json`. Godot uses
`resources/ai_config.json` and `scripts/llm_bridge.gd`. The current map scene
runs independently of the inference service.

The default decision ledger is `outputs/phase4/decisions.sqlite`. Inference
traces are stored under `outputs/ai_backend_runs/`.
