# Contributing to AEGIS

Thanks for your interest in improving AEGIS! Contributions of all kinds are welcome — bug reports, features, docs, and tests.

## Getting started

```bash
git clone https://github.com/hemkesh2021-dotcom/AEGIS-complaint-resolution.git
cd AEGIS-complaint-resolution
test -f .env || cp .env.example .env  # set AEGIS_API_KEY in .env
bash infra/download-classifier.sh
docker compose up -d --build
curl -fsS http://localhost:8000/health  # after startup, expect "model_loaded":true
```

- API → http://localhost:8080 · Console → http://localhost:8088 · Portal → http://localhost:8088/portal.html
- Run the evaluation harness: `python3 eval/run_eval.py`

The [public classifier](https://huggingface.co/Hemkesh26/aegis-complaint-classifier) runs locally. A healthy service with `model_loaded: false` uses the keyword fallback. See the [quickstart](README.md#quickstart) for the mount path and troubleshooting.

## Development workflow

1. **Fork** the repo and create a branch: `git checkout -b feat/short-description`.
2. Make your change. Keep it focused; one logical change per PR.
3. Make sure it builds and CI would pass:
   - API: `cd api && mvn -B clean package`
   - Classifier: `cd classifier && python -m py_compile main.py`
4. Update docs/eval set if behavior changed.
5. **Commit** with a clear message and open a **Pull Request** against `main`.

`main` is protected, including for admins. Open a pull request, keep the branch up to date with `main`, and resolve review conversations before merging. All five [CI checks](.github/workflows/ci.yml) must pass: browser tests, secret scanning, Java build and tests, Python classifier checks, and container builds. Force pushes and branch deletion are blocked.

## Code style

- **Java:** standard Spring Boot conventions; keep controllers thin and logic in services.
- **Python:** PEP 8; standard library preferred for the tooling scripts.
- **Frontend:** the console/portal are dependency-free single files — keep them that way.
- Prefer small, well-named methods; fail soft (fall back) rather than crash the pipeline.

## Reporting bugs / requesting features

Use the issue templates. For **security issues**, do **not** open a public issue — see [SECURITY.md](SECURITY.md).

## Contributor License

By contributing, you agree that your contributions are licensed under the [MIT License](LICENSE).
