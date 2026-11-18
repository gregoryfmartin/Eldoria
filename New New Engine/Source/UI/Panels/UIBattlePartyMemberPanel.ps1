using namespace System

Set-StrictMode -Version Latest





###############################################################################
#
# UI BATTLE PARTY MEMBER PANEL
#
# COMPACT PARTY MEMBER STATUS CARD DISPLAYING AFFINITY, HP PROGRESS BAR,
# EFFECTIVE STATS, STATUS AILMENTS, AND QUEUED ACTION SUMMARY.
#
###############################################################################

Class UIBattlePartyMemberPanel : UIPanel {
    Static [Int]$PanelTopRow    = 18
    Static [Int]$PanelBottomRow = 26
    Static [Int]$PanelWidth     = 20

    [Int]$SlotIndex
    [PlayerEntity]$BoundMember
    [UIProgressBar]$HpBar
    [UILabel]$HpTextLabel
    [UILabel]$StatsRow1Label
    [UILabel]$StatsRow2Label
    [UILabel]$ActionLabel
    [UILabel]$TargetLabel
    [String]$CachedTitle
    [String]$CachedHpText
    [String]$CachedStats1
    [String]$CachedStats2
    [String]$CachedActionText
    [String]$CachedTargetText
    [TrueColor]$CachedBorderColor
    [TrueColor]$CachedBarColor

    UIBattlePartyMemberPanel(
        [Int]$SlotIndex
    ) : base() {
        [Int]$SafeSlot     = [Math]::Clamp($SlotIndex, 0, 3)
        [Int]$LeftCol      = 1 + ($SafeSlot * [UIBattlePartyMemberPanel]::PanelWidth)
        [Int]$RightCol     = $LeftCol + [UIBattlePartyMemberPanel]::PanelWidth - 1
        [Int]$ContentCol   = $LeftCol + 2
        $this.SlotIndex    = $SafeSlot
        $this.BoundMember  = $null
        $this.LeftTop      = [ATCoordinates]::new([UIBattlePartyMemberPanel]::PanelTopRow, $LeftCol)
        $this.RightBottom  = [ATCoordinates]::new([UIBattlePartyMemberPanel]::PanelBottomRow, $RightCol)

        $this.UpdateDimensions()
        $this.SetupTitle("Member $($SafeSlot + 1)", [ColorLibrary]::TextColor)

        $this.HpBar = [UIProgressBar]::new(
            [ATCoordinates]::new(19, $ContentCol),
            0,
            0,
            100,
            14
        )
        $this.HpBar.ShowNumericText = $false

        $this.HpTextLabel    = [UILabel]::new('', [ATCoordinates]::new(20, $ContentCol), [ColorLibrary]::UILabelActive)
        $this.StatsRow1Label = [UILabel]::new('', [ATCoordinates]::new(21, $ContentCol), [ColorLibrary]::UILabelActive)
        $this.StatsRow2Label = [UILabel]::new('', [ATCoordinates]::new(22, $ContentCol), [ColorLibrary]::UILabelActive)
        $this.ActionLabel    = [UILabel]::new('', [ATCoordinates]::new(23, $ContentCol), [ColorLibrary]::AppleCyanLight)
        $this.TargetLabel    = [UILabel]::new('', [ATCoordinates]::new(24, $ContentCol), [ColorLibrary]::TextColor)

        $this.UiElementListing[0] = $this.HpBar
        $this.UiElementListing[1] = $this.HpTextLabel
        $this.UiElementListing[2] = $this.StatsRow1Label
        $this.UiElementListing[3] = $this.StatsRow2Label
        $this.UiElementListing[4] = $this.ActionLabel
        $this.UiElementListing[5] = $this.TargetLabel

        $this.CachedTitle       = ''
        $this.CachedHpText      = ''
        $this.CachedStats1      = ''
        $this.CachedStats2      = ''
        $this.CachedActionText  = ''
        $this.CachedTargetText  = ''
        $this.CachedBorderColor = [ColorLibrary]::WindowBorderActiveColor
        $this.CachedBarColor    = [ColorLibrary]::BattleHpSafe
    }

    [Void]BindMember(
        [PlayerEntity]$Member
    ) {
        $this.BoundMember = $Member

        If($null -NE $Member) {
            $this.HpBar.BindValue($Member.Stats[[StatId]::HitPoints].Counter)
        } Else {
            $this.HpBar.BindValue($null)
        }

        $this.CachedTitle      = ''
        $this.CachedHpText     = ''
        $this.CachedStats1     = ''
        $this.CachedStats2     = ''
        $this.CachedActionText = ''
        $this.CachedTargetText = ''
    }

    [String]FitText(
        [String]$Text
    ) {
        If([String]::IsNullOrEmpty($Text) -EQ $true) {
            Return ''
        }

        If($Text.Length -GT 16) {
            Return $Text.Substring(0, 16)
        }

        Return $Text
    }

    [Void]SyncWithManager(
        [BattleManager]$Manager
    ) {
        If($null -EQ $this.BoundMember) {
            Return
        }

        [PlayerEntity]$Member = $this.BoundMember
        [String]$Glyph        = [BattleAction]::GetTypeGlyph($Member.Affinity)
        [String]$NextTitle    = $this.FitText("$($Glyph) $($Member.Name)")

        If($NextTitle -NE $this.CachedTitle) {
            $this.CachedTitle = $NextTitle

            $this.SetupTitle($NextTitle, $Member.NameColor)
        }

        [StatNumberState]$HpState = $Member.Stats[[StatId]::HitPoints].GetHealthThresholdState()
        [TrueColor]$NextBarColor = [ColorLibrary]::BattleHpSafe

        If($HpState -EQ [StatNumberState]::Danger) {
            $NextBarColor = [ColorLibrary]::BattleHpDanger
        } Elseif($HpState -EQ [StatNumberState]::Caution) {
            $NextBarColor = [ColorLibrary]::BattleHpCaution
        }

        If([Object]::ReferenceEquals($NextBarColor, $this.CachedBarColor) -EQ $false) {
            $this.CachedBarColor    = $NextBarColor
            $this.HpBar.FilledColor = $NextBarColor
            $this.HpBar.Dirty       = $true
        }

        [String]$Badge      = ($Member.IsAlive() -EQ $false) ? '[KO]' : $Member.GetAilmentBadge()
        [String]$NextHpText = $this.FitText("HP:$($Member.GetCurrentHp())/$($Member.GetMaxHp()) $($Badge)".TrimEnd())

        If($NextHpText -NE $this.CachedHpText) {
            $this.CachedHpText = $NextHpText

            $this.HpTextLabel.SetText($NextHpText)
        }

        [String]$NextStats1 = $this.FitText("ATK:$($Member.GetEffectiveStat([StatId]::Attack)) DEF:$($Member.GetEffectiveStat([StatId]::Defense))")
        [String]$NextStats2 = $this.FitText("MAT:$($Member.GetEffectiveStat([StatId]::MagicAttack)) SPD:$($Member.GetEffectiveStat([StatId]::Speed))")

        If($NextStats1 -NE $this.CachedStats1) {
            $this.CachedStats1 = $NextStats1

            $this.StatsRow1Label.SetText($NextStats1)
        }

        If($NextStats2 -NE $this.CachedStats2) {
            $this.CachedStats2 = $NextStats2

            $this.StatsRow2Label.SetText($NextStats2)
        }

        [String]$NextAction = ''
        [String]$NextTarget = ''

        If($Member.IsAlive() -EQ $false) {
            $NextAction = 'Defeated'
            $NextTarget = ''
        } Elseif($null -NE $Manager) {
            [String]$QueuedText = $Manager.GetQueuedActionSummary($Member)

            If($QueuedText.Length -GT 0) {
                [String[]]$Parts = $QueuedText -SPLIT ' -> '
                $NextAction      = $this.FitText("Act: $($Parts[0])")
                $NextTarget      = ($Parts.Length -GT 1) ? $this.FitText("Tgt: $($Parts[1])") : ''
            } Elseif(($Manager.GetCurrentStateName() -EQ [SMBattleStateMachine]::StatePlayerInput) -AND ([Object]::ReferenceEquals($Manager.GetCurrentInputMember(), $Member) -EQ $true)) {
                $NextAction = 'Selecting...'
            } Else {
                $NextAction = 'Waiting'
            }
        }

        If($NextAction -NE $this.CachedActionText) {
            $this.CachedActionText = $NextAction

            $this.ActionLabel.SetText($NextAction)
        }

        If($NextTarget -NE $this.CachedTargetText) {
            $this.CachedTargetText = $NextTarget

            $this.TargetLabel.SetText($NextTarget)
        }

        [TrueColor]$NextBorderColor = [ColorLibrary]::WindowBorderActiveColor

        If($Member.IsAlive() -EQ $false) {
            $NextBorderColor = [ColorLibrary]::BattleBorderDefeated
        } Elseif($null -NE $Manager) {
            [Boolean]$IsHighlightTarget = ($null -NE $Manager.HighlightedTarget) -AND ([Object]::ReferenceEquals($Manager.HighlightedTarget, $Member) -EQ $true)
            [Boolean]$IsTurnOwner       = ($null -NE $Manager.ActiveActor) -AND ([Object]::ReferenceEquals($Manager.ActiveActor, $Member) -EQ $true)

            If($IsHighlightTarget -EQ $true) {
                $NextBorderColor = [ColorLibrary]::BattleBorderTargetHighlight
            } Elseif($IsTurnOwner -EQ $true) {
                $NextBorderColor = [ColorLibrary]::BattleBorderActiveTurn
            }
        }

        If([Object]::ReferenceEquals($NextBorderColor, $this.CachedBorderColor) -EQ $false) {
            $this.CachedBorderColor = $NextBorderColor

            $this.SetBorderColor($NextBorderColor)
        }
    }
}
