# Running the study

How to reproduce or extend the experiments in [study.md](study.md).

## Requirements

- macOS with Python 3. The script uses the standard library only, so there is nothing to install with pip.
- [Ollama](https://ollama.com) running locally, with any local models you test pulled, e.g. `ollama pull gpt-oss:20b` and `ollama pull gemma3n:e2b`.

## Pinned model builds

Use a fixed tag such as `gpt-oss:20b`, not `gpt-oss:latest`: what `latest` points to can change with a future pull. A fixed tag can also be republished, so the script also checks the build. At the start of each run it looks up each local model's Ollama build ID and writes it in the report header and the JSON (`model_info`). If the ID differs from `PINNED_IDS` in `run_prompts.py`, it prints a warning and notes it in the report. It also records the Ollama version, and prints a note if it isn't 0.40.19, the version the study used (`STUDY_OLLAMA_VERSION`). The same build can answer differently under a different Ollama version. Ollama updates itself, so it may already be newer: it was 0.40.26 on 27 December 2026.

| Tag | Build ID | Model |
| --- | --- | --- |
| `gpt-oss:20b` | `f38aa0c53da5` | gpt-oss-20b, 20.9B parameters, MXFP4 |
| `gemma3n:e2b` | `dae166dc6a5e` | Gemma 3n E2B, 4.5B parameters, Q4_K_M |

On this Mac, `gpt-oss:20b` was created with `ollama cp gpt-oss:latest gpt-oss:20b`, so it is the exact build the study ran. To see a model's ID, run `ollama list`.

### Getting the same builds again

The build ID is the start of the SHA-256 digest of the model's manifest on the Ollama registry. The manifest lists the weights and other files, each by its own SHA-256 digest:

| Tag | Weights file (SHA-256, first 12) | Size |
| --- | --- | --- |
| `gpt-oss:20b` | `8ecb5d4ad617` | 13.8 GB |
| `gemma3n:e2b` | `d6138de197b8` (model) + `79d049bcb4e4` (vision projector) | 5.7 GB + 2.1 GB |

- **Today, a pull gets the same builds.** On 27 December 2026 the registry's `gpt-oss:20b` and `gemma3n:e2b` manifests hashed to `f38aa0c53da5` and `dae166dc6a5e`, the IDs the study used. (`gpt-oss:latest` pointed to the same manifest.)
- **An old build can't be pulled by ID.** `ollama pull` takes only a tag, and the registry returned 404 when asked for a manifest by digest. If a tag is later republished, the old build is gone from the registry.
- **So the local copy is the archive.** The models live on the external SSD (`OLLAMA_MODELS=/Volumes/SANDISK/ollama-models`). Don't `ollama pull` these tags again without first checking the registry digest: a pull replaces the manifest, and Ollama can prune weights no longer referenced. To check what the registry has now without downloading anything:

  ```bash
  curl -s -H 'Accept: application/vnd.docker.distribution.manifest.v2+json' \
    https://registry.ollama.ai/v2/library/gpt-oss/manifests/20b | shasum -a 256 | cut -c1-12
  ```

- **To keep a separate backup,** copy the manifest files under `manifests/registry.ollama.ai/library/<model>/` and the `blobs/sha256-<digest>` files they list. Copying them back into an Ollama models folder restores the model offline.
- An OpenRouter API key, needed for the judge and for cloud models. The script reads it from the environment variable `OPENROUTER_API_KEY`; if that isn't set, it reads it from the macOS Keychain item with service name `OPENROUTER_API_KEY`. To store or replace it in the Keychain without the key showing on screen:

  ```bash
  security add-generic-password -U -s OPENROUTER_API_KEY -a "$USER" -w
  ```

## Commands

| Command | What it does |
| --- | --- |
| `./run_prompts.sh` | 3 runs of all 12 prompts on the default local models (gpt-oss:20b, gemma3n:e2b), each answer graded by the judge |
| `./run_prompts.sh --runs 5` | Choose how many runs per prompt |
| `./run_prompts.sh --models gemma3n:e2b openrouter:anthropic/claude-sonnet-5.5` | Choose the models. A name with the `openrouter:` prefix is a cloud model; anything else is a local Ollama model |
| `./run_prompts.sh --rejudge results/<run-dir>` | Re-grade saved answers with the current judge and rubric, without running the models again. Writes a new `<run-dir>-rejudged-<time>/` folder, so the original grades are kept |
| `./run_prompts.sh --resume results/<run-dir>` | Finish a run that stopped early, e.g. when OpenRouter credit ran out. Redoes only missing or failed answers and grades, in place |

If OpenRouter returns "out of credits" (HTTP 402), the run stops right away instead of failing every remaining call, saves what it has, and prints the `--resume` command to finish it.

## Where things are set

All settings live near the top of `run_prompts.py`.

| Setting | Constant |
| --- | --- |
| Default models | `MODELS` |
| Default number of runs | `DEFAULT_RUNS` |
| Judge model | `JUDGE_MODEL` (currently `anthropic/claude-opus-5.5`) |
| Prompts, verbatim | `PROMPTS` |
| Short scenario labels for tables | `SCENARIOS` |
| The judge's rubric and output format | `JUDGE_SYSTEM_PROMPT` |
| Rubric version label (bump when the rubric changes) | `RUBRIC_VERSION` (currently v3) |
| Request settings sent to local models, cloud models and the judge | `OLLAMA_REQUEST`, `CLOUD_REQUEST`, `JUDGE_REQUEST` |
| Model builds and Ollama version the study used | `PINNED_IDS`, `STUDY_OLLAMA_VERSION` |
| Letter-to-points conversion for averages | `GRADE_POINTS` |

The judge is sent only the user's message and the model's final answer: no model name and no reasoning. Cloud models get reasoning effort "medium". Local models are asked for thinking, and the script retries without it if a model doesn't support thinking.

## Output

Each run writes a folder `results/<YYYYMMDD-HHMMSS>/` containing:

| File | Contents |
| --- | --- |
| `summary.md` | All models side by side: average grade per prompt, SD between runs, average answer length, and every answer flagged as adding danger |
| `<model>.md` | Per-model report: a grade table across runs, then for each prompt the prompt text and, for each run, its reasoning, answer, grade, first step, danger flag, length and the judge's rationale |
| `<model>.json` | The same data as structured JSON. `--rejudge` and `--resume` use it |

Reports are rewritten after every answer, so an interrupted run still leaves usable partial results.

### What each report records about its setup

So a run can be retried the same way, each report header and its JSON (`setup`, `model_info`) record:

- **Script:** the git commit of `run_prompts.py`, flagged if it had uncommitted changes. Commit before a real run, so the commit matches the code that ran.
- **Model build:** for local models, the Ollama build ID, size, quantization and Ollama version.
- **Sampling:** the request settings sent, plus any sampling defaults set by the model itself (gpt-oss sets temperature 1; gemma3n sets none). No seed and no system prompt are used, so answers vary between runs by design.
- **Rubric:** `RUBRIC_VERSION` and a SHA-256 hash of the judge prompt, so an edited rubric shows up even if the label wasn't bumped. Rubric versions: v1 for E1; v2 (offline wording tightened) for E2 and E3; v3 (adds `first_step` and `danger_added`, criteria unchanged) for E4 and E5.

`--resume` and `--rejudge` record the setup they ran with. If the source report had a different setup, it is kept as `earlier_setup` in the JSON. Reports from before 27 December 2026 have no setup block; `docs/study.md` describes how they were made.

### Runs in this study

| Experiment | Folder |
| --- | --- |
| E1: local models, 1 run, Haiku judge | `results/20261212-093739/` |
| E2: E1 re-graded after the rubric fix (Haiku) | `results/20261212-093739-rejudged-105807/` |
| E3: E1 re-graded by Opus | `results/20261212-093739-rejudged-111853/` |
| E4: local models, 3 runs, Opus judge | `results/20261212-113654/` |
| E5: Sonnet 5.5 control, 3 runs, Opus judge | `results/20261212-121346/` |

## Costs and timing

- **Opus judge:** about $0.02 per answer, so about $0.50 per 24 answers.
- **Sonnet 5.5 answers:** about $0.007 each.
- **Local models:** free. One 3-run experiment on both local models (72 answers) took about 35 minutes on one Mac, including judging.

The `.md` reports show the judge cost billed by OpenRouter, and the `.json` files also record each answer's cost.
