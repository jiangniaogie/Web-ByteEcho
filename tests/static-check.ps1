[CmdletBinding()]
param(
    [string]$Path
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($Path)) {
    $Path = Join-Path $projectRoot 'ByteEcho.html'
}

$results = [System.Collections.Generic.List[object]]::new()

function Add-CheckResult {
    param(
        [Parameter(Mandatory)]
        [string]$Name,

        [Parameter(Mandatory)]
        [bool]$Passed,

        [Parameter(Mandatory)]
        [string]$Message
    )

    $results.Add([pscustomobject]@{
        Name = $Name
        Passed = $Passed
        Message = $Message
    })
}

function Test-PatternAbsent {
    param(
        [Parameter(Mandatory)]
        [string]$Name,

        [Parameter(Mandatory)]
        [string]$Content,

        [Parameter(Mandatory)]
        [string]$Pattern,

        [Parameter(Mandatory)]
        [string]$FailureMessage
    )

    $options = [System.Text.RegularExpressions.RegexOptions]::IgnoreCase -bor
        [System.Text.RegularExpressions.RegexOptions]::Singleline
    $hasMatch = [regex]::IsMatch($Content, $Pattern, $options)

    if ($hasMatch) {
        Add-CheckResult -Name $Name -Passed $false -Message $FailureMessage
    }
    else {
        Add-CheckResult -Name $Name -Passed $true -Message '未发现违规内容。'
    }
}

function Write-CheckSummary {
    foreach ($result in $results) {
        if ($result.Passed) {
            Write-Host ('[通过] {0}：{1}' -f $result.Name, $result.Message) -ForegroundColor Green
        }
        else {
            Write-Host ('[失败] {0}：{1}' -f $result.Name, $result.Message) -ForegroundColor Red
        }
    }

    $passedCount = @($results | Where-Object Passed).Count
    $failedCount = $results.Count - $passedCount
    Write-Host ''
    Write-Host ('检查结果：{0} 项通过，{1} 项失败。' -f $passedCount, $failedCount)

    return $failedCount
}

Write-Host 'ByteEcho 静态检查'
Write-Host ('目标文件：{0}' -f $Path)
Write-Host ''

if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
    Add-CheckResult `
        -Name '目标文件' `
        -Passed $false `
        -Message ('未找到 ByteEcho.html。请先创建主程序文件，或通过 -Path 指定待检查文件。实际路径：{0}' -f $Path)
    [void](Write-CheckSummary)
    exit 1
}

try {
    $resolvedPath = (Resolve-Path -LiteralPath $Path).Path
    $utf8 = [System.Text.UTF8Encoding]::new($false, $true)
    $html = [System.IO.File]::ReadAllText($resolvedPath, $utf8)
}
catch {
    Add-CheckResult `
        -Name '读取文件' `
        -Passed $false `
        -Message ('无法按 UTF-8 读取目标文件：{0}' -f $_.Exception.Message)
    [void](Write-CheckSummary)
    exit 1
}

$fileNamePassed = [System.IO.Path]::GetFileName($resolvedPath) -ceq 'ByteEcho.html'
Add-CheckResult `
    -Name '产物命名' `
    -Passed $fileNamePassed `
    -Message $(if ($fileNamePassed) { '主程序文件名为 ByteEcho.html。' } else { '主程序文件必须命名为 ByteEcho.html。' })

$hasDocumentShell =
    [regex]::IsMatch($html, '<!doctype\s+html\b', 'IgnoreCase') -and
    [regex]::IsMatch($html, '<html\b', 'IgnoreCase') -and
    [regex]::IsMatch($html, '</html\s*>', 'IgnoreCase') -and
    [regex]::IsMatch($html, '<style\b', 'IgnoreCase') -and
    [regex]::IsMatch($html, '<script\b', 'IgnoreCase')
Add-CheckResult `
    -Name '单文件文档结构' `
    -Passed $hasDocumentShell `
    -Message $(if ($hasDocumentShell) { 'HTML、样式和脚本均包含在主文件中。' } else { '必须包含完整 HTML 文档、内联 style 和内联 script。' })

$styleMatches = [regex]::Matches(
    $html,
    '<style\b[^>]*>(?<code>[\s\S]*?)</style\s*>',
    [System.Text.RegularExpressions.RegexOptions]::IgnoreCase
)
$styleCode = [string]::Join(
    [Environment]::NewLine,
    @($styleMatches | ForEach-Object { $_.Groups['code'].Value })
)

