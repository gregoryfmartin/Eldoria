using namespace System

Set-StrictMode -Version Latest





###############################################################################
#
# BATTLE QUEUED ACTION
#
# REPRESENTS ONE COMBATANT'S LOCKED-IN DECISION FOR THE CURRENT ROUND, ORDERED
# BY INITIATIVE BEFORE SEQUENTIAL TURN EXECUTION.
#
###############################################################################

Class BattleQueuedAction {
    [Entity]$Actor
    [Boolean]$IsPlayerParty
    [ActionSlot]$Slot
    [BattleAction]$Action
    [Entity]$PrimaryTarget
    [Double]$InitiativeScore

    BattleQueuedAction() {
        $this.Actor           = $null
        $this.IsPlayerParty   = $true
        $this.Slot            = [ActionSlot]::None
        $this.Action          = $null
        $this.PrimaryTarget   = $null
        $this.InitiativeScore = 0.0
    }

    BattleQueuedAction(
        [Entity]$Actor,
        [Boolean]$IsPlayerParty,
        [ActionSlot]$Slot,
        [BattleAction]$Action,
        [Entity]$PrimaryTarget,
        [Double]$InitiativeScore
    ) {
        $this.Actor           = $Actor
        $this.IsPlayerParty   = $IsPlayerParty
        $this.Slot            = $Slot
        $this.Action          = $Action
        $this.PrimaryTarget   = $PrimaryTarget
        $this.InitiativeScore = $InitiativeScore
    }
}
