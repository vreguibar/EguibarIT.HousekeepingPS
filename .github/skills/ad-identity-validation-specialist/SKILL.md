---
name: ad-identity-validation-specialist
description: Design and enforce AD identity validation using module helper functions and tier/security rules.
disable-model-invocation: true
---
---
mode: 'agent'
tools: ['codebase', 'PSScriptAnalyzer', 'Pester']
description: 'Implements DN/SID/GUID/sAMAccountName validation with helper-first module patterns.'
---

# AD Identity Validation Specialist Prompt

Implement or review identity validation in AD-focused functions.

## Required Patterns

- Accept DN, SID, GUID, and sAMAccountName when function contract requires it.
- Prefer helper functions (`Test-IsValidDN`, `Test-IsValidSID`, `Test-IsValidGUID`, `Get-AdObjectType`).
- Avoid direct ad hoc parsing or hardcoded SID sets.
- Produce meaningful validation errors and preserve pipeline semantics.

## Validation Deliverables

- compliant parameter attributes
- validation script blocks where needed
- focused tests for valid/invalid identity formats
