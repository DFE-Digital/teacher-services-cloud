$updateScript = Join-Path $PSScriptRoot 'update-waf-ado-agent-ranges.ps1'
$dt = Get-Date -Format "yyMMdd"

$devADO = @{
    ResourceGroup = 'rg-t1dv-gias'
    WafPolicyName = 'giast1dvwafpolicy'
    InputFile = (Join-Path $PSScriptRoot 'azure-devops-agent-ip-ranges.json')
    RuleName = "AllowAzureDevOpsAgents_fr_$dt"
    RulePriority = 160
    RuleAction = 'Allow'
}

$devGithub = @{
    ResourceGroup = 'rg-t1dv-gias'
    WafPolicyName = 'giast1dvwafpolicy'
    InputFile = (Join-Path $PSScriptRoot 'github-actions-agent-ip-ranges.json')
    RuleName = "AllowGithubAgents$dt"
    RulePriority = 125
    RuleAction = 'Allow'
}


$testADO = @{
    ResourceGroup = 'rg-t1dv-gias'
    WafPolicyName = 'giast1tewafpolicy'
    InputFile = (Join-Path $PSScriptRoot 'azure-devops-agent-ip-ranges.json')
    RuleName = "AllowAzureDevOpsAgents$dt"
    RulePriority = 155
    RuleAction = 'Allow'
}

$testGithub = @{
    ResourceGroup = 'rg-t1dv-gias'
    WafPolicyName = 'giast1tewafpolicy'
    InputFile = (Join-Path $PSScriptRoot 'github-actions-agent-ip-ranges.json')
    RuleName = "AllowGithubAgents$dt"
    RulePriority = 125
    RuleAction = 'Allow'
}


& $updateScript @devADO
#& $updateScript @devGithub
#& $updateScript @testADO
#& $updateScript @testGithub