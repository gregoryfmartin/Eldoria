using namespace System
using namespace System.Collections.Generic

Set-StrictMode -Version Latest





###############################################################################
#
# UI BATTLE ENEMY SQUAD PANEL
#
# TOP-LEFT BATTLE PANEL DISPLAYING UP TO 6 HOMOGENEOUS ENEMIES WITH HP,
# STATUS AILMENT BADGES, AND ACTIVE/TARGET HIGHLIGHTING.
#
###############################################################################

Class UIBattleEnemySquadPanel : UIPanel {
    Static [Int]$WindowLTRow    = 1
    Static [Int]$WindowLTColumn = 1
    Static [Int]$WindowRBRow    = 17
    Static [Int]$WindowRBColumn = 41
    Static [Int]$MaxEnemyRows   = 6

    [UILabel]$HeaderLabel
    [UILabel[]]$EnemyLabels
    [String[]]$CachedRowText
    [TrueColor[]]$CachedRowColor
    [String]$CachedTitle
    [TrueColor]$CachedBorderColor

    UIBattleEnemySquadPanel() : base() {
        $this.LeftTop = [ATCoordinates]::new(
            [UIBattleEnemySquadPanel]::WindowLTRow,
            [UIBattleEnemySquadPanel]::WindowLTColumn
        )
        $this.RightBottom = [ATCoordinates]::new(
            [UIBattleEnemySquadPanel]::WindowRBRow,
            [UIBattleEnemySquadPanel]::WindowRBColumn
        )

        $this.UpdateDimensions()
        $this.SetupTitle('Enemies', [ColorLibrary]::TextColor)

        $this.HeaderLabel = [UILabel]::new(
            '  # Enemy        HP        St',
            [ATCoordinates]::new(2, 3),
            [ColorLibrary]::AppleCyanLight
        )
        $this.UiElementListing[0] = $this.HeaderLabel

        $this.EnemyLabels    = New-Object 'UILabel[]' ([Int32]([UIBattleEnemySquadPanel]::MaxEnemyRows))
        $this.CachedRowText  = New-Object 'String[]' ([Int32]([UIBattleEnemySquadPanel]::MaxEnemyRows))
        $this.CachedRowColor = New-Object 'TrueColor[]' ([Int32]([UIBattleEnemySquadPanel]::MaxEnemyRows))
        $this.CachedTitle    = 'Enemies'
        $this.CachedBorderColor = [ColorLibrary]::WindowBorderActiveColor

        For([Int]$Idx = 0; $Idx -LT [UIBattleEnemySquadPanel]::MaxEnemyRows; $Idx++) {
            [Int]$RowCoord        = 4 + ($Idx * 2)
            [UILabel]$RowLabel    = [UILabel]::new('', [ATCoordinates]::new($RowCoord, 3), [ColorLibrary]::UILabelActive)
            $this.EnemyLabels[$Idx]    = $RowLabel
            $this.CachedRowText[$Idx]  = ''
            $this.CachedRowColor[$Idx] = [ColorLibrary]::UILabelActive
            $this.UiElementListing[($Idx + 1)] = $RowLabel
        }
    }

    [Void]SyncWithManager(
        [BattleManager]$Manager
    ) {
        If($null -EQ $Manager) {
            Return
        }

        [String]$NextTitle = "Enemies (R$($Manager.RoundCounter))"

        If($NextTitle -NE $this.CachedTitle) {
            $this.CachedTitle = $NextTitle

            $this.SetupTitle($NextTitle, [ColorLibrary]::TextColor)
        }

        [TrueColor]$NextBorderColor = [ColorLibrary]::WindowBorderActiveColor
        [String]$StateName          = $Manager.GetCurrentStateName()

        If(($StateName -EQ [SMBattleStateMachine]::StatePlayerInput) -AND ($Manager.IsSelectingTarget -EQ $true)) {
            [List[Entity]]$ValidTargets = $Manager.GetValidTargetsForPendingAction()

            If(($ValidTargets.Count -GT 0) -AND ($ValidTargets[0] -IS [EnemyEntity])) {
                $NextBorderColor = [ColorLibrary]::BattleBorderTargetHighlight
            }
        } Elseif(($null -NE $Manager.ActiveActor) -AND ($Manager.ActiveActor -IS [EnemyEntity])) {
            $NextBorderColor = [ColorLibrary]::BattleBorderActiveTurn
        }

        If([Object]::ReferenceEquals($NextBorderColor, $this.CachedBorderColor) -EQ $false) {
            $this.CachedBorderColor = $NextBorderColor

            $this.SetBorderColor($NextBorderColor)
        }

        For([Int]$Idx = 0; $Idx -LT [UIBattleEnemySquadPanel]::MaxEnemyRows; $Idx++) {
            [UILabel]$Label        = $this.EnemyLabels[$Idx]
            [String]$FormattedText = ''
            [TrueColor]$RowColor   = [ColorLibrary]::UILabelActive

            If($Idx -LT $Manager.EnemySquad.Count) {
                [EnemyEntity]$Enemy   = $Manager.EnemySquad[$Idx]
                [Boolean]$IsTarget    = ($null -NE $Manager.HighlightedTarget) -AND ([Object]::ReferenceEquals($Manager.HighlightedTarget, $Enemy) -EQ $true)
                [Boolean]$IsActor     = ($null -NE $Manager.ActiveActor) -AND ([Object]::ReferenceEquals($Manager.ActiveActor, $Enemy) -EQ $true)
                [String]$PrefixGlyph  = $IsTarget ? '>' : ($IsActor ? '*' : ' ')
                [String]$NameCol      = $Enemy.Name.PadRight(12)

                If($NameCol.Length -GT 12) {
                    $NameCol = $NameCol.Substring(0, 12)
                }

                [String]$HpCol = "$($Enemy.GetCurrentHp().ToString().PadLeft(3, ' '))/$($Enemy.GetMaxHp().ToString().PadLeft(3, ' '))"
                [String]$Badge = ($Enemy.IsAlive() -EQ $false) ? '[KO]' : $Enemy.GetAilmentBadge()

                $FormattedText = "$($PrefixGlyph) $($Idx + 1). $($NameCol) $($HpCol) $($Badge)".TrimEnd()

                If($FormattedText.Length -GT 37) {
                    $FormattedText = $FormattedText.Substring(0, 37)
                }

                If($IsTarget -EQ $true) {
                    $RowColor = [ColorLibrary]::BattleBorderTargetHighlight
                } Elseif($IsActor -EQ $true) {
                    $RowColor = [ColorLibrary]::BattleBorderActiveTurn
                } Elseif($Enemy.IsAlive() -EQ $false) {
                    $RowColor = [ColorLibrary]::BattleBorderDefeated
                } Else {
                    $RowColor = [ColorLibrary]::UILabelActive
                }
            }

            If($FormattedText -NE $this.CachedRowText[$Idx]) {
                $this.CachedRowText[$Idx] = $FormattedText

                $Label.SetText($FormattedText)
            }

            If([Object]::ReferenceEquals($RowColor, $this.CachedRowColor[$Idx]) -EQ $false) {
                $this.CachedRowColor[$Idx] = $RowColor

                $Label.SetActiveColor($RowColor)
            }
        }
    }
}
