---
library_name: transformers
pipeline_tag: text-classification
base_model: distilbert/distilbert-base-uncased
language:
  - en
tags:
  - consumer-complaints
  - banking
  - cfpb
widget:
  - text: "My student loan servicer did not apply my tuition loan payment."
  - text: "My mortgage servicer has not updated the balance on my escrow account."
---

# AEGIS complaint classifier

This fine-tuned DistilBERT model assigns an English consumer complaint to **one of 11 financial product categories**. [AEGIS](https://github.com/hemkesh2021-dotcom/AEGIS-complaint-resolution) uses the predicted label and confidence to help route complaints for human review. The model does not draft replies, determine liability or decide how a case should be resolved.

The [checkpoint](https://huggingface.co/Hemkesh26/aegis-complaint-classifier/tree/459bf1056b7a10e01651b948ec4a161b8fb269ec) contains about 67 million parameters. The weights and tokenizer are public, take about 269 MB to download and run on CPU. No Hugging Face login or external inference API is required.

## Try it in Python

In a Python 3.11 environment, install `torch`, `transformers==4.44.2` and `numpy==1.26.4`. The first call downloads the model; inference runs locally.

```python
from transformers import pipeline

classify = pipeline(
    "text-classification",
    model="Hemkesh26/aegis-complaint-classifier",
    revision="459bf1056b7a10e01651b948ec4a161b8fb269ec",
    framework="pt",
)
result = classify(
    "My student loan servicer did not apply my tuition loan payment.",
    truncation=True,
    max_length=256,
)[0]
print(result["label"], round(result["score"], 3))  # Student loan 0.946
```

## Run with AEGIS

From the cloned [AEGIS repository](https://github.com/hemkesh2021-dotcom/AEGIS-complaint-resolution#quickstart), run the following to start just the classifier:

```bash
bash infra/download-classifier.sh
docker compose up -d --build classifier
# After startup:
curl -fsS http://localhost:8000/health
```

The helper verifies six inference files in `../models/complaint_classifier/`. Compose mounts them at `/models/complaint_classifier`. Look for `"model_loaded":true`; `false` means the service is using a keyword fallback. If the service was already running when you downloaded the model, run `docker compose restart classifier`.

Alternatively, with the Hugging Face CLI installed, download into an **empty** directory from the repository root:

```bash
hf download Hemkesh26/aegis-complaint-classifier config.json model.safetensors special_tokens_map.json tokenizer.json tokenizer_config.json vocab.txt --revision 459bf1056b7a10e01651b948ec4a161b8fb269ec --local-dir ../models/complaint_classifier
```

## Data and evaluation

The [AEGIS training dataset](https://github.com/hemkesh2021-dotcom/AEGIS-complaint-resolution/tree/main/data) contains 8,800 narratives drawn from the [CFPB Consumer Complaint Database](https://www.consumerfinance.gov/data-research/consumer-complaints/), balanced at 800 examples per category. The label names are in [config.json](https://huggingface.co/Hemkesh26/aegis-complaint-classifier/blob/main/config.json).

On the project's [220-case evaluation sample](https://github.com/hemkesh2021-dotcom/AEGIS-complaint-resolution/blob/bc517d093ed20ef20ce76f04903b298e23994622/eval/cfpb_report.md) (20 examples per category), the model classified **170 of 220 correctly (77.3%)**. Six debt collection complaints were classified as debt or credit management. This balanced sample does not represent the proportion of each product in a live queue.

## Limitations

- AEGIS truncates inputs at 256 tokens. Details later in a long narrative may be missed.
- The model returns one category even if multiple products are involved. The softmax score is not a calibrated probability of correctness.
- Use synthetic examples for demos. Do not paste personal or account details into public widgets. Review predictions before acting on them.
