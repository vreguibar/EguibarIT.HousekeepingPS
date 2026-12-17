# GitHub Copilot Automation System - Complete Usage Guide

This guide provides comprehensive instructions for using the GitHub Copilot automation system for PowerShell module development in the EguibarIT.HousekeepingPS ecosystem.

## 📋 Table of Contents

1. [System Overview](#system-overview)
2. [Initial Setup](#initial-setup)
3. [Configuration Files](#configuration-files)
4. [Automation Scripts](#automation-scripts)
5. [GitHub Actions Integration](#github-actions-integration)
6. [Usage Examples](#usage-examples)
7. [Best Practices](#best-practices)
8. [Troubleshooting](#troubleshooting)
9. [Advanced Features](#advanced-features)

## 🎯 System Overview

The GitHub Copilot Automation System provides:

- **Intelligent Code Analysis** - Pattern detection and quality assessment
- **Automated Documentation** - AI-powered documentation generation
- **Quality Assurance** - Comprehensive testing and validation
- **Security Analysis** - Security best practices verification
- **Performance Optimization** - Large-scale environment optimization
- **Continuous Integration** - GitHub Actions workflow automation

### Key Components

```
.github/
├── config/                                              # JSON configuration files
│   ├── coding-standards.json
│   ├── module-architecture.json
│   ├── testing-config.json
│   └── validation-rules.json
├── copilot-instructions.md                              # Main Copilot guidance (root)
├── instructions/                                        # Core instruction files
│   ├── Code-Style.instructions.md
│   ├── Debugging-Guide.instructions.md
│   ├── Module-Development-Guide.instructions.md
│   └── powershell-best-practices.instructions.md
├── mcp.json                                             # MCP configuration file
├── patterns/                                            # JSON pattern definitions
│   ├── ad-operations.json
│   ├── copilot-enhanced-context.json
│   └── pester-testing.json
├── prompts/                                             # Conversational prompt files
│   ├── PowerShell-Function-Template.prompt.md
│   └── test-template.prompt.md
├── references/                                          # Quick reference documents
│   ├── AD-Operations-QuickRef.instructions.md
│   ├── copilot-advanced-patterns.instructions.md
│   ├── Copilot-Automation-Examples.instructions.md
│   ├── COPILOT-AUTOMATION-GUIDE.md
│   ├── quick-reference.md
│   └── Security-Principal-Validation.instructions.md
├── scripts/                                             # Automation scripts
│   ├── Test-CopilotConfiguration.ps1                    # Validate configuration
│   ├── Invoke-CopilotWorkflow.ps1                       # Main automation engine
│   ├── Invoke-CodeQualityCheck.ps1                      # Code quality analysis
│   └── New-AIDocumentation.ps1                          # Documentation generator
├── templates/                                           # Code templates
│   ├── function-template.ps1
│   └── function-test-template.ps1
└── workflows/                                           # GitHub Actions
    ├── copilot-automation.yml
    ├── pipeline.yml
    └── powershell-quality.yml
```

## 🚀 Initial Setup

### Prerequisites

1. **PowerShell 7.0+** (recommended)
2. **Required Modules**:
   ```powershell
   Install-Module -Name Pester -Force
   Install-Module -Name PSScriptAnalyzer -Force
   Install-Module -Name PlatyPS -Force
   ```
3. **GitHub Copilot** enabled in your IDE
4. **Git repository** initialized

### Configuration Validation

Before using the system, validate your configuration:

```powershell
# Navigate to your module root
cd "C:\Users\RODRIGUEZEGUIBARVice\OneDrive - Vicente Rodriguez Eguibar\_Scripts\LabSetup\SourceDC\Modules\EguibarIT"

# Run configuration validation
.\.github\scripts\Test-CopilotConfiguration.ps1 -ConfigPath .\.github -Detailed
```

**Expected Output:**

```
✅ Configuration Files (Score: 100/100)
✅ MCP Configuration (Score: 95/100)
✅ Lens Configuration (Score: 90/100)
✅ Prompt Coverage (Score: 85/100)
✅ Template Quality (Score: 90/100)

Overall Score: 92/100 - Excellent
Configuration is ready for production use.
```

## ⚙️ Configuration Files

### 1. MCP.json - Master Configuration

The `mcp.json` file is the heart of the system. It contains:

- **Lenses**: Pattern detection rules (25+ patterns)
- **Prompts**: AI instruction templates (15+ prompts)
- **Context**: Intelligent context filtering
- **Specs**: Module-specific configurations

**Key Sections:**

```json
{
  "lenses": [
    {
      "name": "function",
      "pattern": "(?i)function\\s+([A-Za-z0-9-_]+)",
      "importance": "high"
    }
  ],
  "prompts": [
    {
      "name": "New-Function",
      "template": "Create a PowerShell function..."
    }
  ]
}
```

### 2. Copilot Instructions

Located in `copilot-instructions.md`, this file provides:

- Coding standards enforcement
- Security best practices
- Performance optimization guidelines
- PowerShell-specific patterns

## 🤖 Automation Scripts

### Test-CopilotConfiguration.ps1

Validates the entire Copilot configuration setup.

**Usage:**

```powershell
# Basic validation
.\.github\scripts\Test-CopilotConfiguration.ps1

# Detailed report
.\.github\scripts\Test-CopilotConfiguration.ps1 -ConfigPath .\.github -Detailed

# Check specific components
.\.github\scripts\Test-CopilotConfiguration.ps1 -ConfigPath .\.github -Detailed |
    Where-Object { $_.Category -eq 'Lenses' }
```

**Output Interpretation:**

- **Score 90-100**: Excellent - Production ready
- **Score 80-89**: Good - Minor improvements needed
- **Score 70-79**: Fair - Significant improvements required
- **Score <70**: Poor - Major configuration issues

### Invoke-CopilotWorkflow.ps1

The main automation engine with 8 workflow types.

**Available Workflows:**

1. **ValidateModule** - Complete module validation

   ```powershell
   .\.github\scripts\Invoke-CopilotWorkflow.ps1 -WorkflowType 'ValidateModule' -Path .
   ```

2. **GenerateTests** - Automated Pester test creation

   ```powershell
   .\.github\scripts\Invoke-CopilotWorkflow.ps1 -WorkflowType 'GenerateTests' -Path .\Public
   ```

3. **UpdateDocumentation** - Documentation automation

   ```powershell
   .\.github\scripts\Invoke-CopilotWorkflow.ps1 -WorkflowType 'UpdateDocumentation' -Path .
   ```

4. **AnalyzePerformance** - Performance optimization

   ```powershell
   .\.github\scripts\Invoke-CopilotWorkflow.ps1 -WorkflowType 'AnalyzePerformance' -Path .\Public
   ```

5. **CheckSecurity** - Security analysis

   ```powershell
   .\.github\scripts\Invoke-CopilotWorkflow.ps1 -WorkflowType 'CheckSecurity' -Path .
   ```

6. **GenerateExamples** - Usage example creation

   ```powershell
   .\.github\scripts\Invoke-CopilotWorkflow.ps1 -WorkflowType 'GenerateExamples' -Path .\Public
   ```

7. **ValidatePatterns** - MCP pattern compliance

   ```powershell
   .\.github\scripts\Invoke-CopilotWorkflow.ps1 -WorkflowType 'ValidatePatterns' -Path .
   ```

8. **OptimizeCode** - Code optimization suggestions
   ```powershell
   .\.github\scripts\Invoke-CopilotWorkflow.ps1 -WorkflowType 'OptimizeCode' -Path .\Public
   ```

### Invoke-CodeQualityCheck.ps1

Comprehensive code quality analysis.

**Usage:**

```powershell
# Standard quality check
.\.github\scripts\Invoke-CodeQualityCheck.ps1 -Path .

# Detailed analysis with specific output format
.\.github\scripts\Invoke-CodeQualityCheck.ps1 -Path . -OutputFormat 'JSON' -Detailed
```

### New-AIDocumentation.ps1

AI-powered documentation generator.

**Usage:**

```powershell
# Generate complete documentation
.\.github\scripts\New-AIDocumentation.ps1 -Path . -DocumentationType 'Complete' -IncludeExamples

# Function-specific documentation
.\.github\scripts\New-AIDocumentation.ps1 -Path .\Public\Get-ADUserInfo.ps1 -DocumentationType 'Function'

# API reference generation
.\.github\scripts\New-AIDocumentation.ps1 -Path . -GenerateAPIReference
```

## 🔄 GitHub Actions Integration

### Automated Pipeline

The `copilot-automation.yml` workflow provides:

1. **Configuration Validation** - Ensures setup is correct
2. **Code Quality Checks** - PSScriptAnalyzer and custom rules
3. **Security Analysis** - Security best practices validation
4. **Performance Analysis** - Large-scale optimization checks
5. **Documentation Generation** - Automated docs updates
6. **Multi-Platform Testing** - PowerShell 5.1 and 7.x

### Triggering Workflows

**Automatic Triggers:**

- Push to `main` or `develop` branches
- Pull requests to `main`
- Changes to PowerShell files

**Manual Triggers:**

```bash
# Via GitHub UI or API
gh workflow run copilot-automation.yml -f workflow_type=ValidateModule
```

### Viewing Results

Access results through:

- **GitHub Actions tab** - Real-time progress
- **Artifacts** - Generated reports and files
- **Pull Request checks** - Automatic validation

## 💡 Usage Examples

### Example 1: New Function Development

```powershell
# 1. Create function using Copilot
# (Use the function template from prompts/)

# 2. Validate the function
.\.github\scripts\Invoke-CopilotWorkflow.ps1 -WorkflowType 'ValidateModule' -Path .\Public\New-Function.ps1

# 3. Generate tests
.\.github\scripts\Invoke-CopilotWorkflow.ps1 -WorkflowType 'GenerateTests' -Path .\Public\New-Function.ps1

# 4. Create documentation
.\.github\scripts\New-AIDocumentation.ps1 -Path .\Public\New-Function.ps1 -DocumentationType 'Function' -IncludeExamples

# 5. Run quality check
.\.github\scripts\Invoke-CodeQualityCheck.ps1 -Path .\Public\New-Function.ps1
```

### Example 2: Module Modernization

```powershell
# 1. Analyze current state
.\.github\scripts\Test-CopilotConfiguration.ps1 -Detailed

# 2. Check performance
.\.github\scripts\Invoke-CopilotWorkflow.ps1 -WorkflowType 'AnalyzePerformance' -Path .

# 3. Security audit
.\.github\scripts\Invoke-CopilotWorkflow.ps1 -WorkflowType 'CheckSecurity' -Path .

# 4. Optimize code
.\.github\scripts\Invoke-CopilotWorkflow.ps1 -WorkflowType 'OptimizeCode' -Path .\Public

# 5. Update documentation
.\.github\scripts\Invoke-CopilotWorkflow.ps1 -WorkflowType 'UpdateDocumentation' -Path .
```

### Example 3: Release Preparation

```powershell
# 1. Full validation
.\.github\scripts\Invoke-CopilotWorkflow.ps1 -WorkflowType 'ValidateModule' -Path .

# 2. Generate comprehensive documentation
.\.github\scripts\New-AIDocumentation.ps1 -Path . -DocumentationType 'Complete' -GenerateAPIReference -IncludeExamples

# 3. Final quality check
.\.github\scripts\Invoke-CodeQualityCheck.ps1 -Path . -Detailed

# 4. Security verification
.\.github\scripts\Invoke-CopilotWorkflow.ps1 -WorkflowType 'CheckSecurity' -Path .
```

## 🎯 Best Practices

### 1. Configuration Management

- **Version Control**: Always commit configuration changes
- **Regular Updates**: Update patterns and prompts quarterly
- **Validation**: Run configuration validation before major changes
- **Documentation**: Document custom patterns and prompts

### 2. Workflow Integration

- **Pre-commit Hooks**: Use workflows in Git hooks
- **CI/CD Pipeline**: Integrate with GitHub Actions
- **Code Reviews**: Include automation results in reviews
- **Quality Gates**: Set minimum quality scores

### 3. Performance Optimization

- **Selective Analysis**: Analyze specific files/folders when possible
- **Parallel Processing**: Use background jobs for large modules
- **Caching**: Cache results when appropriate
- **Monitoring**: Track workflow execution times

### 4. Security Considerations

- **Credential Management**: Never commit secrets
- **Access Control**: Limit workflow permissions
- **Audit Logging**: Enable detailed logging
- **Regular Reviews**: Review security recommendations

## 🔧 Troubleshooting

### Common Issues

**1. Configuration Validation Fails**

```powershell
# Check file permissions
Get-Acl .\.github\mcp.json

# Validate JSON syntax
Get-Content .\.github\mcp.json | ConvertFrom-Json

# Reset to defaults
Copy-Item .\.github\templates\mcp-template.json .\.github\mcp.json
```

**2. Workflow Execution Errors**

```powershell
# Enable verbose output
.\.github\scripts\Invoke-CopilotWorkflow.ps1 -WorkflowType 'ValidateModule' -Path . -Verbose

# Check prerequisites
Get-Module -Name Pester, PSScriptAnalyzer -ListAvailable

# Run in debug mode
$DebugPreference = 'Continue'
.\.github\scripts\Invoke-CopilotWorkflow.ps1 -WorkflowType 'ValidateModule' -Path . -Debug
```

**3. Performance Issues**

```powershell
# Profile workflow execution
Measure-Command {
    .\.github\scripts\Invoke-CopilotWorkflow.ps1 -WorkflowType 'ValidateModule' -Path .
}

# Analyze specific files only
.\.github\scripts\Invoke-CopilotWorkflow.ps1 -WorkflowType 'ValidateModule' -Path .\Public\Specific-Function.ps1

# Use parallel processing
$Jobs = @()
Get-ChildItem .\Public\*.ps1 | ForEach-Object {
    $Jobs += Start-Job -ScriptBlock {
        param($FilePath)
        .\.github\scripts\Invoke-CopilotWorkflow.ps1 -WorkflowType 'ValidateModule' -Path $FilePath
    } -ArgumentList $_.FullName
}
$Jobs | Wait-Job | Receive-Job
```

**4. GitHub Actions Failures**

- Check workflow syntax with `actionlint`
- Verify required secrets are configured
- Review artifact upload/download permissions
- Check PowerShell execution policy settings

### Debugging Commands

```powershell
# Enable detailed logging
$VerbosePreference = 'Continue'
$DebugPreference = 'Continue'

# Test individual components
.\.github\scripts\Test-CopilotConfiguration.ps1 -ConfigPath .\.github -Detailed

# Validate specific patterns
$Config = Get-Content .\.github\mcp.json | ConvertFrom-Json
$Config.lenses | Where-Object { $_.name -eq 'function' }

# Check template availability
Get-ChildItem .\.github\templates\*.ps1
Get-ChildItem .\.github\prompts\*.md
```

## 🚀 Advanced Features

### Custom Lens Development

Create custom pattern detection:

```json
{
  "name": "custom-pattern",
  "pattern": "your-regex-pattern",
  "description": "Custom pattern description",
  "importance": "high",
  "triggers": ["custom-trigger"]
}
```

### Advanced Prompt Engineering

Develop sophisticated prompts:

```markdown
# Custom Prompt Template

Generate {{componentType}} with the following requirements:

- Follow {{standardName}} standards
- Include {{validationType}} validation
- Optimize for {{environmentType}} environments

Context: {{contextDescription}}
```

### Integration with External Tools

```powershell
# Integrate with Azure DevOps
az boards work-item create --title "Code Quality Issues" --type "Bug"

# Integration with Slack
Invoke-RestMethod -Uri $SlackWebhook -Method Post -Body ($Results | ConvertTo-Json)

# Integration with Jira
# Custom integration based on your Jira API
```

### Performance Monitoring

```powershell
# Create performance baseline
$Baseline = .\.github\scripts\Invoke-CopilotWorkflow.ps1 -WorkflowType 'AnalyzePerformance' -Path .

# Compare against baseline
$Current = .\.github\scripts\Invoke-CopilotWorkflow.ps1 -WorkflowType 'AnalyzePerformance' -Path .
Compare-Object $Baseline.Metrics $Current.Metrics
```

## 📚 Additional Resources

- [PowerShell Best Practices](../instructions/powershell-best-practices.instructions.md)
- [AD Operations Quick Reference](./AD-Operations-QuickRef.instructions.md)
- [Copilot Advanced Patterns](./copilot-advanced-patterns.instructions.md)
- [GitHub Copilot Documentation](https://docs.github.com/en/copilot)
- [Module Development Guide](../instructions/Module-Development-Guide.instructions.md)

## 🤝 Contributing

To contribute to the automation system:

1. **Fork** the repository
2. **Create** a feature branch
3. **Test** your changes with the validation scripts
4. **Document** any new patterns or prompts
5. **Submit** a pull request with detailed description

## 📄 License

This automation system is part of the `EguibarIT.HousekeepingPS` module and follows the same licensing terms.

---

**Note**: This guide is regularly updated. Check the [GitHub repository](https://github.com/vreguibar/EguibarIT.HousekeepingPS) for the latest version.

**Last Updated**: January 17, 2025
**Version**: 1.0
**Maintainer**: Vicente Rodriguez Eguibar (vicente@eguibar.com)
