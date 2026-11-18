using namespace System

Set-StrictMode -Version Latest





###############################################################################
#
# PLAYER ENTITY
#
# REPRESENTS A PLAYER PARTY CHARACTER PARTICIPATING IN EXPLORATION AND COMBAT.
#
###############################################################################

Class PlayerEntity : Entity {
    [Int]$ProfileImageIndex
    [Int]$CurrentGold
    [PlayerItemInventory]$ItemInventory
    [PlayerActionInventory]$ActionInventory

    PlayerEntity() : base() {
        $this.ProfileImageIndex = 0
        $this.CurrentGold       = 0
        $this.ItemInventory     = [PlayerItemInventory]::new()
        $this.ActionInventory   = [PlayerActionInventory]::new()
    }
}
