# PLG Local Stack

The entire PLG system on your laptop — no AWS account, no DocumentDB, no ECS.

---

## Prerequisites

- Docker Desktop (or Docker Engine + Compose v2)
- Python 3.x
- All service repos cloned side-by-side under one parent folder:

```
parent/
├── <your_local_setup_repo>/
├── plx-system-be-develop/
├── plx-system-admin-be-develop/
├── plx-system-ai-develop/
├── plx-system-etl-develop/
└── plx-system-fe-main/
```

---

## Quick start

### 1 — Configure your environment

```bash
cd <your_local_setup_repo>/
cp .env.example .env
```

Open `.env` and fill in these required values — everything else has working defaults:

| Variable | What to set |
|---|---|
| `BE_PATH`, `ADMIN_BE_PATH`, `AI_PATH`, `ETL_PATH` | Absolute paths to each sibling repo on your machine |
| `AZURE_OPENAI_APIM_ENDPOINT`<br>`AZURE_OCP_APIM_SUBSCRIPTION_KEY` | Azure OpenAI credentials — AI features won't work without these |
| `CA_CERT_PATH` | Path to the Cato Networks proxy cert (required on company network / VPN) |

### 2 — Boot the stack

```bash
make setup    # builds images, starts all services
make health   # confirms every service is reachable
```

### 3 — Start developing

**Option A — Frontend**

```bash
cd <frontend-repo>
cp .env.local.example .env.local
pnpm install && pnpm dev
```

Open `https://localhost:3000`.

**Option B — API only**

Import [`postman/PLG-Local.postman_collection.json`](postman/PLG-Local.postman_collection.json) and hit **POST /plg — upload BOM**.
The collection auto-saves `trackingId` so upload → poll is one click.

### 4 — Verify the pipeline end-to-end

```bash
make smoke
```

---

## Services

| Service | Port | Purpose |
|---|---|---|
| backend-api | 5000 | Flask — the API the frontend talks to |
| admin-api | 8000 | FastAPI — Swagger at `/docs` |
| ai-bom | 8002 | BOM analysis lambda wrapper |
| ai-fmt | 8004 | Custom-format analysis lambda wrapper |
| etl-service | 8003 | ETL lambda + batch endpoint |
| mongo | 27017 | Local DocumentDB stand-in |

---

## Daily workflow

| Task | Command |
|---|---|
| Start everything | `make up` |
| Stop everything | `make down` |
| Wipe volumes and restart | `make nuke && make up` |
| Rebuild after code changes | `make restart` |
| Tail default service logs | `make logs` |
| Tail one service | `make logs svc=ai-bom` |
| Check all health endpoints | `make health` |
| List running containers | `make ps` |

### Partial stacks

Spin up only what you need:

| Command | Starts |
|---|---|
| `make up-db` | Mongo only |
| `make up-ai` | AWS + AI services |
| `make up-api` | AWS + Mongo + API services |
| `make up-etl` | AWS + Mongo + ETL services |
| `make up` | Everything |


---

## Testing without a frontend

**Postman** — import [`postman/PLG-Local.postman_collection.json`](postman/PLG-Local.postman_collection.json).
The collection auto-saves `trackingId` so upload → poll is one click.


**curl**

```bash
curl -X POST http://localhost:5000/plg \
  -H 'X-Auth-Session-Id: example000001-999999' \
  -F 'files=@/path/to/your.csv' \
  -F 'user_data_type=1'

curl 'http://localhost:5000/plg?trackingId=<id>' \
  -H 'X-Auth-Session-Id: example000001-999999'
```

---

## Troubleshooting

| Symptom | Fix |
|---|---|
| ai-bom fails with `InvalidUrlClientError` | Stray whitespace in `.env` around `=` |
| backend-api 500 with `MissingSchema` on upload | Same — blank webhook URL; patched to no-op |
| ai-bom says `prompt file not found` | Stale image — `make restart svc=ai-bom` |
| FE won't start: "Invalid rewrites" | Set `NEXT_PUBLIC_ECATALOG_DOMAIN=https://...` in the FE `.env` |
| Python code changes have no effect (AI/ETL) | `make restart` — only backend-api has live reload |

---

> Run into something not listed here? Check `make logs svc=<service>` first — most issues surface in the logs within seconds.