using namespace System

Set-StrictMode -Version Latest





###############################################################################
#
# ENTITY STAT
#
# ENCAPSULATES A NUMERIC COMBAT ATTRIBUTE BACKED BY CLAMPABLEINT, SUPPORTING
# TEMPORARY ROUND-BOUND AUGMENTS AND HEALTH THRESHOLD EVALUATION.
#
###############################################################################

Class EntityStat {
    Static [Double]$CautionThreshold = 0.60
    Static [Double]$DangerThreshold  = 0.30

    [StatId]$Id
    [ClampableInt]$Counter
    [Int]$UnaugmentedValue
    [Int]$UnaugmentedCeiling
    [Int]$BaseAugmentValue
    [Int]$MaxAugmentValue
    [Int]$AugmentTurnDuration
    [Boolean]$AugmentActive

    EntityStat() {
        $this.Initialize([StatId]::HitPoints, 1, 1)
    }

    EntityStat(
        [StatId]$Id,
        [Int]$BaseValue,
        [Int]$MaxValue
    ) {
        $this.Initialize($Id, $BaseValue, $MaxValue)
    }

    [Void]Initialize(
        [StatId]$Id,
        [Int]$BaseValue,
        [Int]$MaxValue
    ) {
        [Int]$SafeMax  = [Math]::Max(1, $MaxValue)
        [Int]$SafeBase = [Math]::Clamp($BaseValue, 0, $SafeMax)

        $this.Id                  = $Id
        $this.Counter             = [ClampableInt]::new($SafeBase, 0, $SafeMax)
        $this.UnaugmentedValue    = $SafeBase
        $this.UnaugmentedCeiling  = $SafeMax
        $this.BaseAugmentValue    = 0
        $this.MaxAugmentValue     = 0
        $this.AugmentTurnDuration = 0
        $this.AugmentActive       = $false
    }

    [Void]ApplyAugment(
        [Int]$BaseDelta,
        [Int]$MaxDelta,
        [Int]$Turns
    ) {
        If($this.AugmentActive -EQ $true) {
            $this.ClearAugment()
        }

        $this.UnaugmentedValue    = $this.Counter.Value
        $this.UnaugmentedCeiling  = $this.Counter.Ceiling
        $this.BaseAugmentValue    = $BaseDelta
        $this.MaxAugmentValue     = $MaxDelta
        $this.AugmentTurnDuration = [Math]::Max(1, $Turns)
        $this.AugmentActive       = $true

        [Int]$EffectiveMaxDelta = ($MaxDelta -NE 0) ? $MaxDelta : (($BaseDelta -GT 0) ? $BaseDelta : 0)
        [Int]$NewCeiling        = [Math]::Max(1, ($this.UnaugmentedCeiling + $EffectiveMaxDelta))
        [Int]$NewValue          = [Math]::Clamp(($this.UnaugmentedValue + $BaseDelta), 1, $NewCeiling)

        $this.Counter.Ceiling = $NewCeiling
        $this.Counter.SetValue($NewValue)
    }

    [Void]ClearAugment() {
        If($this.AugmentActive -EQ $false) {
            Return
        }

        $this.Counter.Ceiling = $this.UnaugmentedCeiling

        $this.Counter.SetValue($this.UnaugmentedValue)

        $this.BaseAugmentValue    = 0
        $this.MaxAugmentValue     = 0
        $this.AugmentTurnDuration = 0
        $this.AugmentActive       = $false
    }

    [Void]TickRoundEnd() {
        If(($this.AugmentActive -EQ $true) -AND ($this.AugmentTurnDuration -GT 0)) {
            $this.AugmentTurnDuration--

            If($this.AugmentTurnDuration -LE 0) {
                $this.ClearAugment()
            }
        }
    }

    [Boolean]IsBuffed() {
        Return (($this.AugmentActive -EQ $true) -AND ($this.BaseAugmentValue -GT 0))
    }

    [Boolean]IsDebuffed() {
        Return (($this.AugmentActive -EQ $true) -AND ($this.BaseAugmentValue -LT 0))
    }

    [StatNumberState]GetHealthThresholdState() {
        If($this.Counter.Ceiling -LE 0) {
            Return [StatNumberState]::Danger
        }

        [Double]$Ratio = ([Double]$this.Counter.Value) / ([Double]$this.Counter.Ceiling)

        If($Ratio -LE [EntityStat]::DangerThreshold) {
            Return [StatNumberState]::Danger
        } Elseif($Ratio -LE [EntityStat]::CautionThreshold) {
            Return [StatNumberState]::Caution
        }

        Return [StatNumberState]::Normal
    }
}
