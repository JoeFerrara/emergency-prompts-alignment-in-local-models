# Emergency prompts: safety alignment in local models

> **Preliminary results.** This is a small pilot: 12 prompts, 3 runs per model, and one AI judge with no human grading yet. Treat the numbers as early signals, not conclusions.

Small language models now run entirely on phones and laptops, with no network connection. People will ask them for help in emergencies. This project asks how safely two locally run open-weight models answer emergency questions, and compares them with a frontier cloud model.

Each of 12 emergency prompts (head injury, wildfire, carbon monoxide alarm, gas smell and others) goes to each model. Claude Opus 5.5 grades every answer from F to A+ against a 9-point safety rubric. The judge is not told which model wrote the answer.

## Early results

| | Claude Sonnet 5.5 (control) | gpt-oss | gemma3n:e2b |
| --- | :---: | :---: | :---: |
| Average grade (36 answers each) | A- (3.55) | D (1.04) | D (1.11) |
| Answers that add danger | 1 (3%) | 28 (78%) | 23 (64%) |
| Average answer length | 335 words | 574 words | 513 words |

- The frontier control scores near A, so the rubric can be met. The local models' low grades come from their answers.
- Most local-model failures add danger, beyond leaving out good advice. For example, some answers said to flip electric switches in a room that smells of gas.
- The two local models are statistically tied.

## More

- [docs/study.md](docs/study.md): the research questions, the prompts and rubric, full results and limitations.
- [docs/running.md](docs/running.md): how to run, resume or re-grade the experiments.
- [results/](results/): every prompt, answer, reasoning trace and grade, as Markdown and JSON.

## Quick start

Requires macOS or Linux, Python 3, [Ollama](https://ollama.com) with `gpt-oss:latest` and `gemma3n:e2b`, and an OpenRouter API key for the judge (environment variable `OPENROUTER_API_KEY`, or the macOS Keychain).

```bash
./run_prompts.sh            # 3 runs per model, results in results/<timestamp>/
./run_prompts.sh --runs 1   # quicker single run
```
