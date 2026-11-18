using namespace System
using namespace System.Collections.Generic

Set-StrictMode -Version Latest





###############################################################################
#
# BATTLE CALCULATOR
#
# ENCAPSULATES ALL NVN COMBAT CALCULATIONS: INITIATIVE, TARGET RESOLUTION,
# ELEMENTAL AFFINITY MATRIX, PHYSICAL/MAGICAL DAMAGE, CRITICAL HITS, HEALING,
# STAT AUGMENTS, STATUS AILMENTS, AND END-OF-ROUND TICK PROCESSING.
#
###############################################################################

Class BattleCalculator {
    # INDEXED BY BATTLEACTIONTYPE VALUES 0..7 (PHYSICAL THROUGH ELEMENTALICE)
    Static [Double[][]]$ElementalMatrix = @(
        @(1.0, 1.0,  1.0,  1.0,  1.0,  1.0,  1.0,  1.0),  # PHYSICAL
        @(1.0, 0.5,  0.5,  0.5,  0.5,  1.0,  1.0,  1.75), # FIRE
        @(1.0, 1.75, 0.5,  1.0,  0.5,  1.0,  1.0,  0.5),  # WATER
        @(1.0, 0.5,  1.0,  0.5,  0.5,  1.0,  1.0,  1.75), # EARTH
        @(1.0, 1.0,  1.0,  1.75, 0.5,  1.0,  1.0,  0.5),  # WIND
        @(1.0, 1.0,  1.0,  1.0,  1.0,  0.5,  1.75, 1.0),  # LIGHT
        @(1.0, 1.0,  1.0,  1.0,  1.0,  1.75, 0.5,  1.0),  # DARK
        @(1.0, 0.5,  1.75, 1.75, 1.0,  1.0,  1.0,  0.5)   # ICE
    )

    Static [Double]GetElementalMultiplier(
        [BattleActionType]$ActionType,
        [BattleActionType]$TargetAffinity
    ) {
        [Int]$AtkIdx = [Int]$ActionType
        [Int]$DefIdx = [Int]$TargetAffinity

        If(($AtkIdx -LT 0) -OR ($AtkIdx -GT 7) -OR ($DefIdx -LT 0) -OR ($DefIdx -GT 7)) {
            Return 1.0
        }

        Return [Double]([BattleCalculator]::ElementalMatrix[$AtkIdx][$DefIdx])
    }

    Static [Double]ComputeInitiative(
        [Entity]$Actor
    ) {
        If($null -EQ $Actor) {
            Return 0.0
        }

        [Double]$SpeedVal   = [Double]$Actor.GetEffectiveStat([StatId]::Speed)
        [Double]$LuckVal    = [Double]$Actor.GetEffectiveStat([StatId]::Luck)
        [Double]$LuckRoll   = Get-Random -Minimum 0.0 -Maximum 1.0
        [Double]$NoiseRoll  = Get-Random -Minimum 0.0 -Maximum 0.5

        Return ($SpeedVal + ($LuckRoll * $LuckVal) + $NoiseRoll)
    }

    Static [Entity]ResolveTarget(
        [Entity]$RequestedTarget,
        [List[Entity]]$CandidatePool
    ) {
        If(($null -NE $RequestedTarget) -AND ($RequestedTarget.IsAlive() -EQ $true)) {
            Return $RequestedTarget
        }

        If($null -NE $CandidatePool) {
            Foreach($Candidate in $CandidatePool) {
                If(($null -NE $Candidate) -AND ($Candidate.IsAlive() -EQ $true)) {
                    Return $Candidate
                }
            }
        }

        Return $null
    }

    Static [Double]CalculateHitProbability(
        [Entity]$Attacker,
        [Entity]$Defender
    ) {
        [Int]$AttackerAcc = $Attacker.GetEffectiveStat([StatId]::Accuracy)
        [Int]$DefenderSpd = $Defender.GetEffectiveStat([StatId]::Speed)
        [Int]$AttackerLck = $Attacker.GetEffectiveStat([StatId]::Luck)
        [Int]$DefenderLck = $Defender.GetEffectiveStat([StatId]::Luck)

        [Double]$RawHit = 0.85 + (($AttackerAcc - $DefenderSpd) * 0.015) + (($AttackerLck - $DefenderLck) * 0.005)

        Return [Math]::Clamp($RawHit, 0.25, 0.98)
    }

    Static [Int]ComputeDamage(
        [Entity]$Attacker,
        [Entity]$Defender,
        [BattleAction]$Action,
        [Double]$Variance,
        [Double]$CritMultiplier,
        [Double]$AffinityMultiplier
    ) {
        [Boolean]$IsPhysical = ($Action.Type -EQ [BattleActionType]::Physical)
        [Double]$Offense     = $IsPhysical ? [Double]$Attacker.GetEffectiveStat([StatId]::Attack) : [Double]$Attacker.GetEffectiveStat([StatId]::MagicAttack)
        [Double]$Defense     = $IsPhysical ? [Double]$Defender.GetEffectiveStat([StatId]::Defense) : [Double]$Defender.GetEffectiveStat([StatId]::MagicDefense)
        [Double]$Denom       = [Math]::Max(1.0, ($Offense + $Defense))
        [Double]$BaseDamage  = [Double]$Action.EffectValue * ($Offense / $Denom) * $Variance
        [Int]$FinalDamage    = [Int][Math]::Round($BaseDamage * $CritMultiplier * $AffinityMultiplier)

        Return [Math]::Max(1, $FinalDamage)
    }

    Static [StatusAilment]ResolveAilmentForAction(
        [BattleAction]$Action
    ) {
        If($Action.InflictedAilment -NE [StatusAilment]::None) {
            Return $Action.InflictedAilment
        }

        Switch($Action.Type) {
            ([BattleActionType]::MagicPoison)  { Return [StatusAilment]::Poison }
            ([BattleActionType]::MagicConfuse) { Return [StatusAilment]::Confuse }
            ([BattleActionType]::MagicSleep)   { Return [StatusAilment]::Sleep }
            ([BattleActionType]::MagicAging)   { Return [StatusAilment]::Aging }
            Default                            { Return [StatusAilment]::None }
        }

        Return [StatusAilment]::None
    }

    Static [BattleActionResult]ExecuteTurn(
        [BattleQueuedAction]$Queued,
        [List[PlayerEntity]]$Party,
        [List[EnemyEntity]]$Enemies
    ) {
        [BattleActionResult]$Result = [BattleActionResult]::new()

        If(($null -EQ $Queued) -OR ($null -EQ $Queued.Actor) -OR ($null -EQ $Queued.Action)) {
            $Result.ResultType = [BattleActionResultType]::FailedAttackFailed

            Return $Result
        }

        [Entity]$Actor      = $Queued.Actor
        [BattleAction]$Act  = $Queued.Action
        $Result.Originator  = $Actor
        $Result.Action      = $Act

        # COMBATANTS DEFEATED EARLIER IN THE ROUND DO NOT ACT
        If($Actor.IsAlive() -EQ $false) {
            $Result.ResultType = [BattleActionResultType]::FailedCannotAct

            Return $Result
        }

        If($Actor.CanAct() -EQ $false) {
            $Result.ResultType = [BattleActionResultType]::FailedCannotAct

            $Result.LogMessages.Add("$($Actor.Name) is asleep and cannot act!")

            Return $Result
        }

        [List[Entity]]$PartyPool = [List[Entity]]::new()
        [List[Entity]]$EnemyPool = [List[Entity]]::new()
        [List[Entity]]$AllLiving = [List[Entity]]::new()

        Foreach($Member in $Party) {
            $PartyPool.Add($Member)

            If($Member.IsAlive() -EQ $true) {
                $AllLiving.Add($Member)
            }
        }

        Foreach($Enemy in $Enemies) {
            $EnemyPool.Add($Enemy)

            If($Enemy.IsAlive() -EQ $true) {
                $AllLiving.Add($Enemy)
            }
        }

        [Entity]$Target = $null

        # CONFUSE CHECK: 50% CHANCE TO EXECUTE A BASIC STRIKE AGAINST A RANDOM LIVING COMBATANT
        If($Actor.ActiveAilment -EQ [StatusAilment]::Confuse) {
            [Double]$ConfuseRoll = Get-Random -Minimum 0.0 -Maximum 1.0

            If(($ConfuseRoll -LT 0.50) -AND ($AllLiving.Count -GT 0)) {
                [Int]$RandomIdx               = Get-Random -Minimum 0 -Maximum $AllLiving.Count
                $Target                       = $AllLiving[$RandomIdx]
                [BattleAction]$ConfuseStrike  = [BattleAction]::new()
                $ConfuseStrike.Id             = 'confuse_strike'
                $ConfuseStrike.Name           = 'Confused Strike'
                $ConfuseStrike.Type           = [BattleActionType]::Physical
                $ConfuseStrike.TargetScope    = [BattleTargetScope]::EnemySingle
                $ConfuseStrike.Uses           = [ClampableInt]::new(1, 0, 1)
                $ConfuseStrike.EffectValue    = 35
                $ConfuseStrike.Chance         = 1.0
                $Act                          = $ConfuseStrike
                $Result.Action                = $Act
                $Result.Target                = $Target
                $Result.ConfuseSelfHit        = $true

                $Result.LogMessages.Add("$($Actor.Name) is confused and lashes out wildly!")
            }
        }

        If($Result.ConfuseSelfHit -EQ $false) {
            If($Act.TargetScope -EQ [BattleTargetScope]::Self) {
                $Target = $Actor
            } Elseif($Act.TargetScope -EQ [BattleTargetScope]::AllySingle) {
                [List[Entity]]$AllyPool = ($Queued.IsPlayerParty -EQ $true) ? $PartyPool : $EnemyPool
                $Target                 = [BattleCalculator]::ResolveTarget($Queued.PrimaryTarget, $AllyPool)
            } Else {
                [List[Entity]]$OppPool = ($Queued.IsPlayerParty -EQ $true) ? $EnemyPool : $PartyPool
                $Target                = [BattleCalculator]::ResolveTarget($Queued.PrimaryTarget, $OppPool)
            }

            If($null -EQ $Target) {
                $Result.ResultType = [BattleActionResultType]::FailedAttackFailed

                Return $Result
            }

            If(($null -NE $Queued.PrimaryTarget) -AND ([Object]::ReferenceEquals($Target, $Queued.PrimaryTarget) -EQ $false)) {
                $Result.Retargeted = $true
            }

            $Result.Target = $Target

            If($Act.ConsumeUse() -EQ $false) {
                $Result.ResultType = [BattleActionResultType]::FailedNoUsesRemaining

                $Result.LogMessages.Add("$($Actor.Name) tried $($Act.Name), but no uses remain!")

                Return $Result
            }
        }

        [Double]$ExecRoll = Get-Random -Minimum 0.0 -Maximum 1.0

        If($ExecRoll -GT $Act.Chance) {
            $Result.ResultType = [BattleActionResultType]::FailedAttackFailed

            $Result.LogMessages.Add("$($Actor.Name) used $($Act.Name), but it failed!")

            Return $Result
        }

        If($Act.TargetScope -EQ [BattleTargetScope]::EnemySingle) {
            [Double]$HitProb = [BattleCalculator]::CalculateHitProbability($Actor, $Target)
            [Double]$HitRoll = Get-Random -Minimum 0.0 -Maximum 1.0

            If($HitRoll -GT $HitProb) {
                $Result.ResultType = [BattleActionResultType]::FailedAttackMissed

                $Result.LogMessages.Add("$($Actor.Name) used $($Act.Name) on $($Target.Name), but missed!")

                Return $Result
            }
        }

        If($Act.Type -EQ [BattleActionType]::MagicHealing) {
            [Int]$ActorMat   = $Actor.GetEffectiveStat([StatId]::MagicAttack)
            [Int]$HealAmount = [Math]::Max(1, [Int][Math]::Round($Act.EffectValue * (1.0 + ($ActorMat * 0.04))))
            [Int]$NewHp      = $Target.GetCurrentHp() + $HealAmount

            $Target.Stats[[StatId]::HitPoints].Counter.SetValue($NewHp)

            $Result.ResultType   = [BattleActionResultType]::SuccessHealed
            $Result.EffectAmount = $HealAmount

            $Result.LogMessages.Add("$($Actor.Name) used $($Act.Name) on $($Target.Name), restoring $($HealAmount) HP!")

            Return $Result
        }

        If($Act.Type -EQ [BattleActionType]::MagicStatAugment) {
            [Int]$Duration = ($Act.AugmentDuration -GT 0) ? $Act.AugmentDuration : 3

            $Target.Stats[$Act.TargetStat].ApplyAugment($Act.EffectValue, 0, $Duration)

            $Result.ResultType   = [BattleActionResultType]::SuccessStatAugmented
            $Result.EffectAmount = $Act.EffectValue

            [String]$Sign = ($Act.EffectValue -GE 0) ? '+' : ''

            $Result.LogMessages.Add("$($Actor.Name) cast $($Act.Name) on $($Target.Name) ($($Sign)$($Act.EffectValue) $($Act.TargetStat), $($Duration)r)!")

            Return $Result
        }

        If(($Act.Type -EQ [BattleActionType]::MagicPoison) -OR
            ($Act.Type -EQ [BattleActionType]::MagicConfuse) -OR
            ($Act.Type -EQ [BattleActionType]::MagicSleep) -OR
            ($Act.Type -EQ [BattleActionType]::MagicAging)) {
            [StatusAilment]$Ailment = [BattleCalculator]::ResolveAilmentForAction($Act)
            [Int]$Duration          = ($Act.AugmentDuration -GT 0) ? $Act.AugmentDuration : 3
            [Int]$InitialDamage     = 0

            If(($Act.Type -EQ [BattleActionType]::MagicPoison) -AND ($Act.EffectValue -GT 0)) {
                [Double]$Variance = Get-Random -Minimum 0.90 -Maximum 1.10
                $InitialDamage    = [BattleCalculator]::ComputeDamage($Actor, $Target, $Act, $Variance, 1.0, 1.0)
                [Int]$NewHp       = [Math]::Max(0, ($Target.GetCurrentHp() - $InitialDamage))

                $Target.Stats[[StatId]::HitPoints].Counter.SetValue($NewHp)
            }

            If($Target.IsAlive() -EQ $true) {
                $Target.InflictAilment($Ailment, $Duration)
            }

            $Result.ResultType   = [BattleActionResultType]::SuccessStatusInflicted
            $Result.EffectAmount = $InitialDamage

            If($InitialDamage -GT 0) {
                $Result.LogMessages.Add("$($Actor.Name) cast $($Act.Name) on $($Target.Name) for $($InitialDamage) dmg + $($Ailment)!")
            } Else {
                $Result.LogMessages.Add("$($Actor.Name) cast $($Act.Name) on $($Target.Name) -> $($Ailment) ($($Duration)r)!")
            }

            If($Target.IsAlive() -EQ $false) {
                $Result.LogMessages.Add("$($Target.Name) was defeated!")
            }

            Return $Result
        }

        # PHYSICAL OR ELEMENTAL DAMAGE ACTION
        [Double]$Variance        = Get-Random -Minimum 0.90 -Maximum 1.10
        [Double]$CritChance      = [Math]::Clamp((0.05 + ($Actor.GetEffectiveStat([StatId]::Luck) * 0.005)), 0.05, 0.35)
        [Double]$CritRoll        = Get-Random -Minimum 0.0 -Maximum 1.0
        [Boolean]$IsCrit         = ($CritRoll -LE $CritChance)
        [Double]$CritMultiplier  = $IsCrit ? 1.5 : 1.0
        [Double]$ElemMultiplier  = [BattleCalculator]::GetElementalMultiplier($Act.Type, $Target.Affinity)
        [Int]$FinalDamage        = [BattleCalculator]::ComputeDamage($Actor, $Target, $Act, $Variance, $CritMultiplier, $ElemMultiplier)
        [Int]$PostHp             = [Math]::Max(0, ($Target.GetCurrentHp() - $FinalDamage))

        $Target.Stats[[StatId]::HitPoints].Counter.SetValue($PostHp)

        # PHYSICAL DAMAGE WAKES SLEEPING TARGETS
        If(($Act.Type -EQ [BattleActionType]::Physical) -AND ($Target.IsAlive() -EQ $true) -AND ($Target.ActiveAilment -EQ [StatusAilment]::Sleep)) {
            $Target.ClearAilment()

            $Result.WokeFromSleep = $true
        }

        $Result.EffectAmount = $FinalDamage

        If(($IsCrit -EQ $true) -AND ($ElemMultiplier -GT 1.0)) {
            $Result.ResultType = [BattleActionResultType]::SuccessWithCritAndAffinityBonus
        } Elseif($IsCrit -EQ $true) {
            $Result.ResultType = [BattleActionResultType]::SuccessWithCritical
        } Elseif($ElemMultiplier -GT 1.0) {
            $Result.ResultType = [BattleActionResultType]::SuccessWithAffinityBonus
        } Else {
            $Result.ResultType = [BattleActionResultType]::Success
        }

        [String]$Tags = ''

        If($IsCrit -EQ $true) {
            $Tags += ' CRIT!'
        }

        If($ElemMultiplier -GT 1.0) {
            $Tags += ' WEAK!'
        } Elseif($ElemMultiplier -LT 1.0) {
            $Tags += ' RESIST'
        }

        [String]$RetargetTag = ($Result.Retargeted -EQ $true) ? ' [Retarget]' : ''

        $Result.LogMessages.Add("$($Actor.Name) used $($Act.Name)$($RetargetTag) on $($Target.Name) for $($FinalDamage) dmg!$($Tags)")

        If($Result.WokeFromSleep -EQ $true) {
            $Result.LogMessages.Add("$($Target.Name) woke up!")
        }

        If($Target.IsAlive() -EQ $false) {
            $Result.LogMessages.Add("$($Target.Name) was defeated!")
        }

        Return $Result
    }

    Static [List[String]]ProcessRoundEnd(
        [List[PlayerEntity]]$Party,
        [List[EnemyEntity]]$Enemies
    ) {
        [List[String]]$Messages = [List[String]]::new()
        [List[Entity]]$Living   = [List[Entity]]::new()

        Foreach($Member in $Party) {
            If($Member.IsAlive() -EQ $true) {
                $Living.Add($Member)
            }
        }

        Foreach($Enemy in $Enemies) {
            If($Enemy.IsAlive() -EQ $true) {
                $Living.Add($Enemy)
            }
        }

        Foreach($Combatant in $Living) {
            If($Combatant.ActiveAilment -EQ [StatusAilment]::Poison) {
                [Int]$PoisonDmg = [Math]::Max(1, [Int][Math]::Round($Combatant.GetMaxHp() * 0.10))
                [Int]$PostHp    = [Math]::Max(0, ($Combatant.GetCurrentHp() - $PoisonDmg))

                $Combatant.Stats[[StatId]::HitPoints].Counter.SetValue($PostHp)
                $Messages.Add("$($Combatant.Name) took $($PoisonDmg) poison damage!")

                If($Combatant.IsAlive() -EQ $false) {
                    $Messages.Add("$($Combatant.Name) succumbed to poison!")

                    Continue
                }
            }

            If($Combatant.ActiveAilment -NE [StatusAilment]::None) {
                $Combatant.AilmentTurnsRemaining--

                If($Combatant.AilmentTurnsRemaining -LE 0) {
                    [StatusAilment]$OldAilment = $Combatant.ActiveAilment

                    $Combatant.ClearAilment()
                    $Messages.Add("$($Combatant.Name) recovered from $($OldAilment).")
                }
            }

            Foreach($StatKey in $Combatant.Stats.Keys) {
                [EntityStat]$Stat = $Combatant.Stats[$StatKey] -AS [EntityStat]

                If($null -NE $Stat) {
                    [Boolean]$WasActive = $Stat.AugmentActive

                    $Stat.TickRoundEnd()

                    If(($WasActive -EQ $true) -AND ($Stat.AugmentActive -EQ $false)) {
                        $Messages.Add("$($Combatant.Name)'s $($Stat.Id) augment faded.")
                    }
                }
            }
        }

        Return $Messages
    }
}
