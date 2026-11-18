using namespace System
using namespace System.Collections.Generic

Set-StrictMode -Version Latest





###############################################################################
#
# BATTLE MANAGER
#
# COORDINATES NVN TURN-BASED COMBAT USING SMBATTLESTATEMACHINE. COLLECTS
# COMMANDS FOR EVERY LIVING PARTY MEMBER, ORDERS ALL PARTICIPANTS BY
# INITIATIVE, EXECUTES ACTIONS SEQUENTIALLY WITH AUTO-RETARGETING, AND
# PROCESSES ROUND-END EFFECTS ONCE PER ROUND.
#
###############################################################################

Class BattleManager {
    [SMBattleStateMachine]$StateMachine
    [Dictionary[String, List[ScriptBlock]]]$StateEvents
    [List[PlayerEntity]]$Party
    [List[EnemyEntity]]$EnemySquad
    [List[BattleQueuedAction]]$RoundPlan
    [List[BattleQueuedAction]]$ActionQueue
    [Int]$NextExecutionIndex
    [List[String]]$CombatLog
    [Int]$RoundCounter
    [Int]$RoundLimit
    [Int]$CurrentInputPartyIndex
    [ActionSlot]$PendingActionSlot
    [Boolean]$IsSelectingTarget
    [Entity]$ActiveActor
    [Entity]$HighlightedTarget
    [Double]$ExecutionStepInterval
    [Double]$ExecutionStepTimer
    [Int]$TotalSpoilsGold
    [List[String]]$TotalSpoilsItems

    BattleManager() {
        $this.StateMachine           = [SMBattleStateMachine]::new()
        $this.StateEvents            = [Dictionary[String, List[ScriptBlock]]]::new()
        $this.Party                  = [List[PlayerEntity]]::new()
        $this.EnemySquad             = [List[EnemyEntity]]::new()
        $this.RoundPlan              = [List[BattleQueuedAction]]::new()
        $this.ActionQueue            = [List[BattleQueuedAction]]::new()
        $this.NextExecutionIndex     = 0
        $this.CombatLog              = [List[String]]::new()
        $this.RoundCounter           = 0
        $this.RoundLimit             = 0
        $this.CurrentInputPartyIndex = -1
        $this.PendingActionSlot      = [ActionSlot]::None
        $this.IsSelectingTarget      = $false
        $this.ActiveActor            = $null
        $this.HighlightedTarget      = $null
        $this.ExecutionStepInterval  = 0.55
        $this.ExecutionStepTimer     = 0.0
        $this.TotalSpoilsGold        = 0
        $this.TotalSpoilsItems       = [List[String]]::new()

        $this.SetupStates()
    }

    [Context]PrepareContext(
        [Context]$Context
    ) {
        If($null -EQ $Context) {
            $Context = [Context]::new()
        }

        $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager] = $this

        Return $Context
    }

    [Void]Subscribe(
        [Hashtable]$SubListing
    ) {
        Foreach($Sub in $SubListing.GetEnumerator()) {
            If($this.StateEvents.ContainsKey($Sub.Key) -EQ $false) {
                $this.StateEvents[$Sub.Key] = [List[ScriptBlock]]::new()
            }

            $this.StateEvents[$Sub.Key].Add($Sub.Value)
        }
    }

    [Void]Publish(
        [String]$EventName,
        [Context]$Context
    ) {
        If($this.StateEvents.ContainsKey($EventName) -EQ $true) {
            Foreach($Action in $this.StateEvents[$EventName]) {
                $Action.Invoke($Context)
            }
        }
    }

    [Void]SetupStates() {
        $this.Subscribe(@{
            'SMBattleInit_OnEnter' = {
                Param(
                    [Context]$Context
                )

                [BattleManager]$SelfMgr = $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager]

                $SelfMgr.RoundPlan.Clear()
                $SelfMgr.ActionQueue.Clear()

                $SelfMgr.NextExecutionIndex     = 0
                $SelfMgr.CurrentInputPartyIndex = -1
                $SelfMgr.PendingActionSlot      = [ActionSlot]::None
                $SelfMgr.IsSelectingTarget      = $false
                $SelfMgr.ActiveActor            = $null
                $SelfMgr.HighlightedTarget      = $null
                $SelfMgr.ExecutionStepTimer     = 0.0
            }
            'SMBattlePlayerInput_OnEnter' = {
                Param(
                    [Context]$Context
                )

                [BattleManager]$SelfMgr = $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager]

                If(($SelfMgr.RoundLimit -GT 0) -AND (($SelfMgr.RoundCounter + 1) -GT $SelfMgr.RoundLimit)) {
                    $SelfMgr.StateMachine.Trigger([SMBattleStateMachine]::TransitionDefeat, $SelfMgr.PrepareContext($Context))

                    Return
                }

                If($SelfMgr.AreAllEnemiesDefeated() -EQ $true) {
                    $SelfMgr.StateMachine.Trigger([SMBattleStateMachine]::TransitionVictory, $SelfMgr.PrepareContext($Context))

                    Return
                }

                If($SelfMgr.IsEntirePartyDefeated() -EQ $true) {
                    $SelfMgr.StateMachine.Trigger([SMBattleStateMachine]::TransitionDefeat, $SelfMgr.PrepareContext($Context))

                    Return
                }

                $SelfMgr.RoundCounter++
                $SelfMgr.RoundPlan.Clear()
                $SelfMgr.ActionQueue.Clear()

                $SelfMgr.NextExecutionIndex = 0
                $SelfMgr.PendingActionSlot  = [ActionSlot]::None
                $SelfMgr.IsSelectingTarget  = $false
                $SelfMgr.HighlightedTarget  = $null

                $SelfMgr.AdvanceToNextInputMember(0, $Context)
            }
            'SMBattleTurnOrder_OnEnter' = {
                Param(
                    [Context]$Context
                )

                [BattleManager]$SelfMgr = $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager]

                $SelfMgr.IsSelectingTarget      = $false
                $SelfMgr.PendingActionSlot      = [ActionSlot]::None
                $SelfMgr.CurrentInputPartyIndex = -1
                $SelfMgr.HighlightedTarget      = $null
                $SelfMgr.ActiveActor            = $null

                $SelfMgr.QueueEnemyActions()
                $SelfMgr.BuildExecutionQueue()
                $SelfMgr.AppendLog("--- Round $($SelfMgr.RoundCounter) ---")

                $SelfMgr.ExecutionStepTimer = 0.0
                $SelfMgr.NextExecutionIndex = 0

                $SelfMgr.StateMachine.Trigger([SMBattleStateMachine]::TransitionBeginExecution, $SelfMgr.PrepareContext($Context))
            }
            'SMBattleTurnExecution_OnUpdate' = {
                Param(
                    [Context]$Context
                )

                [BattleManager]$SelfMgr = $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager]
                [Double]$DeltaTime      = ($Context.References.ContainsKey([SMState]::ContextDeltaTime) -EQ $true) ? [Double]$Context.References[[SMState]::ContextDeltaTime] : 0.0
                [Boolean]$FastForward   = $false

                If($Context.References.ContainsKey([SMState]::ContextKeysPressed) -EQ $true) {
                    [List[ConsoleKeyInfo]]$Keys = $Context.References[[SMState]::ContextKeysPressed]

                    If($null -NE $Keys) {
                        Foreach($KeyInfo in $Keys) {
                            If(($KeyInfo.Key -EQ [ConsoleKey]::Spacebar) -OR ($KeyInfo.Key -EQ [ConsoleKey]::Enter)) {
                                $FastForward = $true

                                Break
                            }
                        }
                    }
                }

                $SelfMgr.ExecutionStepTimer += $DeltaTime

                If(($FastForward -EQ $true) -OR ($SelfMgr.ExecutionStepTimer -GE $SelfMgr.ExecutionStepInterval)) {
                    $SelfMgr.ExecutionStepTimer = 0.0

                    $SelfMgr.StepExecution($Context)
                }
            }
            'SMBattleRoundEnd_OnEnter' = {
                Param(
                    [Context]$Context
                )

                [BattleManager]$SelfMgr = $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager]
                $SelfMgr.ActiveActor    = $null

                [List[String]]$EndMsgs = [BattleCalculator]::ProcessRoundEnd($SelfMgr.Party, $SelfMgr.EnemySquad)

                Foreach($Msg in $EndMsgs) {
                    $SelfMgr.AppendLog($Msg)
                }

                If($SelfMgr.AreAllEnemiesDefeated() -EQ $true) {
                    $SelfMgr.StateMachine.Trigger([SMBattleStateMachine]::TransitionVictory, $SelfMgr.PrepareContext($Context))

                    Return
                }

                If($SelfMgr.IsEntirePartyDefeated() -EQ $true) {
                    $SelfMgr.StateMachine.Trigger([SMBattleStateMachine]::TransitionDefeat, $SelfMgr.PrepareContext($Context))

                    Return
                }

                $SelfMgr.StateMachine.Trigger([SMBattleStateMachine]::TransitionNextRound, $SelfMgr.PrepareContext($Context))
            }
            'SMBattleVictory_OnEnter' = {
                Param(
                    [Context]$Context
                )

                [BattleManager]$SelfMgr   = $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager]
                $SelfMgr.ActiveActor      = $null
                $SelfMgr.TotalSpoilsGold  = 0

                $SelfMgr.TotalSpoilsItems.Clear()

                Foreach($Enemy in $SelfMgr.EnemySquad) {
                    $SelfMgr.TotalSpoilsGold += $Enemy.SpoilsGold

                    Foreach($ItemName in $Enemy.SpoilsItems) {
                        $SelfMgr.TotalSpoilsItems.Add($ItemName)
                    }
                }

                If($SelfMgr.Party.Count -GT 0) {
                    $SelfMgr.Party[0].CurrentGold += $SelfMgr.TotalSpoilsGold

                    Foreach($ItemName in $SelfMgr.TotalSpoilsItems) {
                        $SelfMgr.Party[0].ItemInventory.AddConsumable($ItemName, 1)
                    }
                }

                $SelfMgr.AppendLog("VICTORY! Gained $($SelfMgr.TotalSpoilsGold) gold!")

                If($SelfMgr.TotalSpoilsItems.Count -GT 0) {
                    [String]$ItemSummary = ($SelfMgr.TotalSpoilsItems -JOIN ', ')

                    $SelfMgr.AppendLog("Loot: $($ItemSummary)")
                }
            }
            'SMBattleDefeat_OnEnter' = {
                Param(
                    [Context]$Context
                )

                [BattleManager]$SelfMgr = $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager]
                $SelfMgr.ActiveActor    = $null

                $SelfMgr.AppendLog('DEFEAT! Your party has fallen...')
            }
        })
    }

    [Void]StartBattle(
        [List[PlayerEntity]]$Party,
        [List[EnemyEntity]]$EnemySquad
    ) {
        $this.Party      = ($null -EQ $Party) ? [List[PlayerEntity]]::new() : $Party
        $this.EnemySquad = ($null -EQ $EnemySquad) ? [List[EnemyEntity]]::new() : $EnemySquad
        $this.RoundCounter = 0

        $this.CombatLog.Clear()
        $this.RoundPlan.Clear()
        $this.ActionQueue.Clear()

        $this.TotalSpoilsGold = 0

        $this.TotalSpoilsItems.Clear()

        [Context]$Ctx = $this.PrepareContext($null)

        If($this.StateMachine.CurrentState -NE [SMBattleStateMachine]::StateInit) {
            $this.StateMachine.Trigger([SMBattleStateMachine]::TransitionReset, $Ctx)
        }

        [String]$SpeciesLabel = ($this.EnemySquad.Count -GT 0) ? $this.EnemySquad[0].SpeciesName : 'Enemy'

        $this.AppendLog("Encountered $($this.EnemySquad.Count)x $($SpeciesLabel)!")
        $this.StateMachine.Trigger([SMBattleStateMachine]::TransitionStartInput, $Ctx)
    }

    [Void]Update(
        [Context]$Context
    ) {
        $this.StateMachine.Update($this.PrepareContext($Context))
    }

    [String]GetCurrentStateName() {
        Return $this.StateMachine.CurrentState
    }

    [PlayerEntity]GetCurrentInputMember() {
        If(($this.CurrentInputPartyIndex -GE 0) -AND ($this.CurrentInputPartyIndex -LT $this.Party.Count)) {
            Return $this.Party[$this.CurrentInputPartyIndex]
        }

        Return $null
    }

    [List[Entity]]GetValidTargetsForPendingAction() {
        [List[Entity]]$Targets    = [List[Entity]]::new()
        [PlayerEntity]$Actor      = $this.GetCurrentInputMember()

        If(($null -EQ $Actor) -OR ($this.PendingActionSlot -EQ [ActionSlot]::None)) {
            Return $Targets
        }

        [BattleAction]$Act = $Actor.ActionListing[$this.PendingActionSlot] -AS [BattleAction]

        If($null -EQ $Act) {
            Return $Targets
        }

        If($Act.TargetScope -EQ [BattleTargetScope]::Self) {
            If($Actor.IsAlive() -EQ $true) {
                $Targets.Add($Actor)
            }
        } Elseif($Act.TargetScope -EQ [BattleTargetScope]::AllySingle) {
            Foreach($Member in $this.Party) {
                If($Member.IsAlive() -EQ $true) {
                    $Targets.Add($Member)
                }
            }
        } Else {
            Foreach($Enemy in $this.EnemySquad) {
                If($Enemy.IsAlive() -EQ $true) {
                    $Targets.Add($Enemy)
                }
            }
        }

        Return $Targets
    }

    [Boolean]SelectActionForCurrentMember(
        [ActionSlot]$Slot
    ) {
        If($this.GetCurrentStateName() -NE [SMBattleStateMachine]::StatePlayerInput) {
            Return $false
        }

        [PlayerEntity]$Actor = $this.GetCurrentInputMember()

        If($null -EQ $Actor) {
            Return $false
        }

        [BattleAction]$Act = $Actor.ActionListing[$Slot] -AS [BattleAction]

        If(($null -EQ $Act) -OR ($Act.HasUsesRemaining() -EQ $false)) {
            Return $false
        }

        $this.PendingActionSlot = $Slot

        If($Act.TargetScope -EQ [BattleTargetScope]::Self) {
            $this.CommitPlayerChoice($Actor, $Slot, $Act, $Actor)

            Return $true
        }

        $this.IsSelectingTarget = $true

        [List[Entity]]$ValidTargets = $this.GetValidTargetsForPendingAction()

        $this.HighlightedTarget = ($ValidTargets.Count -GT 0) ? $ValidTargets[0] : $null

        Return $true
    }

    [Boolean]SelectTargetForCurrentMember(
        [Entity]$Target
    ) {
        If(($this.GetCurrentStateName() -NE [SMBattleStateMachine]::StatePlayerInput) -OR ($this.IsSelectingTarget -EQ $false)) {
            Return $false
        }

        [PlayerEntity]$Actor = $this.GetCurrentInputMember()

        If(($null -EQ $Actor) -OR ($null -EQ $Target) -OR ($Target.IsAlive() -EQ $false)) {
            Return $false
        }

        [BattleAction]$Act = $Actor.ActionListing[$this.PendingActionSlot] -AS [BattleAction]

        If($null -EQ $Act) {
            Return $false
        }

        $this.CommitPlayerChoice($Actor, $this.PendingActionSlot, $Act, $Target)

        Return $true
    }

    [Void]CommitPlayerChoice(
        [PlayerEntity]$Actor,
        [ActionSlot]$Slot,
        [BattleAction]$Action,
        [Entity]$Target
    ) {
        [Double]$InitScore             = [BattleCalculator]::ComputeInitiative($Actor)
        [BattleQueuedAction]$Queued    = [BattleQueuedAction]::new($Actor, $true, $Slot, $Action, $Target, $InitScore)

        $this.RoundPlan.Add($Queued)

        $this.IsSelectingTarget = $false
        $this.PendingActionSlot = [ActionSlot]::None
        $this.HighlightedTarget = $null

        $this.AdvanceToNextInputMember(($this.CurrentInputPartyIndex + 1), $null)
    }

    [Boolean]CancelPreviousInput() {
        If($this.GetCurrentStateName() -NE [SMBattleStateMachine]::StatePlayerInput) {
            Return $false
        }

        If($this.IsSelectingTarget -EQ $true) {
            $this.IsSelectingTarget = $false
            $this.PendingActionSlot = [ActionSlot]::None
            $this.HighlightedTarget = $null

            Return $true
        }

        If($this.RoundPlan.Count -GT 0) {
            [Int]$LastIdx                  = $this.RoundPlan.Count - 1
            [BattleQueuedAction]$Removed   = $this.RoundPlan[$LastIdx]

            $this.RoundPlan.RemoveAt($LastIdx)

            For([Int]$Idx = 0; $Idx -LT $this.Party.Count; $Idx++) {
                If([Object]::ReferenceEquals($this.Party[$Idx], $Removed.Actor) -EQ $true) {
                    $this.CurrentInputPartyIndex = $Idx
                    $this.ActiveActor            = $this.Party[$Idx]

                    Break
                }
            }

            $this.IsSelectingTarget = $false
            $this.PendingActionSlot = [ActionSlot]::None
            $this.HighlightedTarget = $null

            Return $true
        }

        Return $false
    }

    [Void]AdvanceToNextInputMember(
        [Int]$StartIndex,
        [Context]$Context
    ) {
        [Int]$NextIdx = -1

        For([Int]$Idx = $StartIndex; $Idx -LT $this.Party.Count; $Idx++) {
            If($this.Party[$Idx].IsAlive() -EQ $true) {
                $NextIdx = $Idx

                Break
            }
        }

        If($NextIdx -GE 0) {
            $this.CurrentInputPartyIndex = $NextIdx
            $this.ActiveActor            = $this.Party[$NextIdx]
        } Else {
            $this.CurrentInputPartyIndex = -1
            $this.ActiveActor            = $null

            $this.StateMachine.Trigger([SMBattleStateMachine]::TransitionLockActions, $this.PrepareContext($Context))
        }
    }

    [Void]QueueEnemyActions() {
        [List[Entity]]$LivingParty   = [List[Entity]]::new()
        [List[Entity]]$LivingEnemies = [List[Entity]]::new()

        Foreach($Member in $this.Party) {
            If($Member.IsAlive() -EQ $true) {
                $LivingParty.Add($Member)
            }
        }

        Foreach($Enemy in $this.EnemySquad) {
            If($Enemy.IsAlive() -EQ $true) {
                $LivingEnemies.Add($Enemy)
            }
        }

        Foreach($Enemy in $this.EnemySquad) {
            If($Enemy.IsAlive() -EQ $false) {
                Continue
            }

            [BattleAction]$AiAction = $Enemy.SelectAiAction()
            [Entity]$AiTarget       = $null

            If($AiAction.TargetScope -EQ [BattleTargetScope]::Self) {
                $AiTarget = $Enemy
            } Elseif(($AiAction.TargetScope -EQ [BattleTargetScope]::AllySingle) -AND ($LivingEnemies.Count -GT 0)) {
                [Int]$Idx = Get-Random -Minimum 0 -Maximum $LivingEnemies.Count
                $AiTarget = $LivingEnemies[$Idx]
            } Elseif($LivingParty.Count -GT 0) {
                [Int]$Idx = Get-Random -Minimum 0 -Maximum $LivingParty.Count
                $AiTarget = $LivingParty[$Idx]
            }

            [Double]$InitScore          = [BattleCalculator]::ComputeInitiative($Enemy)
            [BattleQueuedAction]$Queued = [BattleQueuedAction]::new($Enemy, $false, [ActionSlot]::None, $AiAction, $AiTarget, $InitScore)

            $this.RoundPlan.Add($Queued)
        }
    }

    [Void]BuildExecutionQueue() {
        $this.ActionQueue.Clear()

        [List[BattleQueuedAction]]$Sorted = [List[BattleQueuedAction]]::new($this.RoundPlan)

        For([Int]$I = 1; $I -LT $Sorted.Count; $I++) {
            [BattleQueuedAction]$Current = $Sorted[$I]
            [Int]$J                      = $I - 1

            While(($J -GE 0) -AND ($Sorted[$J].InitiativeScore -LT $Current.InitiativeScore)) {
                $Sorted[$J + 1] = $Sorted[$J]
                $J--
            }

            $Sorted[$J + 1] = $Current
        }

        Foreach($Item in $Sorted) {
            $this.ActionQueue.Add($Item)
        }
    }

    [Void]StepExecution(
        [Context]$Context
    ) {
        If($this.GetCurrentStateName() -NE [SMBattleStateMachine]::StateTurnExecution) {
            Return
        }

        While($this.NextExecutionIndex -LT $this.ActionQueue.Count) {
            [BattleQueuedAction]$Queued = $this.ActionQueue[$this.NextExecutionIndex]
            $this.NextExecutionIndex++

            If($Queued.Actor.IsAlive() -EQ $false) {
                Continue
            }

            $this.ActiveActor = $Queued.Actor

            [BattleActionResult]$Result = [BattleCalculator]::ExecuteTurn($Queued, $this.Party, $this.EnemySquad)

            Foreach($Line in $Result.LogMessages) {
                $this.AppendLog($Line)
            }

            If($this.AreAllEnemiesDefeated() -EQ $true) {
                $this.StateMachine.Trigger([SMBattleStateMachine]::TransitionVictory, $this.PrepareContext($Context))

                Return
            }

            If($this.IsEntirePartyDefeated() -EQ $true) {
                $this.StateMachine.Trigger([SMBattleStateMachine]::TransitionDefeat, $this.PrepareContext($Context))

                Return
            }

            Break
        }

        # IF ALL REMAINING QUEUED ACTORS WERE ALREADY DEAD OR WE REACHED END OF QUEUE
        If($this.NextExecutionIndex -GE $this.ActionQueue.Count) {
            $this.StateMachine.Trigger([SMBattleStateMachine]::TransitionEndRound, $this.PrepareContext($Context))
        }
    }

    [Boolean]AreAllEnemiesDefeated() {
        Foreach($Enemy in $this.EnemySquad) {
            If($Enemy.IsAlive() -EQ $true) {
                Return $false
            }
        }

        Return ($this.EnemySquad.Count -GT 0)
    }

    [Boolean]IsEntirePartyDefeated() {
        Foreach($Member in $this.Party) {
            If($Member.IsAlive() -EQ $true) {
                Return $false
            }
        }

        Return ($this.Party.Count -GT 0)
    }

    [String]GetQueuedActionSummary(
        [PlayerEntity]$Member
    ) {
        If($null -EQ $Member) {
            Return ''
        }

        Foreach($Queued in $this.RoundPlan) {
            If([Object]::ReferenceEquals($Queued.Actor, $Member) -EQ $true) {
                [String]$TargetName = ($null -NE $Queued.PrimaryTarget) ? $Queued.PrimaryTarget.Name : ''

                If($TargetName.Length -GT 0) {
                    Return "$($Queued.Action.Name) -> $($TargetName)"
                }

                Return "$($Queued.Action.Name)"
            }
        }

        Return ''
    }

    [Void]AppendLog(
        [String]$Message
    ) {
        If([String]::IsNullOrEmpty($Message) -EQ $true) {
            Return
        }

        $this.CombatLog.Add($Message)
    }
}
