---
name: instruction-drift-check
description: Detect and fix stale references between instructions, templates, skills, scripts, and workflow files.
disable-model-invocation: true
---
---
mode: 'agent'
tools: ['codebase', 'PSScriptAnalyzer']
description: 'Runs cross-file consistency checks for renamed paths, moved templates, and outdated guidance.'
---

# Instruction Drift Check Prompt

Scan `.github/`, `.vscode/`, and root config files for stale or broken references.

## Detect

- renamed/moved instruction files
- missing prompts/templates referenced by config
- inconsistent file names across scripts and workflow checks
- outdated references to deprecated guidance

## Output

- list of broken references
- proposed minimal fixes
- optional patch set when explicitly approved
