using namespace System
using namespace System.Collections.Generic

Set-StrictMode -Version Latest





###############################################################################
#
# UI BATTLE LOG PANEL
#
# BOTTOM-RIGHT BATTLE PANEL DISPLAYING WRAPPED SCROLLING COMBAT LOG LINES AND
# GLOBAL BATTLE TESTER SHORTCUTS.
#
###############################################################################

Class UIBattleLogPanel : UIPanel {
    Static [Int]$WindowLTRow    = 27
    Static [Int]$WindowLTColumn = 35
    Static [Int]$WindowRBRow    = 39
    Static [Int]$WindowRBColumn = 80
    Static [Int]$MaxVisibleRows = 10
    Static [Int]$MaxLineLength  = 42

    [UILabel[]]$LogLabels
    [UILabel]$ShortcutLabel
    [String[]]$CachedLines
    [TrueColor[]]$CachedColors
    [Int]$LastSyncedLogCount

    UIBattleLogPanel() : base() {
        $this.LeftTop = [ATCoordinates]::new(
            [UIBattleLogPanel]::WindowLTRow,
            [UIBattleLogPanel]::WindowLTColumn
        )
        $this.RightBottom = [ATCoordinates]::new(
            [UIBattleLogPanel]::WindowRBRow,
            [UIBattleLogPanel]::WindowRBColumn
        )

        $this.UpdateDimensions()
        $this.SetupTitle('Battle Log', [ColorLibrary]::TextColor)

        $this.LogLabels          = New-Object 'UILabel[]' ([Int32]([UIBattleLogPanel]::MaxVisibleRows))
        $this.CachedLines        = New-Object 'String[]' ([Int32]([UIBattleLogPanel]::MaxVisibleRows))
        $this.CachedColors       = New-Object 'TrueColor[]' ([Int32]([UIBattleLogPanel]::MaxVisibleRows))
        $this.LastSyncedLogCount = -1

        For([Int]$Idx = 0; $Idx -LT [UIBattleLogPanel]::MaxVisibleRows; $Idx++) {
            [Int]$RowCoord        = 28 + $Idx
            [UILabel]$LineLabel   = [UILabel]::new('', [ATCoordinates]::new($RowCoord, 37), [ColorLibrary]::UILabelActive)
            $this.LogLabels[$Idx]    = $LineLabel
            $this.CachedLines[$Idx]  = ''
            $this.CachedColors[$Idx] = [ColorLibrary]::UILabelActive
            $this.UiElementListing[$Idx] = $LineLabel
        }

        $this.ShortcutLabel = [UILabel]::new(
            '[Space] Step  [Bksp] Undo  [F2] Setup',
            [ATCoordinates]::new(38, 37),
            [ColorLibrary]::AppleCyanLight
        )
        $this.UiElementListing[[UIBattleLogPanel]::MaxVisibleRows] = $this.ShortcutLabel
    }

    [List[String]]WrapMessage(
        [String]$Text
    ) {
        [List[String]]$Result = [List[String]]::new()

        If([String]::IsNullOrEmpty($Text) -EQ $true) {
            Return $Result
        }

        [Int]$MaxLen    = [UIBattleLogPanel]::MaxLineLength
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

    [TrueColor]ResolveLogColor(
        [String]$Text
    ) {
        If([String]::IsNullOrEmpty($Text) -EQ $true) {
            Return [ColorLibrary]::UILabelActive
        }

        If(($Text -MATCH 'VICTORY|restoring') -EQ $true) {
            Return [ColorLibrary]::BattleHpSafe
        } Elseif(($Text -MATCH 'DEFEAT|defeated|poison|succumbed') -EQ $true) {
            Return [ColorLibrary]::BattleHpDanger
        } Elseif(($Text -MATCH '--- Round') -EQ $true) {
            Return [ColorLibrary]::BattleBorderActiveTurn
        } Elseif(($Text -MATCH 'CRIT!|WEAK!') -EQ $true) {
            Return [ColorLibrary]::AppleYellowLight
        }

        Return [ColorLibrary]::UILabelActive
    }

    [Void]SyncWithManager(
        [BattleManager]$Manager
    ) {
        If($null -EQ $Manager) {
            Return
        }

        If($Manager.CombatLog.Count -EQ $this.LastSyncedLogCount) {
            Return
        }

        $this.LastSyncedLogCount = $Manager.CombatLog.Count

        [List[Hashtable]]$WrappedEntries = [List[Hashtable]]::new()

        Foreach($RawLine in $Manager.CombatLog) {
            [TrueColor]$LineColor     = $this.ResolveLogColor($RawLine)
            [List[String]]$Chunks     = $this.WrapMessage($RawLine)

            Foreach($Chunk in $Chunks) {
                $WrappedEntries.Add(@{
                    Text  = $Chunk
                    Color = $LineColor
                })
            }
        }

        [Int]$StartIdx = [Math]::Max(0, ($WrappedEntries.Count - [UIBattleLogPanel]::MaxVisibleRows))

        For([Int]$Slot = 0; $Slot -LT [UIBattleLogPanel]::MaxVisibleRows; $Slot++) {
            [Int]$EntryIdx        = $StartIdx + $Slot
            [UILabel]$Label       = $this.LogLabels[$Slot]
            [String]$NextText     = ''
            [TrueColor]$NextColor = [ColorLibrary]::UILabelActive

            If($EntryIdx -LT $WrappedEntries.Count) {
                $NextText  = [String]$WrappedEntries[$EntryIdx]['Text']
                $NextColor = $WrappedEntries[$EntryIdx]['Color'] -AS [TrueColor]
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
}
