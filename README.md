# AEGIS v4 — Assisted Complaint Resolution

![CI](https://github.com/hemkesh2021-dotcom/AEGIS-complaint-resolution/actions/workflows/ci.yml/badge.svg)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Hugging Face classifier](https://img.shields.io/badge/Hugging%20Face-AEGIS%20classifier-FFD21E)](https://huggingface.co/Hemkesh26/aegis-complaint-classifier)

A banking grievance system that takes a complaint from intake to a regulator-aware, human-approved response — and **verifies its own AI before anything reaches a customer**.

A **Spring Boot** (Java 21) orchestrator chains seven phases — ingest → classify → compliance → retrieve → draft → verify → audit — calling a **Python DistilBERT** classifier, **pgvector** retrieval, and your chosen AI provider for drafting. Anthropic, NVIDIA NIM, OpenAI, Gemini, Groq, OpenRouter, Ollama and custom OpenAI-compatible endpoints are supported. Provider failures fall back to deterministic templates. Customers get a live-updating portal; operators review and approve responses; each case has an audit trail.

## Working demo

A customer reports a missing $250 payment. AEGIS classifies it as a student loan complaint, an operator edits and approves the draft, and the customer sees the reply in the portal.

![AEGIS demo: a student loan complaint moves from intake through classification and operator approval to the customer portal](docs/aegis-demo.gif)

[Run it locally](#quickstart) · [Open the GIF](docs/aegis-demo.gif) (20 seconds). Recorded with synthetic data, local DistilBERT and template drafting. The 3D map illustrates the workflow, not live traffic.

## Current release: v4.0.1

This correction restores the original UI/UX. The operator console, customer portal and inbox match the pre-v4 interface; the system map keeps its original colors, layout, labels, controls and navigation. The v4.0.0 interface redesign has been removed.

- Graphics-only upgrades to the existing 3D map: 4096px desktop shadow maps, 1024px environment reflections, up to 2.5x device pixel ratio, maximum supported screen-texture anisotropy and 5,000 desktop particles.
- Miniature display panels face the camera for legibility. Existing bloom, FXAA, orbit, zoom, component picking and journey controls remain in place.
- The original automatic balanced profile remains on narrow screens and low-core devices to limit GPU load. Optional postprocessing dependencies have a guarded native-rendering fallback.
- Backend provider support is retained: Anthropic, NIM, OpenAI, Gemini, Groq, OpenRouter, Ollama and custom compatible endpoints. Configuration uses server-side environment variables; protected API diagnostics and a supervisor-only connection test remain available without adding interface controls.

See [provider setup](docs/PROVIDERS.md), [current release notes](docs/RELEASE-v4.0.1.md), and [research and product decisions](docs/V4-RESEARCH.md). This is a self-hosted single-tenant release, not a certification of production readiness or regulatory compliance.

**Explore the [interactive 3D architecture](frontend/architecture.html)** at `http://localhost:8088/architecture.html`. Animated journeys illustrate service relationships; they are not live request telemetry.

## Why it's different

- **Grounding gate.** Every AI draft is verified twice — at draft time and again at the moment of approval. Amounts, dates, and phone numbers must appear in the complaint or retrieved context; template debris (`[Bank Name]`, raw timestamps) is caught. A reply citing $150 against a $420 complaint is blocked with a 422; operator overrides are possible but audit-trailed. This caught a real hallucination during development — there's a regression test reproducing it.
- **Best-effort PII minimization.** Prompts to the external LLM are redacted (emails, phones, card/account numbers, SSNs) and occurrences of the supplied full customer name are replaced with a `{CUSTOMER_NAME}` token substituted back locally. Classification and embeddings run fully local. A daily job purges expired data (`AEGIS_RETENTION_DAYS`).
- **Unguessable tracking.** Customers track cases with a 128-bit `TRK-…` token; short CMP references are never accepted on public endpoints, so cases can't be enumerated. Both public endpoints are per-IP rate-limited.
- **Immutable communications.** Sent replies can't be edited — corrections go out as follow-up messages the customer sees as a thread, each one re-verified and audited.
- **Hybrid, citation-pinned retrieval.** Semantic search (pgvector) fused with keyword BM25 via reciprocal-rank fusion — embeddings catch paraphrase, BM25 catches exact regulatory vocabulary. Every case stores the exact passages that grounded its draft, and the operator sees them as "Grounding sources" before approving. If pgvector is down, retrieval degrades to keyword-only instead of failing.
- **A learning loop, closed.** Every approval is implicit feedback: the edit-similarity between AI draft and human-approved final is computed, audited, and exported at `GET /api/training-data` as labeled retraining examples.
- **Case intelligence built in.** Every complaint is embedded at intake (same local model as RAG); operators see similar past cases with duplicate and repeat-complainant flags, and an **Insights** dashboard tracks trends, SLA breaches approaching, risk-signal mix, and how often the AI's drafts ship unedited.
- **Multilingual intake.** Customers complain in their own language (Hindi, Kannada, Tamil, Spanish, German, …) — detection is deterministic (Unicode scripts + stopword voting, no extra models), the pipeline works on a redacted English translation, and the reply is drafted back in the customer's language. No LLM available → graceful English degradation.
- **Honestly evaluated.** Accuracy is measured on a *temporal holdout* refreshed from the live CFPB API — not a curated demo set (see [Evaluation](#evaluation)).
- **Explainable by default.** Deadlines, risk flags, escalation, and urgency are deterministic rules with recorded reasons — ML only where it earns its place, and low classifier confidence auto-escalates to a human.

## Layout

```
aegis-v2/
├── api/          Spring Boot orchestrator (Java 21) — pipeline, gate, audit
│   ├── src/main/java/com/aegis/api/{controller,dto,entity,repo,service}
│   ├── src/main/resources/{application.yml,regulations.json,templates.json,knowledge/kb.json}
│   └── src/test/java/…                  unit tests (grounding gate, compliance clocks, security filter…)
├── classifier/   Python FastAPI serving fine-tuned DistilBERT (+ heuristic fallback)
├── data/         Curated CFPB training dataset (8,800 labelled narratives)
├── frontend/     portal.html (customer) · index.html (operator console) · architecture.html (3D)
├── eval/         behavioral suite + CFPB temporal-holdout harness
├── infra/        model download, local preview setup and Cloud Run deployment
└── docker-compose.yml   local end-to-end (classifier + api + Postgres/pgvector + nginx)
```

The bundled [`data/cfpb_complaints.csv`](data/cfpb_complaints.csv) contains a
balanced, 8,800-record CFPB training snapshot. Its schema, provenance, and
safe-use notes are in [`data/README.md`](data/README.md).

## Quickstart

The trained [AEGIS complaint classifier](https://huggingface.co/Hemkesh26/aegis-complaint-classifier) is **public on Hugging Face**, not bundled in the Git clone or Docker image. Download it once for local DistilBERT predictions. You don't need a Hugging Face account, a paid AI key, a GPU or a training run.

**1. Clone and configure.** Install Git, Docker with Compose, Bash, curl and either `sha256sum` or `shasum`. On Windows, use WSL with Docker integration. Run the commands from the repository root after cloning.

```bash
git clone https://github.com/hemkesh2021-dotcom/AEGIS-complaint-resolution.git
cd AEGIS-complaint-resolution
test -f .env || cp .env.example .env
```

Set `AEGIS_API_KEY` in `.env` to a long random value for the operator console. Leave `AEGIS_LLM_PROVIDER=template` for local drafting without an external provider.

**2. Download the classifier and start AEGIS.** The [download script](infra/download-classifier.sh) fetches about 269 MB of weights, configuration and tokenizer files from a [pinned revision](https://huggingface.co/Hemkesh26/aegis-complaint-classifier/tree/459bf1056b7a10e01651b948ec4a161b8fb269ec). It verifies each SHA-256, reuses matching files and refuses to overwrite a different model. On a shared network, follow the [localhost-only preview](docs/LOCAL-PREVIEW.md) instead of exposing the default Compose ports.

```bash
bash infra/download-classifier.sh
docker compose up -d --build
```

The helper creates `../models/complaint_classifier/` in a **sibling directory of the clone**. Compose mounts it read-only at `/models/complaint_classifier` in Docker.

**3. Verify the model after startup.** Wait for the services to initialize, then run:

```bash
curl -fsS http://localhost:8000/health
curl -fsS http://localhost:8000/classify -H 'Content-Type: application/json' \
  -d '{"text":"My student loan servicer did not apply my tuition loan payment."}'
```

Look for **`"model_loaded":true`** in the health response. The example should return `Student loan` with confidence around `0.946`. If `model_loaded` is false, FastAPI is running but using keyword matching. Check `docker compose logs classifier`, rerun the download, then `docker compose restart classifier` and check health again. See the [model card](classifier/README.md) for standalone Python and alternative download instructions.

| Surface | URL |
|---|---|
| Customer portal | http://localhost:8088/portal.html |
| Operator console | http://localhost:8088 (enter your `AEGIS_API_KEY` in the sidebar) |
| 3D architecture | http://localhost:8088/architecture.html |
| AEGIS Mail / Mailpit | http://localhost:8088/inbox.html / http://localhost:8025 |
| Classifier health | http://localhost:8000/health |
| API health | http://localhost:8080/health |

Classification is independent of [AI drafting providers](docs/PROVIDERS.md). On first startup the API ingests `knowledge/kb.json` into pgvector using a separate MiniLM embedding model. The [local preview](docs/LOCAL-PREVIEW.md) includes a setup command for that model if startup downloads inside Docker fail.

**Try the full loop:** lodge a complaint on the portal (note the `TRK-…` tracking code) → open the case in the console → edit the reply to add an invented figure like `$999` → **Approve & send** gets blocked by the grounding gate with named issues → fix it, send, and watch the portal flip to *Responded* with an AI summary and the full reply.

## API

**Public** (rate-limited per IP):

- `POST /api/intake` — lodge a complaint → acknowledgement + `trackingToken` (+ acknowledgement email if an address was given)
- `GET /api/status/{trackingToken}` — status; once responded: reply + summary + follow-up thread
- `GET /api/status/{trackingToken}/stream` — **SSE live stream**: the page learns about responses and follow-ups the instant an operator sends them (portal falls back to polling automatically)

**Operator** (require `X-API-Key`):

- `POST /api/complaints` — run the full pipeline on a case
- `GET /api/complaints` · `GET /api/complaints/{id}` · `GET /api/escalations` — queue, case + audit trail + thread, escalations
- `POST /api/complaints/{id}/approve` — verify + send; `422` with issues if the grounding check fails (`force: true` to override, audited); `409` once sent
- `POST /api/complaints/{id}/follow-up` — append a verified correction/update to a sent case
- `GET /api/training-data` — **learning-loop export**: every approved case as a labeled example (complaint, AI draft, human-approved final, edit-similarity signal) ready for retraining
- `GET /api/insights` — **product intelligence**: category/urgency/daily trends, SLA watchlist, risk-flag mix, repeat complainants, AI-draft quality
- `GET /api/complaints/{id}/similar` — similar past cases (cosine over stored local embeddings) with duplicate + same-customer flags
- `POST /api/eval` — fast, side-effect-free scoring endpoint for the eval harness

## Evaluation

Both evaluations call `POST /api/eval` (no LLM, no DB writes). Complete the [quickstart](#quickstart) and confirm `model_loaded` is `true` before comparing results with the recorded DistilBERT runs. The keyword fallback is not the trained model.

**1 · CFPB temporal holdout — the numbers to quote.** A stratified sample of the *most recent* complaint narratives from the CFPB public API. Because they were published after the model was trained, they cannot overlap the training data:

```bash
python3 eval/fetch_cfpb_sample.py     # ~220 fresh cases, stratified over 11 categories
python3 eval/run_eval.py --cfpb       # accuracy + per-category P/R/F1 + confusion matrix
```

**Latest holdout run — 77.3% overall accuracy (170/220, all 11 categories)**, consistent with the ~75% held-out test split at training time. Highlights: Vehicle loan F1 **0.95**, Prepaid card **0.91**, Student loan **0.88**. The model's one real weakness is the semantically adjacent debt cluster: "Debt or credit management" acts as a magnet for misclassifications (precision 40%), pulling cases from Debt collection (6×) and Credit reporting (4×) — a category-boundary problem even humans argue about. Full per-category table and confusion matrix: [`eval/cfpb_report.md`](eval/cfpb_report.md). Regenerate any time — recency keeps it honest.

**2 · Behavioral regression suite** — 18 curated, deliberately clear-cut cases exercising classification, escalation, and retrieval end to end:

```bash
python3 eval/run_eval.py              # writes eval/report.md
```

| Metric | Result |
|---|---|
| Classification accuracy | 100% (18/18) |
| Escalation precision | 88% |
| Escalation recall | 100% |
| Escalation F1 | 0.93 |
| Retrieval hit-rate (top-4) | 100% (18/18) |

_These scores mean the pipeline behaves correctly on unambiguous inputs — a regression check, **not** a real-world accuracy claim. The single escalation "false positive" is a low-confidence case correctly routed to human review._ See `eval/README.md`.

_Retrieval was 94% before hybrid search: one foreclosure case always missed. The citation system showed **why** — the knowledge base had no foreclosure passage at all. The fix was knowledge (RESPA loss-mitigation rules added to `kb.json`), not metric tuning; incremental ingestion picked it up without touching the existing store._

## Tests

The deterministic core is unit-tested (`mvn test`; runs on every CI push):

- **DraftVerifier** — the grounding gate, including a regression test that reproduces a real caught incident (an LLM draft citing $150 against a $420 complaint, with an invented 1-800 number and a `[Bank Name]` placeholder).
- **PiiRedactor** — every identifier class is stripped; complaint substance and amounts survive.
- **ComplianceEngine** — exact business-day deadline math (weekend skipping) and all four risk-flag families.
- **EscalationDecider** — risk-flag and confidence-threshold behavior, including the 0.55 boundary.
- **ApiKeyFilter** — 401 without key, public paths open, per-IP rate limits on intake *and* status, fail-closed when unconfigured.

## Load testing

`loadtest/k6.js` benchmarks the honest compute path (`POST /api/eval`: classify → compliance → escalation → hybrid retrieval, no LLM/DB) with a ramp to 60 VUs, and simultaneously hammers the public status endpoint to *prove the rate limiter holds* (429s there are the success condition):

```bash
docker run --rm -i --add-host=host.docker.internal:host-gateway \
  -e BASE_URL=http://host.docker.internal:8080 \
  -e API_KEY=$AEGIS_API_KEY \
  grafana/k6 run - < loadtest/k6.js
```

Thresholds: pipeline p95 < 1.5s, p50 < 600ms; status p95 < 250ms; check pass-rate > 99%.

**Measured** (M-series MacBook, full Docker stack, 2-minute run, ramp to 60 VUs):

| Metric | Result |
|---|--:|
| Requests | 7,585 · ~63 req/s sustained |
| Pipeline latency (classify → compliance → escalate → hybrid retrieve) | p50 **303ms** · p95 **774ms** · p99 **898ms** |
| Rate-limited status endpoint | p95 **12.7ms** |
| Checks passed / failed requests | **100%** / 0 |
| Fake tracking tokens leaked under load | **0** (404/429 only) |

## Security

Defense in depth, documented in full in [SECURITY.md](SECURITY.md):

- **Auth:** operator endpoints accept **OIDC bearer tokens** (Keycloak SSO — real identities, `operator`/`supervisor` roles, PKCE login in the console) or the `X-API-Key` break-glass/dev key (constant-time compare); only intake, status, and health are public. Every approval and follow-up records **who** did it.
- **Maker-checker:** CRITICAL and escalated cases can only be approved by a `supervisor` — an operator's attempt is refused with 403 and the refusal itself is audit-trailed. Console logins: `operator1/operator`, `supervisor1/supervisor` (Keycloak admin at http://localhost:8089, admin/admin).
- **AI-output safety:** the grounding gate blocks invented figures, contacts, and template debris at draft *and* send time; overrides are audited.
- **Data protection:** PII redaction + name tokenization on supported external LLM paths; 128-bit tracking tokens; retention purge job.
- **Abuse resistance:** per-IP rate limits on intake (LLM-cost abuse) and status (token guessing), **Redis-backed** so they hold across replicas (in-memory fallback, never fails open); `X-Forwarded-For` honored only behind a trusted proxy (`AEGIS_TRUST_PROXY`); 8 KB input cap; suppressed stack traces; non-root containers.
- **Supply chain:** gitleaks secret-scanning in CI (full history); Dependabot across Maven, pip, Actions, and Dockerfiles.

**For production:** disable the shared API key (leave `AEGIS_API_KEY` empty and rely on OIDC only), terminate TLS behind a WAF, and move secrets to a secret manager.

## CI

`.github/workflows/ci.yml` on every push/PR to `main`: gitleaks secret scan → build + **unit-test** the Java API → check the Python classifier → build both container images. A Cloud Run deploy job is scaffolded (commented) for when GCP is connected.

## Deploy to Cloud Run

```bash
PROJECT=your-project REGION=asia-south1 ./infra/deploy.sh
```

The script deploys a private classifier service and a public API. The **public model files** and **private service** are separate: Cloud Run does not inherit the local Compose mount. Supply the verified classifier files at `/models/complaint_classifier` in the deployed container and check `model_loaded` before using it. Store provider keys and database credentials in Secret Manager.

## Roadmap

Cloud Run deployment (public demo) · inbound email intake · cross-encoder reranking on top of hybrid retrieval · periodic retraining job over `/api/training-data`.

## Contributing

Contributions are welcome — please read [CONTRIBUTING.md](CONTRIBUTING.md) and the [Code of Conduct](CODE_OF_CONDUCT.md). Report vulnerabilities privately via [SECURITY.md](SECURITY.md).

## License

Released under the [MIT License](LICENSE) © 2026 Hemkesh.

> **Disclaimer:** an educational / portfolio project — not legal or financial advice. The bundled regulation knowledge base is illustrative only. Do not process real customer PII without appropriate privacy and security controls.


## Privacy boundary and remaining limitations

Regex redaction is not a guarantee that all personal information is removed. Drafting and translation mask the supplied full customer name and supported email, phone, card/account and SSN patterns. Other names, partial names, addresses, unusual identifier formats and contextual identifying details may remain. The name token is restored locally in draft replies. Use synthetic complaints for demos; deployment with real personal data requires a separately validated de-identification policy and appropriate external-model controls. Tests establish behavior for specific examples, not universal privacy protection.
