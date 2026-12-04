# Run after editing canonical pages or navigation. No build dependencies required.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$utf8 = New-Object Text.UTF8Encoding($false)
$destinations = @(
    @('home', 'index.html', 'Home'),
    @('journey', 'caregiving-journey.html', 'Your journey'),
    @('activities', 'activities.html', 'Activities'),
    @('eligibility', 'eligibility.html', 'Eligibility'),
    @('resources', 'resources.html', 'Resources &amp; FAQs'),
    @('contact', 'contact.html', 'Contact')
)
$pages = @('index.html', 'activities.html', 'eligibility.html', 'resources.html', 'contact.html', 'caregiving-journey.html', 'tzuchi-resources.html')
$routeHomes = @{
    'assistance.html' = 'index.html#four-pillars'
    'how-we-help.html' = 'resources.html#financial-support'
    'programmes.html' = 'resources.html#training-programmes'
    'target-groups.html' = 'index.html#who-we-help'
    'faq.html' = 'resources.html#faqs'
    'venues.html' = 'contact.html#visit'
    'partners.html' = 'index.html#about'
    'testimonies.html' = 'activities.html'
    'streams/stream-1.html' = 'index.html#support-1'
    'streams/stream-2.html' = 'index.html#support-2'
    'streams/stream-3.html' = 'index.html#support-3'
    'streams/stream-4.html' = 'index.html#support-4'
}
foreach ($page in $pages) {
    $path = Join-Path $root $page
    $html = [IO.File]::ReadAllText($path)
    $html = $html.Replace('<html lang="en">', '<html lang="en-SG">')
    $html = [regex]::Replace($html, 'href="(?:\.\./)?([^"#]+)(#[^"]*)?"', [Text.RegularExpressions.MatchEvaluator]{
        param($m)
        $route = $m.Groups[1].Value
        if (-not $routeHomes.ContainsKey($route)) { return $m.Value }
        $destination = $routeHomes[$route]
        if ($m.Groups[2].Success) {
            $fragment = $m.Groups[2].Value.TrimStart('#')
            if ($fragment -in @('financial-support', 'other-assistance', 'training-programmes', 'daily-living', 'caregiving-support', 'training-equipment', 'home-care', 'food-work', 'monitoring')) { $destination = 'resources.html#' + $fragment }
            elseif ($fragment -eq 'support-options') { $destination = 'index.html#four-pillars' }
            elseif ($fragment -eq 'caregiver-resources') { $destination = 'caregiver-resources.html' }
            else { $destination = $destination.Split('#')[0] + $m.Groups[2].Value }
        }
        return 'href="' + $destination + '"'
    })
    # Preserve section fragments, including when opened in a separate tab.
    $html = $html.Replace("href=`"$page#", 'href="#')
    $current = [regex]::Match($html, '<body data-page="([^"]+)"').Groups[1].Value
    $links = foreach ($item in $destinations) {
        $active = if ($item[0] -eq $current) { ' aria-current="page"' } else { '' }
        $class = if ($item[0] -eq 'contact') { ' class="nav-contact"' } else { '' }
        "<li><a$class data-page-link=`"$($item[0])`" href=`"$($item[1])`"$active>$($item[2])</a></li>"
    }
    $nav = '<nav class="main-nav" id="main-nav" aria-label="Main navigation"><ul>' + ($links -join "`n") + '</ul></nav>'
    $html = [regex]::Replace($html, '(?s)<nav class="main-nav".*?</nav>', [Text.RegularExpressions.MatchEvaluator]{ param($m) $nav })
    $title = if ($page -eq 'caregiving-journey.html') { 'Your caregiving journey' } elseif ($page -eq 'tzuchi-resources.html') { 'Tzu Chi Caregiver Resources' } else { $destinations.Where({ $_[1] -eq $page })[0][2] }
    $html = [regex]::Replace($html, '<title>.*?</title>', "<title>$title | Caregiver Team</title>")
    $html = [regex]::Replace($html, '<link rel="canonical"[^>]*>\s*', '')
    $html = $html.Replace('</head>', "<link rel=`"canonical`" href=`"$page`">`n</head>")
    $footer = @'
<footer class="site-footer"><div class="container footer-grid">
<div><h2>Caregiver Team</h2><p>Humanistic Hands and Heart.<br>A caregiver support programme by Tzu Chi Singapore.</p></div>
<div><h3>Care for the caregiver</h3><p>Support for different stages of caring.</p><a href="caregiving-journey.html">Your caregiving journey</a><br><a href="caregiving-journey.html#young-caregivers">Young caregivers</a></div>
<div><h3>Speak with the team</h3><p>Monday to Friday, 9am&ndash;5pm</p><a href="contact.html">Contact &amp; registration &rarr;</a></div>
</div><div class="container footer-bottom"><small>Practical help, room to recharge and a community that understands.</small></div></footer>
'@
    $html = [regex]::Replace($html, '(?s)<footer class="site-footer">.*?</footer>', [Text.RegularExpressions.MatchEvaluator]{ param($m) $footer })
    # Also match a previously synchronised footer with its language attribute.
    $html = [regex]::Replace($html, '(?s)<footer class="site-footer" lang="en">.*?</footer>', [Text.RegularExpressions.MatchEvaluator]{ param($m) $footer })
    $readingTools = @'
<aside class="reading-tools" aria-label="Reading options"><div class="container reading-tools-inner">
<div class="language-options" data-site-language-controls hidden role="group" aria-label="Website language"><button type="button" data-language-button="en" lang="en-SG" aria-pressed="true">English</button><button type="button" data-language-button="zh" lang="zh-Hans-SG" aria-pressed="false">&#20013;&#25991;</button></div>
<div class="reading-controls" data-reading-controls hidden><span>Text size</span><button type="button" data-size-action="decrease"><span aria-hidden="true">&#8722;</span><span class="sr-only" data-language="en" lang="en">Decrease text size</span><span class="sr-only" data-language="zh" hidden lang="zh-Hans-SG">&#32553;&#23567;&#23383;&#21495;</span></button><button type="button" data-size-action="increase"><span aria-hidden="true">+</span><span class="sr-only" data-language="en" lang="en">Increase text size</span><span class="sr-only" data-language="zh" hidden lang="zh-Hans-SG">&#25918;&#22823;&#23383;&#21495;</span></button><button type="button" data-size-reset>Reset to default</button></div>
</div></aside>
'@
    $html = [regex]::Replace($html, '(?s)<aside class="reading-tools".*?</aside>\s*', '')
    $html = $html.Replace('</header>', "</header>`n$readingTools")
    if ($html -notmatch 'css/accessibility.css') { $html = $html.Replace('</head>', "<link rel=`"stylesheet`" href=`"css/accessibility.css`">`n</head>") }
    if ($html -notmatch 'js/i18n.js') { $html = $html.Replace('<script src="js/main.js"', "<script src=`"js/translations.js`"></script>`n<script src=`"js/i18n.js`"></script>`n<script src=`"js/main.js`"") }
    $html = [regex]::Replace($html, '<a\b[^>]*\bhref="[^"]*"[^>]*>', [Text.RegularExpressions.MatchEvaluator]{
        param($m)
        $anchor = [regex]::Replace($m.Value, '\s+(target|rel)="[^"]*"', '')
        # Buttons, brand/home navigation and in-page actions stay in this tab.
        if ($anchor -match 'class="[^"]*\b(button|brand|skip-link)\b' -or $anchor -match 'data-page-link=|href="#') { return $anchor }
        return $anchor.TrimEnd('>') + ' target="_blank" rel="noopener noreferrer">'
    })
    # Navigation containers are controls even when their items look like text links.
    $html = [regex]::Replace($html, '(?s)<(nav|header|footer)\b[^>]*>.*?</\1>', [Text.RegularExpressions.MatchEvaluator]{
        param($m)
        return [regex]::Replace($m.Value, '(<a\b[^>]*?)(\s+(?:target|rel)="[^"]*")', '$1') -replace '\s+rel="noopener noreferrer"', ''
    })
    [IO.File]::WriteAllText($path, $html, $utf8)
}
# Old URLs serve the same complete workspace, without redirect-only pages or a
# second editable content source. Canonical links/noindex keep one primary home.
$aliases = @(
    @('how-we-help.html', 'resources.html', 'financial-support'),
    @('programmes.html', 'resources.html', 'training-programmes'),
    @('target-groups.html', 'index.html', 'who-we-help'),
    @('streams/stream-1.html', 'index.html', 'support-1'),
    @('streams/stream-2.html', 'index.html', 'support-2'),
    @('streams/stream-3.html', 'index.html', 'support-3'),
    @('streams/stream-4.html', 'index.html', 'support-4'),
    @('faq.html', 'resources.html', ''),
    @('venues.html', 'contact.html', ''),
    @('partners.html', 'index.html', ''),
    @('testimonies.html', 'activities.html', '')
)
foreach ($alias in $aliases) {
    $html = [IO.File]::ReadAllText((Join-Path $root $alias[1]))
    $html = $html.Replace('<body data-page=', "<body data-default-section=`"$($alias[2])`" data-legacy-route=`"true`" data-page=")
    $target = $routeHomes[$alias[0]].Split('#') | Select-Object -Skip 1
    if ($target) { $html = $html.Replace('data-legacy-route="true"', "data-legacy-route=`"true`" data-default-target=`"$target`"") }
    $html = $html.Replace('</head>', "<meta name=`"robots`" content=`"noindex,follow`">`n</head>")
    if ($alias[0] -match 'streams/') {
        $html = [regex]::Replace($html, '(href|src)="(?!https?:|mailto:|#)([^"]+)"', '$1="../$2"')
    }
    [IO.File]::WriteAllText((Join-Path $root $alias[0]), $html, $utf8)
}
# The standalone directory shares navigation but keeps its own English content.
$directoryPath = Join-Path $root 'caregiver-resources.html'
if (Test-Path -LiteralPath $directoryPath) {
    $directory = [IO.File]::ReadAllText($directoryPath)
    $links = foreach ($item in $destinations) {
        $active = if ($item[0] -eq 'resources') { ' aria-current="page"' } else { '' }
        $class = if ($item[0] -eq 'contact') { ' class="nav-contact"' } else { '' }
        "<li><a$class data-page-link=`"$($item[0])`" href=`"$($item[1])`"$active>$($item[2])</a></li>"
    }
    $nav = '<nav class="main-nav" id="main-nav" aria-label="Main navigation"><ul>' + ($links -join "`n") + '</ul></nav>'
    $directory = [regex]::Replace($directory, '(?s)<nav class="main-nav".*?</nav>', [Text.RegularExpressions.MatchEvaluator]{ param($m) $nav })
    [IO.File]::WriteAllText($directoryPath, $directory, $utf8)
}
Write-Output 'Updated seven canonical pages, eleven compatibility routes and directory navigation.'
