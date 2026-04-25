# Daily Tips for PowerShell

Display random educational tips when PowerShell starts. Supports multiple categories, languages, and color themes from JSON files.

## Installation

```powershell
# Create directory structure
New-Item -ItemType Directory -Path "$HOME\Documents\PowerShell\Scripts\tips" -Force
New-Item -ItemType Directory -Path "$HOME\Documents\PowerShell\Scripts\themes" -Force

# Copy script
Copy-Item "Show-DailyTip.ps1" "$HOME\Documents\PowerShell\Scripts\"

# Copy tip files
Copy-Item "tips\*.json" "$HOME\Documents\PowerShell\Scripts\tips\"

# Copy theme files
Copy-Item "themes\*.json" "$HOME\Documents\PowerShell\Scripts\themes\" -Force

# Add to PowerShell profile
notepad $PROFILE
```

Add to your profile:
```powershell
$dailyTipPath = "$HOME\Documents\PowerShell\Scripts"
if (Test-Path "$dailyTipPath\Show-DailyTip.ps1") {
    . "$dailyTipPath\Show-DailyTip.ps1"
}
```

By default, automatic display is disabled. Call manually when needed.

## Current Categories

All categories available in both English and Czech:

- Machine Learning & AI
- Transformers & Deep Learning
- Python Programming
- Git & Version Control

## JSON Format

```json
{
  "category": "Category Name",
  "language": "en",
  "tips": [
    {
      "concept": "Concept Name",
      "brief": "Short explanation",
      "example": "Concrete example",
      "analogy": "Real-world comparison"
    }
  ]
}
```

## Adding Tips

Create a new JSON file in the `tips/` folder following the format above. The script automatically loads all JSON files.

## Usage

```powershell
# Show random tip
Show-DailyTip

# Filter by language
Show-DailyTip -Language 'en'
Show-DailyTip -Language 'cs'

# Apply theme
Show-DailyTip -Theme "$dailyTipPath\themes\catppuccin-dark.json"

# Change header style (default, d7, m2)
Show-DailyTip -HeaderStyle 'd7'

# Combine options
Show-DailyTip -Language 'cs' -Theme "$dailyTipPath\themes\nord-light.json"

# List available themes
Show-DailyTip -ShowThemes
```

## Themes

8 themes available (dark/light variants):
- **default** - Standard blue
- **nord** - Cool arctic blue/pink
- **catppuccin** - Warm pink/peach
- **monokai** - Vibrant green/orange

Themes stored in `themes/` directory. View color palettes with `-ShowThemes` or preview all themes in your browser: [themes/color-preview.html](themes/color-preview.html)
