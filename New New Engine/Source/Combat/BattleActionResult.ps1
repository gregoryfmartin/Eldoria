using namespace System
using namespace System.Collections.Generic

Set-StrictMode -Version Latest





###############################################################################
#
# BATTLE ACTION RESULT
#
# ENCAPSULATES THE OUTCOME OF EXECUTING A SINGLE QUEUED BATTLE ACTION.
#
###############################################################################

Class BattleActionResult {
    [BattleActionResultType]$ResultType
    [Entity]$Originator
    [Entity]$Target
    [BattleAction]$Action
    [Int]$EffectAmount
    [Boolean]$Retargeted
    [Boolean]$WokeFromSleep
    [Boolean]$ConfuseSelfHit
    [List[String]]$LogMessages

    BattleActionResult() {
        $this.ResultType     = [BattleActionResultType]::Success
        $this.Originator     = $null
        $this.Target         = $null
        $this.Action         = $null
        $this.EffectAmount   = 0
        $this.Retargeted     = $false
        $this.WokeFromSleep  = $false
        $this.ConfuseSelfHit = $false
        $this.LogMessages    = [List[String]]::new()
    }
}