$resourceRules = @(
    @{
        Name = '外链脚本'
        Pattern = '<script\b[^>]*\bsrc\s*='
        Failure = '发现带 src 的 script；脚本必须全部内联。'
    },
    @{
        Name = '外链 link 资源'
        Pattern = '<link\b(?=[^>]*\bhref\s*=\s*(?!["'']?data:))[^>]*>'
        Failure = '发现非 data URL 的 link；样式、字体和图标必须全部内联。'
    },
    @{
        Name = '外部媒体资源'
        Pattern = '<(?:img|source|video|audio|iframe)\b[^>]*\bsrc\s*=\s*(?!["'']?data:)'
        Failure = '发现非 data URL 的媒体资源；页面不得依赖相邻或远程文件。'
    },
    @{
        Name = 'CSS 导入'
        Pattern = '@import\b'
        Failure = '发现 CSS @import；样式必须全部内联。'
    },
    @{
        Name = '模块脚本'
        Pattern = '<script\b[^>]*\btype\s*=\s*["'']module["'']'
        Failure = '发现模块脚本；主逻辑必须使用经典脚本 IIFE。'
    }
)

foreach ($rule in $resourceRules) {
    Test-PatternAbsent `
        -Name $rule.Name `
        -Content $html `
        -Pattern $rule.Pattern `
        -FailureMessage $rule.Failure
}

Test-PatternAbsent -Name 'CSS 外部 URL' -Content $styleCode -Pattern 'url\s*\(\s*(?!["'']?(?:data:|#))' -FailureMessage '发现非 data URL、非片段引用的 CSS url()。'

$scriptMatches = [regex]::Matches(
    $html,
    '<script\b(?![^>]*\bsrc\s*=)[^>]*>(?<code>[\s\S]*?)</script\s*>',
    [System.Text.RegularExpressions.RegexOptions]::IgnoreCase
)
$scriptCode = ($scriptMatches | ForEach-Object { $_.Groups['code'].Value }) -join "`n"
$scriptWithoutComments = [regex]::Replace(
    $scriptCode,
    '/\*[\s\S]*?\*/',
    '',
    [System.Text.RegularExpressions.RegexOptions]::Singleline
)
$scriptWithoutComments = [regex]::Replace(
    $scriptWithoutComments,
    '(?m)^\s*//.*$',
    ''
)

$networkRules = @(
    @{
        Name = 'fetch 网络请求'
        Pattern = '\bfetch\s*\('
        Failure = '发现 fetch()；应用不得主动访问网络。'
    },
    @{
        Name = 'XMLHttpRequest'
        Pattern = '\bXMLHttpRequest\b'
        Failure = '发现 XMLHttpRequest；应用不得主动访问网络。'
    },
    @{
        Name = 'WebSocket'
        Pattern = '\bWebSocket\b'
        Failure = '发现 WebSocket；应用不得依赖远程服务。'
    },
    @{
        Name = 'EventSource'
        Pattern = '\bEventSource\b'
        Failure = '发现 EventSource；应用不得建立远程事件流。'
    },
    @{
        Name = 'Beacon'
        Pattern = '\bsendBeacon\s*\('
        Failure = '发现 sendBeacon()；页面不得上传设备或会话数据。'
    },
    @{
        Name = '动态导入'
        Pattern = '\bimport\s*\('
        Failure = '发现动态 import()；页面不得产生运行时模块依赖。'
    },
    @{
        Name = 'Service Worker'
        Pattern = '\bserviceWorker\s*\.\s*register\s*\('
        Failure = '发现 Service Worker 注册；项目不使用 PWA 运行方式。'
    },
    @{
        Name = 'importScripts'
        Pattern = '\bimportScripts\s*\('
        Failure = '发现 importScripts()；页面不得动态载入脚本。'
    }
)

foreach ($rule in $networkRules) {
    Test-PatternAbsent `
        -Name $rule.Name `
        -Content $scriptWithoutComments `
        -Pattern $rule.Pattern `
        -FailureMessage $rule.Failure
}

