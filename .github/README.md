# .github Directory Documentation System

This directory contains the comprehensive AI coding guidance ecosystem for the EguibarIT PowerShell module.

## 📁 Directory Structure

```
.github/
├── config/                     # 📋 JSON configuration files
│   ├── coding-standards.json      # Consolidated coding rules
│   ├── module-architecture.json   # Module structure definitions
│   ├── testing-config.json        # Testing framework configuration
│   └── validation-rules.json      # Parameter validation patterns
├── copilot-instructions.md     # 🤖 Main Copilot guidance (root-level, auto-loaded)
├── instructions/               # 📚 Core instruction files (applyTo: **)
│   ├── Code-Style.instructions.md
│   ├── Debugging-Guide.instructions.md
│   ├── Module-Development-Guide.instructions.md
│   ├── powershell-best-practices.instructions.md
│   └── archive/                    # Archived instruction files
├── mcp.json                    # ⚙️ MCP configuration
├── patterns/                   # 🎯 JSON pattern definitions
│   ├── ad-operations.json          # AD operation templates
│   ├── pester-testing.json         # Test scaffolding patterns
│   └── copilot-enhanced-context.json # Advanced Copilot config
├── prompts/                    # 💬 Conversational prompt files
│   ├── PowerShell-Function-Template.prompt.md
│   └── test-template.prompt.md
├── references/                 # 📖 Quick reference guides
│   ├── AD-Operations-QuickRef.instructions.md
│   ├── copilot-advanced-patterns.instructions.md
│   ├── Copilot-Automation-Examples.instructions.md
│   ├── COPILOT-AUTOMATION-GUIDE.md # Full automation usage guide
│   ├── quick-reference.md          # Consolidated quick reference
│   ├── Security-Principal-Validation.instructions.md
│   └── archive/                    # Archived reference files
├── scripts/                    # 🔧 Automation scripts
│   ├── Invoke-CodeQualityCheck.ps1
│   ├── Invoke-CopilotWorkflow.ps1
│   ├── New-AIDocumentation.ps1
│   └── Test-CopilotConfiguration.ps1
├── templates/                  # 📄 Code templates
│   ├── function-template.ps1       # PowerShell function template
│   └── function-test-template.ps1  # Pester test template
└── workflows/                  # ⚙️ GitHub Actions
    ├── copilot-automation.yml
    ├── pipeline.yml
    └── powershell-quality.yml
```

## 🎯 Key Notes

### Instruction Files

All `*.instructions.md` files carry `applyTo: "**"` frontmatter so Copilot loads them automatically. The root `copilot-instructions.md` is the hub — it lists all other files in its References section.

### JSON Configurations

Structured JSON files in `config/` and `patterns/` provide machine-readable rules that complement the Markdown instruction files.

### Archive Directories

Outdated files are moved to `archive/` subfolders within `instructions/` and `references/` to keep the active set clean.

## 🚀 Usage Guidelines

### For AI Coding Agents

1. Start with `copilot-instructions.md` for comprehensive guidance
2. Reference `config/*.json` files for structured rules and patterns
3. Use `templates/` for code scaffolding
4. Consult `references/quick-reference.md` for quick lookups

### For Developers

1. Follow `instructions/development-guide.md` for consolidated practices
2. Use `patterns/*.json` for code generation templates
3. Reference `templates/` for consistent code structure
4. Check `workflows/` for CI/CD integration
5. Use [`skills/SKILL-SELECTION-MATRIX.md`](./skills/SKILL-SELECTION-MATRIX.md) to choose the right local skill per task

## 📝 Maintenance

- **Archive Management**: Move outdated files to appropriate `archive/` directories
- **JSON Updates**: Keep configuration files synchronized with instruction content
- **Template Evolution**: Update templates based on module architecture changes
- **Cross-Reference Validation**: Ensure consistency across all documentation files
