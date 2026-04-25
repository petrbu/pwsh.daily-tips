# Daily Tip - Minimal Style
# Displays a random tip when PowerShell starts
# Supports multiple JSON files from directory

function Show-DailyTip {
    param(
        # Path to directory containing JSON tip files
        [string]$TipsDirectory = "$PSScriptRoot\tips",

        # Filter tips by language (en, cs, or null for all)
        [ValidateSet('en', 'cs', $null)]
        [string]$Language = $null,

        # Path to theme JSON file
        [string]$Theme = $null,

        # Show available themes
        [switch]$ShowThemes,

        # Header style (default, d7, m2)
        [ValidateSet('default', 'd7', 'm2')]
        [string]$HeaderStyle = 'default'
    )

    # Helper function to parse RGB from ANSI color code
    function Get-RGBFromAnsi {
        param([string]$AnsiCode)
        if ($AnsiCode -match '38;2;(\d+);(\d+);(\d+)') {
            return @{r=[int]$Matches[1]; g=[int]$Matches[2]; b=[int]$Matches[3]}
        }
        return $null
    }

    # Helper function to interpolate between two RGB colors
    function Get-GradientColor {
        param(
            [int]$r1, [int]$g1, [int]$b1,
            [int]$r2, [int]$g2, [int]$b2,
            [float]$position
        )
        $esc = [char]27
        $r = [int]($r1 + ($r2 - $r1) * $position)
        $g = [int]($g1 + ($g2 - $g1) * $position)
        $b = [int]($b1 + ($b2 - $b1) * $position)
        return "$esc[38;2;${r};${g};${b}m"
    }

    # Helper function to create gradient line
    function Get-GradientLine {
        param(
            [int]$r1, [int]$g1, [int]$b1,
            [int]$r2, [int]$g2, [int]$b2,
            [string]$char = "•",
            [int]$length = 12
        )
        $esc = [char]27
        $reset = "$esc[0m"
        $result = ""
        for ($i = 0; $i -lt $length; $i++) {
            $pos = if ($length -eq 1) { 0 } else { $i / ($length - 1) }
            $color = Get-GradientColor $r1 $g1 $b1 $r2 $g2 $b2 $pos
            $result += "${color}${char}"
        }
        return $result + $reset
    }

    try {
        # Show available themes if requested
        if ($ShowThemes) {
            $themesPath = "$PSScriptRoot\themes"
            if (Test-Path $themesPath) {
                $themeFiles = Get-ChildItem -Path $themesPath -Filter "*.json" | Sort-Object Name

                if ($themeFiles.Count -eq 0) {
                    Write-Host "No themes found in: $themesPath" -ForegroundColor Yellow
                    return
                }

                Write-Host ""
                Write-Host "Available Themes:" -ForegroundColor Cyan
                Write-Host "═════════════════" -ForegroundColor Cyan
                Write-Host ""

                foreach ($themeFile in $themeFiles) {
                    try {
                        $themeData = Get-Content $themeFile.FullName -Raw | ConvertFrom-Json
                        $themeName = if ($themeData.name) { $themeData.name } else { $themeFile.BaseName }

                        # Display theme name
                        Write-Host "  • " -NoNewline -ForegroundColor Gray
                        Write-Host $themeName -NoNewline -ForegroundColor White
                        Write-Host " (" -NoNewline -ForegroundColor DarkGray
                        Write-Host $themeFile.Name -NoNewline -ForegroundColor DarkGray
                        Write-Host ")" -ForegroundColor DarkGray

                        # Display color palette
                        $esc = [char]27
                        $reset = "$esc[0m"
                        $box = "$esc[$($themeData.colors.box)m"
                        $header = "$esc[$($themeData.colors.header)m"
                        $conceptLabel = "$esc[$($themeData.colors.conceptLabel)m"
                        $conceptValue = "$esc[$($themeData.colors.conceptValue)m"
                        $sectionLabel = "$esc[$($themeData.colors.sectionLabel)m"
                        $text = "$esc[$($themeData.colors.text)m"

                        Write-Host "    " -NoNewline
                        Write-Host "${box}███${reset} " -NoNewline
                        Write-Host "${header}███${reset} " -NoNewline
                        Write-Host "${conceptLabel}███${reset} " -NoNewline
                        Write-Host "${conceptValue}███${reset} " -NoNewline
                        Write-Host "${sectionLabel}███${reset} " -NoNewline
                        Write-Host "${text}███${reset}"
                        Write-Host ""
                    }
                    catch {
                        Write-Host "  • $($themeFile.Name) (error loading)" -ForegroundColor Yellow
                    }
                }

                Write-Host ""
                Write-Host "Usage: Show-DailyTip -Theme './themes/theme-name.json'" -ForegroundColor Gray
                Write-Host ""
            }
            else {
                Write-Host "Themes directory not found: $themesPath" -ForegroundColor Yellow
            }
            return
        }

        # Find all JSON files in directory
        $jsonFiles = Get-ChildItem -Path $TipsDirectory -Filter "*.json" -ErrorAction SilentlyContinue

        if ($jsonFiles.Count -eq 0) {
            Write-Host "No JSON files found in: $TipsDirectory" -ForegroundColor DarkGray
            return
        }

        # Load all tips from all JSON files
        $allTips = @()

        foreach ($jsonFile in $jsonFiles) {
            try {
                $data = Get-Content $jsonFile.FullName -Raw | ConvertFrom-Json

                # Filter by language if specified
                if ($Language -and $data.language -ne $Language) {
                    continue
                }

                # Add tips from this file
                if ($data.tips) {
                    foreach ($tip in $data.tips) {
                        # Add metadata about source
                        $tip | Add-Member -NotePropertyName "sourceFile" -NotePropertyValue $jsonFile.Name -Force
                        $tip | Add-Member -NotePropertyName "category" -NotePropertyValue $data.category -Force
                        $allTips += $tip
                    }
                }
            }
            catch {
                Write-Host "Error loading: $($jsonFile.Name)" -ForegroundColor DarkGray
            }
        }

        if ($allTips.Count -eq 0) {
            Write-Host "No tips found in JSON files" -ForegroundColor DarkGray
            return
        }

        # Select random tip from all available
        $randomTip = $allTips | Get-Random

        # Display tip with minimal styling (bilingual support)
        # Use Language parameter if specified, otherwise use tip's language
        $lang = if ($Language) { $Language } elseif ($randomTip.PSObject.Properties['language']) { $randomTip.language } else { "en" }

        # Labels based on language
        $labels = @{
            concept = if ($lang -eq "cs") { "Pojem" } else { "Concept" }
            brief = if ($lang -eq "cs") { "Co to je" } else { "Brief" }
            example = if ($lang -eq "cs") { "Příklad" } else { "Example" }
            analogy = if ($lang -eq "cs") { "Analogie" } else { "Analogy" }
            category = if ($lang -eq "cs") { "Kategorie" } else { "Category" }
            totalTips = if ($lang -eq "cs") { "Celkem tipů" } else { "Total tips" }
        }

        # ANSI color codes
        $esc = [char]27
        $reset = "$esc[0m"

        # Load theme colors
        if ($Theme -and (Test-Path $Theme)) {
            try {
                $themeData = Get-Content $Theme -Raw | ConvertFrom-Json
                $box = "$esc[$($themeData.colors.box)m"
                $header = "$esc[$($themeData.colors.header)m"
                $conceptLabel = "$esc[$($themeData.colors.conceptLabel)m"
                $conceptValue = "$esc[$($themeData.colors.conceptValue)m"
                $sectionLabel = "$esc[$($themeData.colors.sectionLabel)m"
                $text = "$esc[$($themeData.colors.text)m"
                $separator = "$esc[$($themeData.colors.separator)m"
                $footer = "$esc[$($themeData.colors.footer)m"
            }
            catch {
                Write-Host "Error loading theme, using defaults" -ForegroundColor Yellow
                # Fall back to defaults
                $themeData = $null
                $box = "$esc[94m"
                $header = "$esc[96m"
                $conceptLabel = "$esc[94m"
                $conceptValue = "$esc[97m"
                $sectionLabel = "$esc[2;36m"
                $text = "$esc[37m"
                $separator = "$esc[90m"
                $footer = "$esc[90m"
            }
        }
        else {
            # Default theme colors (use RGB format for gradient support)
            $themeData = @{
                colors = @{
                    box = "38;2;0;200;200"           # Cyan (reversed)
                    header = "38;2;94;156;255"       # Bright blue
                    conceptLabel = "38;2;94;156;255" # Bright blue
                    conceptValue = "38;2;255;255;255" # White
                    sectionLabel = "38;2;94;156;255" # Bright blue (reversed)
                    text = "38;2;220;220;220"        # Light gray
                    separator = "38;2;128;128;128"   # Gray
                    footer = "38;2;128;128;128"      # Gray
                }
            }
            $box = "$esc[94m"
            $header = "$esc[96m"
            $conceptLabel = "$esc[94m"
            $conceptValue = "$esc[97m"
            $sectionLabel = "$esc[2;36m"
            $text = "$esc[37m"
            $separator = "$esc[90m"
            $footer = "$esc[90m"
        }

        Write-Host ""

        # Render header based on style
        if ($HeaderStyle -eq 'd7') {
            # D7: Short dots accent gradient
            $boxRGB = Get-RGBFromAnsi $themeData.colors.box
            $sectionRGB = Get-RGBFromAnsi $themeData.colors.sectionLabel

            if ($boxRGB -and $sectionRGB) {
                $dotsGradient = Get-GradientLine $boxRGB.r $boxRGB.g $boxRGB.b $sectionRGB.r $sectionRGB.g $sectionRGB.b '•' 12
                Write-Host "  ${dotsGradient} ${header}Tip of the Day${reset}"
            } else {
                # Fallback if can't parse RGB
                Write-Host "  ${box}••••••••••••${reset} ${header}Tip of the Day${reset}"
            }
        }
        elseif ($HeaderStyle -eq 'm2') {
            # M2: Centered symmetric gradient
            $boxRGB = Get-RGBFromAnsi $themeData.colors.box
            $sectionRGB = Get-RGBFromAnsi $themeData.colors.sectionLabel

            if ($boxRGB -and $sectionRGB) {
                $leftGradient = Get-GradientLine $boxRGB.r $boxRGB.g $boxRGB.b $sectionRGB.r $sectionRGB.g $sectionRGB.b '•' 15
                $rightGradient = Get-GradientLine $sectionRGB.r $sectionRGB.g $sectionRGB.b $boxRGB.r $boxRGB.g $boxRGB.b '•' 15
                Write-Host "  ${leftGradient} ${header}Tip of the Day${reset} ${rightGradient}"
            } else {
                # Fallback if can't parse RGB
                Write-Host "  ${box}•••••••••••••••${reset} ${header}Tip of the Day${reset} ${box}•••••••••••••••${reset}"
            }
        }
        else {
            # Default: Simple box
            Write-Host "${box}┌─────────────────────────────────────────────────────┐${reset}"
            Write-Host "${box}│${reset} ${header}Tip of the Day${reset}                                      ${box}│${reset}"
            Write-Host "${box}└─────────────────────────────────────────────────────┘${reset}"
        }

        Write-Host ""
        Write-Host "  ${conceptLabel}$($labels.concept):${reset} ${conceptValue}$($randomTip.concept)${reset}"
        Write-Host ""
        Write-Host "  ${sectionLabel}$($labels.brief):${reset}"
        Write-Host "  ${text}$($randomTip.brief)${reset}"
        Write-Host ""
        Write-Host "  ${sectionLabel}$($labels.example):${reset}"
        Write-Host "  ${text}$($randomTip.example)${reset}"
        Write-Host ""
        Write-Host "  ${sectionLabel}$($labels.analogy):${reset}"
        Write-Host "  ${text}$($randomTip.analogy)${reset}"
        Write-Host ""
        Write-Host "  ${separator}───────────────────────────────────────────────────${reset}"
        Write-Host "  ${footer}$($randomTip.category) • $($labels.totalTips): $($allTips.Count)${reset}"
        Write-Host ""
    }
    catch {
        Write-Host "Error loading tips: $_" -ForegroundColor Red
    }
}

# Automatically display tip on import (comment out if you want to call manually)
# Show-DailyTip
