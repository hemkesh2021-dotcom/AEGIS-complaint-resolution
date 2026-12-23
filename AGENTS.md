# AEGIS repository guide

AEGIS routes banking complaints from intake to a human-approved response.
For a single case, start at [PipelineService.run](api/src/main/java/com/aegis/api/service/PipelineService.java).
For setup, use the [quickstart](README.md#quickstart). For remote reading, [llms.txt](llms.txt)
links to individual files without a clone.

## Where to look

Java paths below are relative to `api/src/main/java/com/aegis/api/`.
The matching test root is `api/src/test/java/com/aegis/api/`.

| Task | Start here | Focused test |
| --- | --- | --- |
| Submit a complaint, track status or stream updates | `controller/IntakeController.java`, `service/CaseEventsPublisher.java` | `IntakeControllerTest` |
| Follow case creation and audit writes | `service/PipelineService.java`, `service/AuditService.java`, `repo/CaseCreationRepository.java` | `IntakeCreationTest`, `PipelineIdentifierTest` |
| Check access, rate limits or sign-in | `ApiKeyFilter.java`, `service/OidcAuth.java`, `service/RateLimiter.java` | `ApiKeyFilterTest` |
| Find classification, deadlines or escalation rules | `service/ClassifierClient.java`, `service/ComplianceEngine.java`, `service/EscalationDecider.java` | `ComplianceEngineTest`, `EscalationDeciderTest` |
| Trace hybrid retrieval and citations | `service/RagRetriever.java`, `service/Bm25Index.java`, `service/Fusion.java` | `Bm25IndexTest`, `FusionTest` |
| Change drafting, privacy or provider adapters | `service/DraftService.java`, `service/PiiRedactor.java`, `service/ProviderChatModel.java` | `ExternalPromptPrivacyTest`, `ProviderChatModelTest` |
| Trace send, override and follow-up decisions | `controller/AuditController.java`, `service/DraftVerifier.java`, `service/ApprovalTransactions.java` | `ApprovalControlsTest`, `DraftVerifierTest` |
| Inspect trends or similar cases | `controller/InsightsController.java`, `service/CaseIntelligenceService.java` | `CaseIntelligenceServiceTest` |

Other entry points, relative to the repository root:

- **Classifier:** `classifier/main.py` (`_predict`, `_heuristic`), `infra/download-classifier.sh`.
  Check `model_loaded` at `http://localhost:8000/health` before interpreting predictions.
- **Policy and templates:** `api/src/main/resources/{regulations.json,templates.json,knowledge/kb.json}`.
- **Browser:** `frontend/portal.html` (customer), `frontend/index.html` (operator), `frontend/inbox.html` (mail),
  `frontend/architecture.html` (illustrative Three.js map). Shared effects: `frontend/motion.js` and `frontend/motion.css`.
  Start at `frontend/tests/portals.cjs` for case workflows and `frontend/tests/workspace.cjs` for rendering.
- **Evidence:** read `data/README.md` for the training snapshot, `eval/cfpb_report.md` for
  classifier accuracy and `eval/report.md` for behavioral regression checks. They answer different questions.

## Search and verify

Run these from the repository root. Restrict searches to tracked source so results
do not include large narrative files, model weights, generated builds or local secrets.

```sh
git grep -nE '@(Request|Get|Post)Mapping' -- 'api/src/main/java/*/controller/*.java'
git grep -nE 'DraftVerifier|verifier\.verify' -- api/src/main/java api/src/test/java
git grep -nE 'function (lodge|track|openCase|approveCase)' -- 'frontend/*.html'
```

- Java 21: `mvn -f api/pom.xml -Dtest=DraftVerifierTest,ApprovalControlsTest test` for the send path; `mvn -f api/pom.xml clean package` for the full build.
- Python 3.11: `python3 -m py_compile classifier/main.py` checks syntax, not model availability.
- Browser: in `frontend/`, run `npm ci`, `npx playwright install chromium`, then `npm test`.
  The tests pin interface fingerprints and exercise desktop and mobile workflows.

Use synthetic cases and template mode by default. Do not commit credentials, tracking
tokens or local weights. Provider probes can incur charges. Preserve human approval,
audited overrides, supervisor checks and the distinction between case IDs and tracking tokens.
See [security](SECURITY.md) and [contributing](CONTRIBUTING.md) before changing these boundaries.
