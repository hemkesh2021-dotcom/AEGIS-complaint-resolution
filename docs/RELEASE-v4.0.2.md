# AEGIS v4.0.2 - Local classifier setup and portal improvements

This patch makes it easier to run AEGIS with the trained complaint classifier, follow a case through the portals and find the code behind each step.

[Quickstart](https://github.com/hemkesh2021-dotcom/AEGIS-complaint-resolution/blob/v4.0.2/README.md#quickstart) | [20-second demo](https://github.com/hemkesh2021-dotcom/AEGIS-complaint-resolution/blob/v4.0.2/docs/aegis-demo.gif) | [Changes since v4.0.1](https://github.com/hemkesh2021-dotcom/AEGIS-complaint-resolution/compare/v4.0.1...v4.0.2)

## What's changed

- **Classifier setup:** `bash infra/download-classifier.sh` downloads six inference files from a pinned [Hugging Face model](https://huggingface.co/Hemkesh26/aegis-complaint-classifier). It verifies SHA-256 checksums, reuses matching files and stops on a mismatch. The weights are not bundled in the source archive.
- **Local preview:** [Loopback-only Compose setup](https://github.com/hemkesh2021-dotcom/AEGIS-complaint-resolution/blob/v4.0.2/docs/LOCAL-PREVIEW.md) uses template drafting and a separate, verified MiniLM download for retrieval. No paid AI key is needed.
- **Portals:** The original desktop layout now has clearer focus and selection states, animated confidence and acknowledgement feedback, and reduced-motion support. On phones the inbox uses a full-width list with a back button, and long case references no longer stretch the console.
- **3D map:** A matte processor with 11 output nodes replaces the bright classifier sphere. Camera movement, labels and signal trails are refined. The map illustrates the architecture, not live customer activity.
- **Demo and verification:** The README shows a synthetic case from submission to an approved reply. Playwright coverage now includes the mobile inbox, submission and tracking, classifier movement and reduced motion.
- **Repository navigation:** [AGENTS.md](https://github.com/hemkesh2021-dotcom/AEGIS-complaint-resolution/blob/v4.0.2/AGENTS.md) maps tasks to source and tests. [llms.txt](https://github.com/hemkesh2021-dotcom/AEGIS-complaint-resolution/blob/v4.0.2/llms.txt) links to selected public files on `main` for readers that do not need a full checkout.

## Upgrade

No database migration or provider configuration change is required from v4.0.1. Keep your existing `.env` and database volume. From the v4.0.2 checkout, run:

```bash
bash infra/download-classifier.sh
docker compose up -d --build
```

The helper expects `../models/complaint_classifier/` next to the checkout. If you maintain a different compatible model, keep it and skip the download. For the localhost-only preview, use the [preview commands](https://github.com/hemkesh2021-dotcom/AEGIS-complaint-resolution/blob/v4.0.2/docs/LOCAL-PREVIEW.md) instead of the default Compose command.

After startup, check `curl -fsS http://localhost:8000/health`. **`model_loaded: true`** confirms the model is active. An `UP` service with `model_loaded: false` uses keyword matching. Restart the classifier if you installed the files after startup. Refresh open browser tabs to load the new motion assets.
