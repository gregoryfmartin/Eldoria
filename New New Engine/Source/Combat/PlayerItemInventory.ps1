using namespace System
using namespace System.Collections.Generic

Set-StrictMode -Version Latest





###############################################################################
#
# PLAYER ITEM INVENTORY
#
# MANAGES PLAYER CONSUMABLES AND EQUIPPABLE GEAR SEPARATELY FROM THE BATTLE
# ACTION INVENTORY.
#
###############################################################################

Class PlayerItemInventory {
    [List[BattleEquipment]]$EquipmentItems
    [Hashtable]$ConsumableCounts

    PlayerItemInventory() {
        $this.EquipmentItems   = [List[BattleEquipment]]::new()
        $this.ConsumableCounts = @{}
    }

    [Void]AddEquipment(
        [BattleEquipment]$Item
    ) {
        If($null -EQ $Item) {
            Return
        }

        $this.EquipmentItems.Add($Item.Clone())
    }

    [List[BattleEquipment]]GetEquipmentForSlot(
        [EquipmentSlot]$Slot
    ) {
        [List[BattleEquipment]]$Matching = [List[BattleEquipment]]::new()

        Foreach($Item in $this.EquipmentItems) {
            If($Item.Slot -EQ $Slot) {
                $Matching.Add($Item)
            }
        }

        Return $Matching
    }

    [BattleEquipment]GetEquipmentById(
        [String]$ItemId
    ) {
        Foreach($Item in $this.EquipmentItems) {
            If($Item.Id -IEQ $ItemId) {
                Return $Item
            }
        }

        Return $null
    }

    [Void]AddConsumable(
        [String]$ItemName,
        [Int]$Count
    ) {
        If(([String]::IsNullOrEmpty($ItemName) -EQ $true) -OR ($Count -LE 0)) {
            Return
        }

        If($this.ConsumableCounts.ContainsKey($ItemName) -EQ $true) {
            $this.ConsumableCounts[$ItemName] = [Int]$this.ConsumableCounts[$ItemName] + $Count
        } Else {
            $this.ConsumableCounts[$ItemName] = $Count
        }
    }

    [Int]GetConsumableCount(
        [String]$ItemName
    ) {
        If(([String]::IsNullOrEmpty($ItemName) -EQ $false) -AND ($this.ConsumableCounts.ContainsKey($ItemName) -EQ $true)) {
            Return [Int]$this.ConsumableCounts[$ItemName]
        }

        Return 0
    }

    [ItemRemovalStatus]ConsumeItem(
        [String]$ItemName
    ) {
        If($this.GetConsumableCount($ItemName) -LE 0) {
            Return [ItemRemovalStatus]::Fail
        }

        [Int]$Remaining = [Int]$this.ConsumableCounts[$ItemName] - 1

        If($Remaining -LE 0) {
            $this.ConsumableCounts.Remove($ItemName)
        } Else {
            $this.ConsumableCounts[$ItemName] = $Remaining
        }

        Return [ItemRemovalStatus]::Success
    }
}
