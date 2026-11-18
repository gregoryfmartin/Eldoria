using namespace System
using namespace System.Collections.Generic

Set-StrictMode -Version Latest





###############################################################################
#
# ENTITY
#
# REPRESENTS A WORLD OR COMBAT PARTICIPANT CAPABLE OF HOLDING STATS, EQUIPPED
# BATTLE ACTIONS, STREAMLINED 3-SLOT EQUIPMENT, AND TEMPORARY STATUS AILMENTS.
#
###############################################################################

Class Entity {
    [String]$Id
    [String]$Name
    [Gender]$Gen
    [BattleActionType]$Affinity
    [TrueColor]$NameColor
    [Hashtable]$Stats
    [Hashtable]$ActionListing
    [Hashtable]$EquipmentListing
    [StatusAilment]$ActiveAilment
    [Int]$AilmentTurnsRemaining

    Entity() {
        $this.Id                    = ''
        $this.Name                  = ''
        $this.Gen                   = [Gender]::Unisex
        $this.Affinity              = [BattleActionType]::Physical
        $this.NameColor             = [ColorLibrary]::TextColor
        $this.Stats                 = @{}
        $this.ActionListing         = @{
            [ActionSlot]::A = $null
            [ActionSlot]::B = $null
            [ActionSlot]::C = $null
            [ActionSlot]::D = $null
        }
        $this.EquipmentListing      = @{
            [EquipmentSlot]::Armor      = $null
            [EquipmentSlot]::Accessory1 = $null
            [EquipmentSlot]::Accessory2 = $null
        }
        $this.ActiveAilment         = [StatusAilment]::None
        $this.AilmentTurnsRemaining = 0

        $this.InitializeDefaultStats(100, 50, 15, 10, 15, 10, 10, 10, 15)
    }

    [Void]InitializeDefaultStats(
        [Int]$Hp,
        [Int]$Mp,
        [Int]$Atk,
        [Int]$Def,
        [Int]$Mat,
        [Int]$Mdf,
        [Int]$Spd,
        [Int]$Lck,
        [Int]$Acc
    ) {
        $this.Stats = @{
            [StatId]::HitPoints    = [EntityStat]::new([StatId]::HitPoints, $Hp, $Hp)
            [StatId]::MagicPoints  = [EntityStat]::new([StatId]::MagicPoints, $Mp, $Mp)
            [StatId]::Attack       = [EntityStat]::new([StatId]::Attack, $Atk, $Atk)
            [StatId]::Defense      = [EntityStat]::new([StatId]::Defense, $Def, $Def)
            [StatId]::MagicAttack  = [EntityStat]::new([StatId]::MagicAttack, $Mat, $Mat)
            [StatId]::MagicDefense = [EntityStat]::new([StatId]::MagicDefense, $Mdf, $Mdf)
            [StatId]::Speed        = [EntityStat]::new([StatId]::Speed, $Spd, $Spd)
            [StatId]::Luck         = [EntityStat]::new([StatId]::Luck, $Lck, $Lck)
            [StatId]::Accuracy     = [EntityStat]::new([StatId]::Accuracy, $Acc, $Acc)
        }
    }

    [Int]GetCurrentHp() {
        Return $this.Stats[[StatId]::HitPoints].Counter.Value
    }

    [Int]GetMaxHp() {
        Return $this.Stats[[StatId]::HitPoints].Counter.Ceiling
    }

    [Boolean]IsAlive() {
        Return ($this.Stats[[StatId]::HitPoints].Counter.Value -GT 0)
    }

    [Boolean]CanAct() {
        If($this.IsAlive() -EQ $false) {
            Return $false
        }

        Return ($this.ActiveAilment -NE [StatusAilment]::Sleep)
    }

    [Int]GetEquipmentBonus(
        [StatId]$Stat
    ) {
        [Int]$TotalBonus = 0

        Foreach($SlotKey in $this.EquipmentListing.Keys) {
            [BattleEquipment]$Item = $this.EquipmentListing[$SlotKey] -AS [BattleEquipment]

            If($null -NE $Item) {
                $TotalBonus += $Item.GetStatBonus($Stat)
            }
        }

        Return $TotalBonus
    }

    [Int]GetEffectiveStat(
        [StatId]$Stat
    ) {
        If($this.Stats.ContainsKey($Stat) -EQ $false) {
            Return 0
        }

        [Int]$BaseValue = $this.Stats[$Stat].Counter.Value
        [Int]$GearBonus = $this.GetEquipmentBonus($Stat)
        [Int]$Combined  = $BaseValue + $GearBonus

        If(($this.ActiveAilment -EQ [StatusAilment]::Aging) -AND (($Stat -EQ [StatId]::Speed) -OR ($Stat -EQ [StatId]::Attack))) {
            $Combined = [Int][Math]::Floor($Combined * 0.75)
        }

        If(($Stat -EQ [StatId]::HitPoints) -OR ($Stat -EQ [StatId]::MagicPoints)) {
            If($BaseValue -LE 0) {
                Return 0
            }

            Return [Math]::Max(0, $Combined)
        }

        Return [Math]::Max(1, $Combined)
    }

    [Boolean]CanEquipAction(
        [BattleAction]$Action
    ) {
        If($null -EQ $Action) {
            Return $false
        }

        Return ([BattleAction]::IsAlignedOrNeutral($this.Affinity, $Action.Type) -EQ $true)
    }

    [Boolean]EquipAction(
        [ActionSlot]$Slot,
        [BattleAction]$Action
    ) {
        If($Slot -EQ [ActionSlot]::None) {
            Return $false
        }

        If($null -EQ $Action) {
            $this.ActionListing[$Slot] = $null

            Return $true
        }

        If($this.CanEquipAction($Action) -EQ $false) {
            Return $false
        }

        $this.ActionListing[$Slot] = $Action.Clone()

        Return $true
    }

    [Boolean]EquipItem(
        [EquipmentSlot]$Slot,
        [BattleEquipment]$Item
    ) {
        If($null -EQ $Item) {
            $this.EquipmentListing[$Slot] = $null

            Return $true
        }

        If($Item.Slot -NE $Slot) {
            Return $false
        }

        $this.EquipmentListing[$Slot] = $Item.Clone()

        Return $true
    }

    [Void]SetAffinity(
        [BattleActionType]$NewAffinity
    ) {
        $this.Affinity = $NewAffinity

        [ActionSlot[]]$Slots = @([ActionSlot]::A, [ActionSlot]::B, [ActionSlot]::C, [ActionSlot]::D)

        Foreach($Slot in $Slots) {
            [BattleAction]$Equipped = $this.ActionListing[$Slot] -AS [BattleAction]

            If(($null -NE $Equipped) -AND ($this.CanEquipAction($Equipped) -EQ $false)) {
                $this.ActionListing[$Slot] = $null
            }
        }
    }

    [Void]InflictAilment(
        [StatusAilment]$Ailment,
        [Int]$Turns
    ) {
        If($Ailment -EQ [StatusAilment]::None) {
            $this.ClearAilment()

            Return
        }

        $this.ActiveAilment         = $Ailment
        $this.AilmentTurnsRemaining = [Math]::Max(1, $Turns)
    }

    [Void]ClearAilment() {
        $this.ActiveAilment         = [StatusAilment]::None
        $this.AilmentTurnsRemaining = 0
    }

    [String]GetAilmentBadge() {
        Switch($this.ActiveAilment) {
            ([StatusAilment]::Poison)  { Return '[PSN]' }
            ([StatusAilment]::Confuse) { Return '[CNF]' }
            ([StatusAilment]::Sleep)   { Return '[SLP]' }
            ([StatusAilment]::Aging)   { Return '[AGE]' }
            Default                    { Return '' }
        }

        Return ''
    }

    [Void]ResetForBattle() {
        Foreach($StatKey in $this.Stats.Keys) {
            [EntityStat]$Stat = $this.Stats[$StatKey] -AS [EntityStat]

            If($null -NE $Stat) {
                $Stat.ClearAugment()
                $Stat.Counter.SetValue($Stat.Counter.Ceiling)
            }
        }

        $this.ClearAilment()

        Foreach($SlotKey in $this.ActionListing.Keys) {
            [BattleAction]$Action = $this.ActionListing[$SlotKey] -AS [BattleAction]

            If($null -NE $Action) {
                $Action.RestoreUses()
            }
        }
    }
}
