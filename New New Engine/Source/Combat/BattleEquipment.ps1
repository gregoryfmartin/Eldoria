using namespace System
using namespace System.Collections.Generic

Set-StrictMode -Version Latest





###############################################################################
#
# BATTLE EQUIPMENT
#
# REPRESENTS AN EQUIPPABLE ITEM FOR ONE OF THE THREE STREAMLINED EQUIPMENT
# SLOTS (ARMOR, ACCESSORY1, ACCESSORY2) WITH STAT MODIFIERS.
#
###############################################################################

Class BattleEquipment {
    [String]$Id
    [String]$Name
    [String]$Description
    [EquipmentSlot]$Slot
    [Hashtable]$StatModifiers
    [Int]$PurchasePrice
    [Int]$SellPrice

    BattleEquipment() {
        $this.Id            = ''
        $this.Name          = ''
        $this.Description   = ''
        $this.Slot          = [EquipmentSlot]::Armor
        $this.StatModifiers = @{}
        $this.PurchasePrice = 0
        $this.SellPrice     = 0
    }

    BattleEquipment(
        [BattleEquipment]$CopyFrom
    ) {
        If($null -EQ $CopyFrom) {
            $this.Id            = ''
            $this.Name          = ''
            $this.Description   = ''
            $this.Slot          = [EquipmentSlot]::Armor
            $this.StatModifiers = @{}
            $this.PurchasePrice = 0
            $this.SellPrice     = 0

            Return
        }

        $this.Id            = $CopyFrom.Id
        $this.Name          = $CopyFrom.Name
        $this.Description   = $CopyFrom.Description
        $this.Slot          = $CopyFrom.Slot
        $this.StatModifiers = @{}
        $this.PurchasePrice = $CopyFrom.PurchasePrice
        $this.SellPrice     = $CopyFrom.SellPrice

        If($null -NE $CopyFrom.StatModifiers) {
            Foreach($Key in $CopyFrom.StatModifiers.Keys) {
                $this.StatModifiers[$Key] = [Int]$CopyFrom.StatModifiers[$Key]
            }
        }
    }

    [Int]GetStatBonus(
        [StatId]$Stat
    ) {
        If(($null -NE $this.StatModifiers) -AND ($this.StatModifiers.ContainsKey($Stat) -EQ $true)) {
            Return [Int]$this.StatModifiers[$Stat]
        }

        Return 0
    }

    [String]GetSummaryText() {
        If(($null -EQ $this.StatModifiers) -OR ($this.StatModifiers.Count -EQ 0)) {
            Return 'No stat bonus'
        }

        [List[String]]$Parts = [List[String]]::new()

        Foreach($StatKey in $this.StatModifiers.Keys) {
            [Int]$Val     = [Int]$this.StatModifiers[$StatKey]
            [String]$Sign = ($Val -GE 0) ? '+' : ''

            $Parts.Add("$($Sign)$($Val) $($StatKey)")
        }

        Return ($Parts -JOIN ', ')
    }

    [BattleEquipment]Clone() {
        Return [BattleEquipment]::new($this)
    }
}
