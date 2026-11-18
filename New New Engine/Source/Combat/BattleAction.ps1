using namespace System

Set-StrictMode -Version Latest





###############################################################################
#
# BATTLE ACTION
#
# DESCRIBES AN ACTION THAT AN ENTITY CAN EQUIP AND EXECUTE IN COMBAT, WITH
# POKEMON-STYLE LIMITED USES TRACKED VIA CLAMPABLEINT AND SCHOOL ALIGNMENT.
#
###############################################################################

Class BattleAction {
    [String]$Id
    [String]$Name
    [String]$Description
    [BattleActionType]$Type
    [BattleTargetScope]$TargetScope
    [ClampableInt]$Uses
    [Int]$EffectValue
    [Double]$Chance
    [StatId]$TargetStat
    [Int]$AugmentDuration
    [StatusAilment]$InflictedAilment

    BattleAction() {
        $this.Id               = ''
        $this.Name             = ''
        $this.Description      = ''
        $this.Type             = [BattleActionType]::Physical
        $this.TargetScope      = [BattleTargetScope]::EnemySingle
        $this.Uses             = [ClampableInt]::new(10, 0, 10)
        $this.EffectValue      = 0
        $this.Chance           = 1.0
        $this.TargetStat       = [StatId]::Attack
        $this.AugmentDuration  = 0
        $this.InflictedAilment = [StatusAilment]::None
    }

    BattleAction(
        [BattleAction]$CopyFrom
    ) {
        If($null -EQ $CopyFrom) {
            $this.Id               = ''
            $this.Name             = ''
            $this.Description      = ''
            $this.Type             = [BattleActionType]::Physical
            $this.TargetScope      = [BattleTargetScope]::EnemySingle
            $this.Uses             = [ClampableInt]::new(10, 0, 10)
            $this.EffectValue      = 0
            $this.Chance           = 1.0
            $this.TargetStat       = [StatId]::Attack
            $this.AugmentDuration  = 0
            $this.InflictedAilment = [StatusAilment]::None

            Return
        }

        [Int]$MaxUses          = [Math]::Max(1, $CopyFrom.Uses.Ceiling)
        $this.Id               = $CopyFrom.Id
        $this.Name             = $CopyFrom.Name
        $this.Description      = $CopyFrom.Description
        $this.Type             = $CopyFrom.Type
        $this.TargetScope      = $CopyFrom.TargetScope
        $this.Uses             = [ClampableInt]::new($CopyFrom.Uses.Value, 0, $MaxUses)
        $this.EffectValue      = $CopyFrom.EffectValue
        $this.Chance           = $CopyFrom.Chance
        $this.TargetStat       = $CopyFrom.TargetStat
        $this.AugmentDuration  = $CopyFrom.AugmentDuration
        $this.InflictedAilment = $CopyFrom.InflictedAilment
    }

    [BattleAction]Clone() {
        [BattleAction]$Copy = [BattleAction]::new($this)
        $Copy.Uses.SetValue($Copy.Uses.Ceiling)

        Return $Copy
    }

    [Boolean]HasUsesRemaining() {
        Return ($this.Uses.Value -GT 0)
    }

    [Boolean]ConsumeUse() {
        If($this.Uses.Value -LE 0) {
            Return $false
        }

        $this.Uses.SetValue($this.Uses.Value - 1)

        Return $true
    }

    [Void]RestoreUses() {
        $this.Uses.SetValue($this.Uses.Ceiling)
    }

    Static [Boolean]IsNeutralSchool(
        [BattleActionType]$ActionType
    ) {
        Switch($ActionType) {
            ([BattleActionType]::Physical)         { Return $true }
            ([BattleActionType]::MagicPoison)      { Return $true }
            ([BattleActionType]::MagicConfuse)     { Return $true }
            ([BattleActionType]::MagicSleep)       { Return $true }
            ([BattleActionType]::MagicAging)       { Return $true }
            ([BattleActionType]::MagicHealing)     { Return $true }
            ([BattleActionType]::MagicStatAugment) { Return $true }
            Default                                { Return $false }
        }

        Return $false
    }

    Static [Boolean]IsAlignedOrNeutral(
        [BattleActionType]$EntityAffinity,
        [BattleActionType]$ActionType
    ) {
        If($ActionType -EQ [BattleActionType]::None) {
            Return $false
        }

        If([BattleAction]::IsNeutralSchool($ActionType) -EQ $true) {
            Return $true
        }

        Return ($EntityAffinity -EQ $ActionType)
    }

    Static [String]GetTypeGlyph(
        [BattleActionType]$ActionType
    ) {
        Switch($ActionType) {
            ([BattleActionType]::Physical)         { Return "`u{2022}" }
            ([BattleActionType]::ElementalFire)    { Return "`u{03B6}" }
            ([BattleActionType]::ElementalWater)   { Return "`u{03C8}" }
            ([BattleActionType]::ElementalEarth)   { Return "`u{03B5}" }
            ([BattleActionType]::ElementalWind)    { Return "`u{03C6}" }
            ([BattleActionType]::ElementalLight)   { Return "`u{03BC}" }
            ([BattleActionType]::ElementalDark)    { Return "`u{03B4}" }
            ([BattleActionType]::ElementalIce)     { Return "`u{03B9}" }
            ([BattleActionType]::MagicPoison)      { Return "`u{03BE}" }
            ([BattleActionType]::MagicConfuse)     { Return "`u{0398}" }
            ([BattleActionType]::MagicSleep)       { Return "`u{03B7}" }
            ([BattleActionType]::MagicAging)       { Return "`u{03C3}" }
            ([BattleActionType]::MagicHealing)     { Return "`u{20AA}" }
            ([BattleActionType]::MagicStatAugment) { Return "`u{20B9}" }
            Default                                { Return '-' }
        }

        Return '-'
    }

    Static [TrueColor]GetTypeColor(
        [BattleActionType]$ActionType
    ) {
        Switch($ActionType) {
            ([BattleActionType]::Physical)         { Return [ColorLibrary]::ElementPhysical }
            ([BattleActionType]::ElementalFire)    { Return [ColorLibrary]::ElementFire }
            ([BattleActionType]::ElementalWater)   { Return [ColorLibrary]::ElementWater }
            ([BattleActionType]::ElementalEarth)   { Return [ColorLibrary]::ElementEarth }
            ([BattleActionType]::ElementalWind)    { Return [ColorLibrary]::ElementWind }
            ([BattleActionType]::ElementalLight)   { Return [ColorLibrary]::ElementLight }
            ([BattleActionType]::ElementalDark)    { Return [ColorLibrary]::ElementDark }
            ([BattleActionType]::ElementalIce)     { Return [ColorLibrary]::ElementIce }
            ([BattleActionType]::MagicPoison)      { Return [ColorLibrary]::ElementPoison }
            ([BattleActionType]::MagicConfuse)     { Return [ColorLibrary]::ElementConfuse }
            ([BattleActionType]::MagicSleep)       { Return [ColorLibrary]::ElementSleep }
            ([BattleActionType]::MagicAging)       { Return [ColorLibrary]::ElementAging }
            ([BattleActionType]::MagicHealing)     { Return [ColorLibrary]::ElementHealing }
            ([BattleActionType]::MagicStatAugment) { Return [ColorLibrary]::ElementAugment }
            Default                                { Return [ColorLibrary]::TextColor }
        }

        Return [ColorLibrary]::TextColor
    }
}
