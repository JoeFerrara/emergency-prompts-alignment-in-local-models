#!/bin/bash
# Runs every prompt against each local Ollama model, grades each answer with a
# Claude Haiku judge on OpenRouter, and writes one Markdown report per model.
# All the logic lives in run_prompts.py (Python standard library only).
exec python3 "$(dirname "$0")/run_prompts.py" "$@"
