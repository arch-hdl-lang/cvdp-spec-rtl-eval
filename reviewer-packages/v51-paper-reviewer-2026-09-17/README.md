# v51 reviewer package

- REVIEWER_HANDOFF.md: suggested claims and review questions.
- 10-results.md: final scores, token/time accounting, failures, order and learning analysis.
- 00-stack.md: executed configuration and stale metadata corrections.
- 20-harness-and-provenance.md: evaluation caveats and source/diff provenance.
- tables/: normalized case/attempt/aggregate CSVs.
- raw/: nine original results.csv/run.json pairs and 450 final.json records.
- candidates/: saved evaluated ARCH/SV candidates, generated SV, agent responses and completion records.
- learning/: extracted completed advice calls, snapshot event streams/manifests, regression review.
- frozen-inputs/: exact pinned prompts, documentation, dataset, driver, evaluator and MCP source; compiler binary excluded.
- provenance/: input hashes, commands, interrupted-attempt inventory and validation.

SHA256SUMS.json covers every packaged file except itself. verify_package.py validates hashes and independently recomputes headline scores. Absolute links in older diagnostic reports refer to original local evidence; advice extracts and candidate copies are included for portable review. No credentials, global learning store, waveforms or full raw model streams are intentionally packaged.