$securityRules = @(
    @{
        Name = 'eval'
        Pattern = '(?<![\w$])eval\s*\('
        Failure = '发现 eval()；禁止执行任意 JavaScript。'
    },
    @{
        Name = 'new Function'
        Pattern = '\bnew\s+Function\s*\('
        Failure = '发现 new Function()；禁止动态构造代码。'
    },
    @{
        Name = '动态脚本节点'
        Pattern = '\bcreateElement\s*\(\s*["'']script["'']\s*\)'
        Failure = '发现动态 script 节点；脚本必须静态内联。'
    },
    @{
        Name = 'innerHTML 写入'
        Pattern = '\.\s*innerHTML\s*(?:\+?=)'
        Failure = '发现 innerHTML 写入；设备和用户内容必须通过 textContent 或安全 DOM API 渲染。'
    },
    @{
        Name = 'outerHTML 写入'
        Pattern = '\.\s*outerHTML\s*(?:\+?=)'
        Failure = '发现 outerHTML 写入；请使用安全 DOM API。'
    },
    @{
        Name = 'insertAdjacentHTML'
        Pattern = '\binsertAdjacentHTML\s*\('
        Failure = '发现 insertAdjacentHTML()；请使用安全 DOM API。'
    },
    @{
        Name = 'document.write'
        Pattern = '\bdocument\s*\.\s*write(?:ln)?\s*\('
        Failure = '发现 document.write()；请使用静态 DOM 或安全 DOM API。'
    }
)

foreach ($rule in $securityRules) {
    Test-PatternAbsent `
        -Name $rule.Name `
        -Content $scriptWithoutComments `
        -Pattern $rule.Pattern `
        -FailureMessage $rule.Failure
}

$iifeStartPattern = '\(\s*function\s*\([^)]*\)\s*\{\s*["'']use strict["'']\s*;'
$iifeEndPattern = '\}\s*\)\s*\(\s*\)\s*;'
$hasIifeStart = [regex]::IsMatch(
    $scriptWithoutComments,
    $iifeStartPattern,
    [System.Text.RegularExpressions.RegexOptions]::IgnoreCase -bor
        [System.Text.RegularExpressions.RegexOptions]::Singleline
)
$hasIifeEnd = [regex]::IsMatch(
    $scriptWithoutComments,
    $iifeEndPattern,
    [System.Text.RegularExpressions.RegexOptions]::IgnoreCase -bor
        [System.Text.RegularExpressions.RegexOptions]::Singleline
)
$hasClassicIife = $hasIifeStart -and $hasIifeEnd
Add-CheckResult `
    -Name '经典 IIFE 与严格模式' `
    -Passed $hasClassicIife `
    -Message $(if ($hasClassicIife) { '主逻辑包含启用严格模式的经典 IIFE。' } else { '未找到以 ''use strict'' 开始的经典 function IIFE。' })

$stateDeclarationPattern = '\b(?:const|let)\s+(?:state|appState)\s*=\s*(?:\{|create[A-Za-z0-9_$]*State\s*\()'
$hasStateDeclaration = [regex]::IsMatch(
    $scriptWithoutComments,
    $stateDeclarationPattern,
    [System.Text.RegularExpressions.RegexOptions]::IgnoreCase -bor
        [System.Text.RegularExpressions.RegexOptions]::Singleline
)
Add-CheckResult `
    -Name '中央状态声明' `
    -Passed $hasStateDeclaration `
    -Message $(if ($hasStateDeclaration) { '找到 state/appState 中央状态声明。' } else { '未找到 state/appState 中央状态声明或状态工厂调用。' })

$requiredStateSections = @('serial', 'settings', 'session', 'parser', 'scriptRunner', 'charts', 'ui')
$missingStateSections = [System.Collections.Generic.List[string]]::new()
foreach ($section in $requiredStateSections) {
    $sectionPattern = '(?<![\w$])' + [regex]::Escape($section) + '\s*:'
    if (-not [regex]::IsMatch($scriptWithoutComments, $sectionPattern)) {
        $missingStateSections.Add($section)
    }
}

$hasAllStateSections = $missingStateSections.Count -eq 0
Add-CheckResult `
    -Name '中央状态分区' `
    -Passed $hasAllStateSections `
    -Message $(if ($hasAllStateSections) {
        'serial、settings、session、parser、scriptRunner、charts、ui 分区齐全。'
    } else {
        '缺少状态分区：{0}。' -f ($missingStateSections -join '、')
    })

$failureCount = Write-CheckSummary
if ($failureCount -gt 0) {
    exit 1
}

exit 0
