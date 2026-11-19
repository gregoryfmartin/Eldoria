using namespace System
using namespace System.Collections.Generic

Set-StrictMode -Version Latest





###############################################################################
#
# UI WORLD MESSAGE PANEL
#
# BOTTOM NAVIGATION PANEL HOSTING A 3-LINE SCROLLING MESSAGE LOG, TILE CONTEXT
# PROMPT, AND EXPLORATION KEYBIND INSTRUCTIONS.
#
###############################################################################

Class UIWorldMessagePanel : UIPanel {
    Static [Int]$WindowLTRow     = 24
    Static [Int]$WindowLTColumn  = 1
    Static [Int]$WindowRBRow     = 30
    Static [Int]$WindowRBColumn  = 80
    Static [Int]$MaxVisibleLines = 3
    Static [Int]$MaxLineLength   = 76
    Static [Int]$MaxHistoryCount = 60

    [UILabel[]]$LogLabels
    [UILabel]$ContextHintLabel
    [UILabel]$KeybindLabel
    [List[Hashtable]]$MessageHistory
    [String[]]$CachedLines
    [TrueColor[]]$CachedColors
    [String]$CachedHintText
    [TrueColor]$CachedHintColor

    UIWorldMessagePanel() : base() {
        $this.LeftTop = [ATCoordinates]::new(
            [UIWorldMessagePanel]::WindowLTRow,
            [UIWorldMessagePanel]::WindowLTColumn
        )
        $this.RightBottom = [ATCoordinates]::new(
            [UIWorldMessagePanel]::WindowRBRow,
            [UIWorldMessagePanel]::WindowRBColumn
        )

        $this.UpdateDimensions()
        $this.SetupTitle('Adventure Log', [ColorLibrary]::TextColor)

        $this.LogLabels       = New-Object 'UILabel[]' ([Int32]([UIWorldMessagePanel]::MaxVisibleLines))
        $this.CachedLines     = New-Object 'String[]' ([Int32]([UIWorldMessagePanel]::MaxVisibleLines))
        $this.CachedColors    = New-Object 'TrueColor[]' ([Int32]([UIWorldMessagePanel]::MaxVisibleLines))
        $this.MessageHistory  = [List[Hashtable]]::new()
        $this.CachedHintText  = ''
        $this.CachedHintColor = [ColorLibrary]::AppleYellowLight

        For([Int]$Idx = 0; $Idx -LT [UIWorldMessagePanel]::MaxVisibleLines; $Idx++) {
            [Int]$RowCoord               = 25 + $Idx
            [UILabel]$LineLabel          = [UILabel]::new('', [ATCoordinates]::new($RowCoord, 3), [ColorLibrary]::UILabelActive)
            $this.LogLabels[$Idx]        = $LineLabel
            $this.CachedLines[$Idx]      = ''
            $this.CachedColors[$Idx]     = [ColorLibrary]::UILabelActive
            $this.UiElementListing[$Idx] = $LineLabel
        }

        $this.ContextHintLabel = [UILabel]::new('', [ATCoordinates]::new(28, 3), [ColorLibrary]::AppleYellowLight)
        $this.KeybindLabel     = [UILabel]::new(
            'Arrows: Move | Enter: Enter/Use POI | L: Examine | M: World Setup',
            [ATCoordinates]::new(29, 3),
            [ColorLibrary]::AppleCyanLight
        )

        $this.UiElementListing[3] = $this.ContextHintLabel
        $this.UiElementListing[4] = $this.KeybindLabel
    }

    [String]FitText(
        [String]$Text
    ) {
        If([String]::IsNullOrEmpty($Text) -EQ $true) {
            Return ''
        }

        If($Text.Length -GT [UIWorldMessagePanel]::MaxLineLength) {
            Return $Text.Substring(0, [UIWorldMessagePanel]::MaxLineLength)
        }

        Return $Text
    }

    [List[String]]WrapMessage(
        [String]$Text
    ) {
        [List[String]]$Result = [List[String]]::new()

        If([String]::IsNullOrEmpty($Text) -EQ $true) {
            Return $Result
        }

        [Int]$MaxLen    = [UIWorldMessagePanel]::MaxLineLength
        [String]$Remain = $Text.Trim()

        While($Remain.Length -GT $MaxLen) {
            [Int]$SplitIdx = $Remain.LastIndexOf(' ', $MaxLen)

            If($SplitIdx -LE 0) {
                $SplitIdx = $MaxLen
            }

            $Result.Add($Remain.Substring(0, $SplitIdx).TrimEnd())

            $Remain = $Remain.Substring($SplitIdx).TrimStart()
        }

        If($Remain.Length -GT 0) {
            $Result.Add($Remain)
        }

        Return $Result
    }

    [Void]PushMessage(
        [String]$Text,
        [TrueColor]$Color
    ) {
        If([String]::IsNullOrEmpty($Text) -EQ $true) {
            Return
        }

        [TrueColor]$SafeColor = ($null -EQ $Color) ? [ColorLibrary]::UILabelActive : $Color
        [List[String]]$Chunks = $this.WrapMessage($Text)

        Foreach($Chunk in $Chunks) {
            $this.MessageHistory.Add(@{
                Text  = $Chunk
                Color = $SafeColor
            })
        }

        While($this.MessageHistory.Count -GT [UIWorldMessagePanel]::MaxHistoryCount) {
            $this.MessageHistory.RemoveAt(0)
        }

        $this.RefreshLogLabels()
    }

    [Void]ClearMessages() {
        $this.MessageHistory.Clear()
        $this.RefreshLogLabels()
    }

    [Void]RefreshLogLabels() {
        [Int]$StartIdx = [Math]::Max(0, ($this.MessageHistory.Count - [UIWorldMessagePanel]::MaxVisibleLines))

        For([Int]$Slot = 0; $Slot -LT [UIWorldMessagePanel]::MaxVisibleLines; $Slot++) {
            [Int]$EntryIdx        = $StartIdx + $Slot
            [UILabel]$Label       = $this.LogLabels[$Slot]
            [String]$NextText     = ''
            [TrueColor]$NextColor = [ColorLibrary]::UILabelActive

            If($EntryIdx -LT $this.MessageHistory.Count) {
                $NextText  = [String]$this.MessageHistory[$EntryIdx]['Text']
                $NextColor = $this.MessageHistory[$EntryIdx]['Color'] -AS [TrueColor]
            }

            If($NextText -NE $this.CachedLines[$Slot]) {
                $this.CachedLines[$Slot] = $NextText

                $Label.SetText($NextText)
            }

            If([Object]::ReferenceEquals($NextColor, $this.CachedColors[$Slot]) -EQ $false) {
                $this.CachedColors[$Slot] = $NextColor

                $Label.SetActiveColor($NextColor)
            }
        }
    }

    [Void]SetContextHint(
        [String]$Text,
        [TrueColor]$Color
    ) {
        [String]$NextText     = $this.FitText($Text)
        [TrueColor]$NextColor = ($null -EQ $Color) ? [ColorLibrary]::AppleYellowLight : $Color

        If($NextText -NE $this.CachedHintText) {
            $this.CachedHintText = $NextText

            $this.ContextHintLabel.SetText($NextText)
        }

        If([Object]::ReferenceEquals($NextColor, $this.CachedHintColor) -EQ $false) {
            $this.CachedHintColor = $NextColor

            $this.ContextHintLabel.SetActiveColor($NextColor)
        }
    }
}
