using namespace System
using namespace System.Collections.Generic

Set-StrictMode -Version Latest





###############################################################################
#
# PLAYER ACTION INVENTORY
#
# MANAGES UNEQUIPPED BATTLE ACTIONS OWNED BY A PLAYER CHARACTER SEPARATELY
# FROM THE ITEM AND EQUIPMENT INVENTORY.
#
###############################################################################

Class PlayerActionInventory {
    [List[BattleAction]]$Listing

    PlayerActionInventory() {
        $this.Listing = [List[BattleAction]]::new()
    }

    [Boolean]IsActionInInventory(
        [String]$ActionName
    ) {
        Foreach($Action in $this.Listing) {
            If($Action.Name -IEQ $ActionName) {
                Return $true
            }
        }

        Return $false
    }

    [BattleAction]GetByName(
        [String]$ActionName
    ) {
        Foreach($Action in $this.Listing) {
            If($Action.Name -IEQ $ActionName) {
                Return $Action
            }
        }

        Return $null
    }

    [BattleAction]GetById(
        [String]$ActionId
    ) {
        Foreach($Action in $this.Listing) {
            If($Action.Id -IEQ $ActionId) {
                Return $Action
            }
        }

        Return $null
    }

    [Boolean]Add(
        [BattleAction]$Action
    ) {
        If($null -EQ $Action) {
            Return $false
        }

        If($this.IsActionInInventory($Action.Name) -EQ $true) {
            Return $false
        }

        $this.Listing.Add($Action.Clone())

        Return $true
    }

    [ActionInvRemovalStatus]RemoveByName(
        [String]$ActionName
    ) {
        For([Int]$Idx = 0; $Idx -LT $this.Listing.Count; $Idx++) {
            If($this.Listing[$Idx].Name -IEQ $ActionName) {
                $this.Listing.RemoveAt($Idx)

                Return [ActionInvRemovalStatus]::Success
            }
        }

        Return [ActionInvRemovalStatus]::Fail
    }

    [List[BattleAction]]GetEquippableForAffinity(
        [BattleActionType]$Affinity
    ) {
        [List[BattleAction]]$Filtered = [List[BattleAction]]::new()

        Foreach($Action in $this.Listing) {
            If([BattleAction]::IsAlignedOrNeutral($Affinity, $Action.Type) -EQ $true) {
                $Filtered.Add($Action)
            }
        }

        Return $Filtered
    }
}
