# Copilot Starter Pack for New PowerShell Modules

Use this as the minimal reusable baseline when bootstrapping another module:

1. Copy:
   - `.github/copilot-instructions.md`
   - `.github/instructions/`
   - `.github/patterns/`
   - `.github/prompts/`
   - `.github/templates/`
   - `.github/scripts/Test-CopilotConfiguration.ps1`
   - `.github/scripts/Test-CopilotIntegration.ps1`
   - `.github/scripts/Test-CopilotSystem.ps1`
   - `.github/scripts/Test-DocsCoverage.ps1`
   - `.github/mcp.json`

2. Update:
   - module name references in instructions and templates
   - environment-specific paths in `.vscode/settings.json`
   - workflow files to match CI strategy

3. Validate:
   - run `Test-CopilotConfiguration`
   - run `Test-CopilotIntegration -TestType Configuration`
   - run `Test-DocsCoverage`
