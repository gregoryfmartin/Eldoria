using namespace System
using namespace System.Collections.Generic

Set-StrictMode -Version Latest





###############################################################################
#
# ENEMY ENTITY
#
# REPRESENTS AN ENEMY COMBATANT WITH AN ENEMY IMAGE, MARBLE-BAG AI WEIGHTS,
# AND BATTLE SPOILS.
#
###############################################################################

Class EnemyEntity : Entity {
    [String]$SpeciesName
    [Int]$SquadIndex
    [EnemyEntityImage]$Image
    [ActionSlot[]]$ActionMarbleBag
    [Int]$SpoilsGold
    [List[String]]$SpoilsItems

    EnemyEntity() : base() {
        $this.SpeciesName     = 'Bat'
        $this.SquadIndex      = 0
        $this.Image           = [EEIEmpty]::new()
        $this.ActionMarbleBag = @([ActionSlot]::A, [ActionSlot]::B)
        $this.SpoilsGold      = 0
        $this.SpoilsItems     = [List[String]]::new()
    }

    [BattleAction]SelectAiAction() {
        [List[BattleAction]]$Candidates = [List[BattleAction]]::new()

        If($null -NE $this.ActionMarbleBag) {
            Foreach($Slot in $this.ActionMarbleBag) {
                [BattleAction]$Action = $this.ActionListing[$Slot] -AS [BattleAction]

                If(($null -NE $Action) -AND ($Action.HasUsesRemaining() -EQ $true)) {
                    $Candidates.Add($Action)
                }
            }
        }

        If($Candidates.Count -GT 0) {
            [Int]$PickIdx = Get-Random -Minimum 0 -Maximum $Candidates.Count

            Return $Candidates[$PickIdx]
        }

        # FALLBACK WHEN ALL EQUIPPED ENEMY ACTIONS HAVE DEPLETED USES
        [BattleAction]$Fallback = [BattleAction]::new()
        $Fallback.Id            = 'desperate_strike'
        $Fallback.Name          = 'Desperate Strike'
        $Fallback.Description   = 'A frantic physical strike when out of techniques.'
        $Fallback.Type          = [BattleActionType]::Physical
        $Fallback.TargetScope   = [BattleTargetScope]::EnemySingle
        $Fallback.Uses          = [ClampableInt]::new(99, 0, 99)
        $Fallback.EffectValue   = 30
        $Fallback.Chance        = 0.90

        Return $Fallback
    }
}
