$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$canonical = @('index.html', 'activities.html', 'eligibility.html', 'resources.html', 'contact.html', 'caregiving-journey.html', 'tzuchi-resources.html')
$allPages = Get-ChildItem -LiteralPath $root -Filter '*.html' -File
$allPages += Get-ChildItem -LiteralPath (Join-Path $root 'streams') -Filter '*.html' -File
$checks = 0
function Assert($condition, $message) {
    if (-not $condition) { throw $message }
    $script:checks++
}
foreach ($file in $allPages) {
    $html = [IO.File]::ReadAllText($file.FullName)
    Assert (([regex]::Matches($html, '<h1\b')).Count -eq 1) "$($file.Name): expected one page title"
    $ids = @([regex]::Matches($html, '\bid="([^"]+)"') | ForEach-Object { $_.Groups[1].Value })
    Assert (($ids | Select-Object -Unique).Count -eq $ids.Count) "$($file.Name): duplicate IDs"
    $nav = [regex]::Match($html, '(?s)<nav class="main-nav".*?</nav>').Value
    Assert (([regex]::Matches($nav, '<a\b')).Count -eq 6) "$($file.Name): expected six primary destinations"
    Assert ($nav -match '(?s)data-page-link="activities".*?data-page-link="eligibility".*?data-page-link="resources"') "$($file.Name): Eligibility must follow Activities"
    Assert ($nav -notmatch 'assistance.html|data-page-link="assistance"') "$($file.Name): retired support page in navigation"
    Assert ($nav -match 'data-page-link="journey"') "$($file.Name): missing separate journey page"
    Assert (([regex]::Matches($nav, 'aria-current="page"')).Count -eq 1) "$($file.Name): expected one current destination"
    Assert ($nav -notmatch '<details|<summary') "$($file.Name): primary navigation must be flat"
    Assert ($html -notmatch 'http-equiv="refresh"') "$($file.Name): redirect-only route"
    # Check local files and fragments on all sixteen public routes, including nested aliases.
    foreach ($link in [regex]::Matches($html, '(?:href|src)="([^"]+)"')) {
        $url = [Net.WebUtility]::HtmlDecode($link.Groups[1].Value)
        if ($url -match '^(https?:|mailto:|tel:|data:)') { continue }
        $parts = $url.Split('#')
        $localPath = ($parts[0] -split '\?')[0]
        $target = if ($localPath) { [IO.Path]::GetFullPath((Join-Path $file.DirectoryName ([Uri]::UnescapeDataString($localPath)))) } else { $file.FullName }
        Assert (Test-Path -LiteralPath $target -PathType Leaf) "$($file.Name): broken local URL $url"
        if ($parts.Count -gt 1 -and $parts[1]) {
            $targetHtml = [IO.File]::ReadAllText($target)
            Assert ($targetHtml.Contains('id="' + $parts[1] + '"')) "$($file.Name): missing fragment $url"
        }
    }
    # Check nesting in source; a browser can silently repair mismatched sections.
    $main = [regex]::Match($html, '(?s)<main\b.*?</main>').Value
    $stack = New-Object 'Collections.Generic.Stack[string]'
    foreach ($tag in [regex]::Matches($main, '</?(main|section|div|article|aside|details|summary|nav)\b[^>]*>')) {
        $name = $tag.Groups[1].Value
        if ($tag.Value.StartsWith('</')) {
            Assert ($stack.Count -gt 0 -and $stack.Pop() -eq $name) "$($file.Name): unbalanced $($tag.Value)"
        } else { $stack.Push($name) }
    }
    Assert ($stack.Count -eq 0) "$($file.Name): unclosed structural tags"
}
foreach ($page in $canonical) {
    $html = [IO.File]::ReadAllText((Join-Path $root $page))
    Assert ($html -notmatch 'href="(?:\.\./)?(?:streams/|how-we-help|programmes|target-groups|faq\.html|venues|partners|testimonies)') "$page exposes a legacy destination"
    Assert ($html -notmatch 'data-legacy-route') "$page marked as a compatibility route"
}
$support = [IO.File]::ReadAllText((Join-Path $root 'resources.html'))
$homepage = [IO.File]::ReadAllText((Join-Path $root 'index.html'))
Assert (-not (Test-Path -LiteralPath (Join-Path $root 'assistance.html'))) 'The Caregiver support page must be removed'
Assert (([regex]::Matches($homepage, 'class="pillar-card"')).Count -eq 4) 'Home must show all four pillars'
Assert ($homepage.IndexOf('id="four-pillars"') -lt $homepage.IndexOf('class="home-section home-intro"')) 'Pillars must precede secondary homepage content'
Assert ($homepage -notmatch 'Where would you like to start\?|class="journey-start"') 'Journey chooser must live on its own page'
$journey = [IO.File]::ReadAllText((Join-Path $root 'caregiving-journey.html'))
Assert ($journey -match 'Where would you like to start\?' -and $journey -match 'id="choose-your-stage"') 'Separate journey page must contain the chooser'
Assert (([regex]::Matches($support, 'class="card grant-card ')).Count -eq 7) 'All seven grants must be retained'
Assert (([regex]::Matches($support, 'class="card scheme-card ')).Count -eq 8) 'All eight non-grant services must be retained'
Assert (([regex]::Matches($support, '<h3>Seniors')).Count -eq 1) 'SMF must have only one catalogue entry'
Assert (([regex]::Matches([regex]::Match($support, '(?s)<details class="audience-disclosure resource-catalog" id="training-programmes">.*?</details>').Value, '<article class="card">')).Count -eq 8) 'Eight partner training entries remain after moving two Tzu Chi entries'
Assert ($support -notmatch 'data-workspace-panel') 'Resource catalogues must work independently of retired support tabs'
Write-Output "PASS: $checks navigation, content, file, fragment and structure checks across $($allPages.Count) public routes."
