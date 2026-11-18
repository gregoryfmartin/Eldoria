using namespace System

Set-StrictMode -Version Latest





###############################################################################
#
# SM BATTLE INIT
#
###############################################################################

Class SMBattleInit : SMState {
    SMBattleInit() : base('SMBattleInit') {
        $this.OnEnter = {
            Param(
                [Context]$Context
            )

            If(($null -NE $Context) -AND ($Context.References.ContainsKey([SMBattleStateMachine]::ContextSelfBattleManager) -EQ $true)) {
                $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager].Publish('SMBattleInit_OnEnter', $Context)
            }
        }

        $this.OnExit = {
            Param(
                [Context]$Context
            )

            If(($null -NE $Context) -AND ($Context.References.ContainsKey([SMBattleStateMachine]::ContextSelfBattleManager) -EQ $true)) {
                $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager].Publish('SMBattleInit_OnExit', $Context)
            }
        }

        $this.OnUpdate = {
            Param(
                [Context]$Context
            )

            If(($null -NE $Context) -AND ($Context.References.ContainsKey([SMBattleStateMachine]::ContextSelfBattleManager) -EQ $true)) {
                $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager].Publish('SMBattleInit_OnUpdate', $Context)
            }
        }
    }
}





###############################################################################
#
# SM BATTLE PLAYER INPUT
#
###############################################################################

Class SMBattlePlayerInput : SMState {
    SMBattlePlayerInput() : base('SMBattlePlayerInput') {
        $this.OnEnter = {
            Param(
                [Context]$Context
            )

            If(($null -NE $Context) -AND ($Context.References.ContainsKey([SMBattleStateMachine]::ContextSelfBattleManager) -EQ $true)) {
                $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager].Publish('SMBattlePlayerInput_OnEnter', $Context)
            }
        }

        $this.OnExit = {
            Param(
                [Context]$Context
            )

            If(($null -NE $Context) -AND ($Context.References.ContainsKey([SMBattleStateMachine]::ContextSelfBattleManager) -EQ $true)) {
                $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager].Publish('SMBattlePlayerInput_OnExit', $Context)
            }
        }

        $this.OnUpdate = {
            Param(
                [Context]$Context
            )

            If(($null -NE $Context) -AND ($Context.References.ContainsKey([SMBattleStateMachine]::ContextSelfBattleManager) -EQ $true)) {
                $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager].Publish('SMBattlePlayerInput_OnUpdate', $Context)
            }
        }
    }
}





###############################################################################
#
# SM BATTLE TURN ORDER
#
###############################################################################

Class SMBattleTurnOrder : SMState {
    SMBattleTurnOrder() : base('SMBattleTurnOrder') {
        $this.OnEnter = {
            Param(
                [Context]$Context
            )

            If(($null -NE $Context) -AND ($Context.References.ContainsKey([SMBattleStateMachine]::ContextSelfBattleManager) -EQ $true)) {
                $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager].Publish('SMBattleTurnOrder_OnEnter', $Context)
            }
        }

        $this.OnExit = {
            Param(
                [Context]$Context
            )

            If(($null -NE $Context) -AND ($Context.References.ContainsKey([SMBattleStateMachine]::ContextSelfBattleManager) -EQ $true)) {
                $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager].Publish('SMBattleTurnOrder_OnExit', $Context)
            }
        }

        $this.OnUpdate = {
            Param(
                [Context]$Context
            )

            If(($null -NE $Context) -AND ($Context.References.ContainsKey([SMBattleStateMachine]::ContextSelfBattleManager) -EQ $true)) {
                $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager].Publish('SMBattleTurnOrder_OnUpdate', $Context)
            }
        }
    }
}





###############################################################################
#
# SM BATTLE TURN EXECUTION
#
###############################################################################

Class SMBattleTurnExecution : SMState {
    SMBattleTurnExecution() : base('SMBattleTurnExecution') {
        $this.OnEnter = {
            Param(
                [Context]$Context
            )

            If(($null -NE $Context) -AND ($Context.References.ContainsKey([SMBattleStateMachine]::ContextSelfBattleManager) -EQ $true)) {
                $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager].Publish('SMBattleTurnExecution_OnEnter', $Context)
            }
        }

        $this.OnExit = {
            Param(
                [Context]$Context
            )

            If(($null -NE $Context) -AND ($Context.References.ContainsKey([SMBattleStateMachine]::ContextSelfBattleManager) -EQ $true)) {
                $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager].Publish('SMBattleTurnExecution_OnExit', $Context)
            }
        }

        $this.OnUpdate = {
            Param(
                [Context]$Context
            )

            If(($null -NE $Context) -AND ($Context.References.ContainsKey([SMBattleStateMachine]::ContextSelfBattleManager) -EQ $true)) {
                $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager].Publish('SMBattleTurnExecution_OnUpdate', $Context)
            }
        }
    }
}





###############################################################################
#
# SM BATTLE ROUND END
#
###############################################################################

Class SMBattleRoundEnd : SMState {
    SMBattleRoundEnd() : base('SMBattleRoundEnd') {
        $this.OnEnter = {
            Param(
                [Context]$Context
            )

            If(($null -NE $Context) -AND ($Context.References.ContainsKey([SMBattleStateMachine]::ContextSelfBattleManager) -EQ $true)) {
                $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager].Publish('SMBattleRoundEnd_OnEnter', $Context)
            }
        }

        $this.OnExit = {
            Param(
                [Context]$Context
            )

            If(($null -NE $Context) -AND ($Context.References.ContainsKey([SMBattleStateMachine]::ContextSelfBattleManager) -EQ $true)) {
                $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager].Publish('SMBattleRoundEnd_OnExit', $Context)
            }
        }

        $this.OnUpdate = {
            Param(
                [Context]$Context
            )

            If(($null -NE $Context) -AND ($Context.References.ContainsKey([SMBattleStateMachine]::ContextSelfBattleManager) -EQ $true)) {
                $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager].Publish('SMBattleRoundEnd_OnUpdate', $Context)
            }
        }
    }
}





###############################################################################
#
# SM BATTLE VICTORY
#
###############################################################################

Class SMBattleVictory : SMState {
    SMBattleVictory() : base('SMBattleVictory') {
        $this.OnEnter = {
            Param(
                [Context]$Context
            )

            If(($null -NE $Context) -AND ($Context.References.ContainsKey([SMBattleStateMachine]::ContextSelfBattleManager) -EQ $true)) {
                $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager].Publish('SMBattleVictory_OnEnter', $Context)
            }
        }

        $this.OnExit = {
            Param(
                [Context]$Context
            )

            If(($null -NE $Context) -AND ($Context.References.ContainsKey([SMBattleStateMachine]::ContextSelfBattleManager) -EQ $true)) {
                $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager].Publish('SMBattleVictory_OnExit', $Context)
            }
        }

        $this.OnUpdate = {
            Param(
                [Context]$Context
            )

            If(($null -NE $Context) -AND ($Context.References.ContainsKey([SMBattleStateMachine]::ContextSelfBattleManager) -EQ $true)) {
                $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager].Publish('SMBattleVictory_OnUpdate', $Context)
            }
        }
    }
}





###############################################################################
#
# SM BATTLE DEFEAT
#
###############################################################################

Class SMBattleDefeat : SMState {
    SMBattleDefeat() : base('SMBattleDefeat') {
        $this.OnEnter = {
            Param(
                [Context]$Context
            )

            If(($null -NE $Context) -AND ($Context.References.ContainsKey([SMBattleStateMachine]::ContextSelfBattleManager) -EQ $true)) {
                $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager].Publish('SMBattleDefeat_OnEnter', $Context)
            }
        }

        $this.OnExit = {
            Param(
                [Context]$Context
            )

            If(($null -NE $Context) -AND ($Context.References.ContainsKey([SMBattleStateMachine]::ContextSelfBattleManager) -EQ $true)) {
                $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager].Publish('SMBattleDefeat_OnExit', $Context)
            }
        }

        $this.OnUpdate = {
            Param(
                [Context]$Context
            )

            If(($null -NE $Context) -AND ($Context.References.ContainsKey([SMBattleStateMachine]::ContextSelfBattleManager) -EQ $true)) {
                $Context.References[[SMBattleStateMachine]::ContextSelfBattleManager].Publish('SMBattleDefeat_OnUpdate', $Context)
            }
        }
    }
}





###############################################################################
#
# SM BATTLE STATE MACHINE
#
# DRIVES THE TURN-BASED NVN COMBAT LOOP ACROSS INITIALIZATION, PARTY INPUT,
# INITIATIVE ORDERING, SEQUENTIAL ACTION EXECUTION, ROUND-END RESOLUTION, AND
# VICTORY OR DEFEAT OUTCOMES.
#
###############################################################################

Class SMBattleStateMachine : SMStateMachine {
    Static [String]$ContextSelfBattleManager = 'SelfBattleManager'
    Static [String]$StateInit                = 'SMBattleInit'
    Static [String]$StatePlayerInput         = 'SMBattlePlayerInput'
    Static [String]$StateTurnOrder           = 'SMBattleTurnOrder'
    Static [String]$StateTurnExecution       = 'SMBattleTurnExecution'
    Static [String]$StateRoundEnd            = 'SMBattleRoundEnd'
    Static [String]$StateVictory             = 'SMBattleVictory'
    Static [String]$StateDefeat              = 'SMBattleDefeat'
    Static [String]$TransitionStartInput     = 'StartInput'
    Static [String]$TransitionLockActions    = 'LockActions'
    Static [String]$TransitionBeginExecution = 'BeginExecution'
    Static [String]$TransitionEndRound       = 'EndRound'
    Static [String]$TransitionNextRound      = 'NextRound'
    Static [String]$TransitionVictory        = 'Victory'
    Static [String]$TransitionDefeat         = 'Defeat'
    Static [String]$TransitionReset          = 'Reset'

    SMBattleStateMachine() : base('SMBattleInit') {
        $this.AddStates(@(
            [SMBattleInit]::new(),
            [SMBattlePlayerInput]::new(),
            [SMBattleTurnOrder]::new(),
            [SMBattleTurnExecution]::new(),
            [SMBattleRoundEnd]::new(),
            [SMBattleVictory]::new(),
            [SMBattleDefeat]::new()
        ))

        $this.AddTransitions(@(
            [SMTransition]::new(
                [SMBattleStateMachine]::StateInit,
                [SMBattleStateMachine]::TransitionStartInput,
                [SMBattleStateMachine]::StatePlayerInput
            ),
            [SMTransition]::new(
                [SMBattleStateMachine]::StatePlayerInput,
                [SMBattleStateMachine]::TransitionLockActions,
                [SMBattleStateMachine]::StateTurnOrder
            ),
            [SMTransition]::new(
                [SMBattleStateMachine]::StatePlayerInput,
                [SMBattleStateMachine]::TransitionVictory,
                [SMBattleStateMachine]::StateVictory
            ),
            [SMTransition]::new(
                [SMBattleStateMachine]::StatePlayerInput,
                [SMBattleStateMachine]::TransitionDefeat,
                [SMBattleStateMachine]::StateDefeat
            ),
            [SMTransition]::new(
                [SMBattleStateMachine]::StateTurnOrder,
                [SMBattleStateMachine]::TransitionBeginExecution,
                [SMBattleStateMachine]::StateTurnExecution
            ),
            [SMTransition]::new(
                [SMBattleStateMachine]::StateTurnExecution,
                [SMBattleStateMachine]::TransitionEndRound,
                [SMBattleStateMachine]::StateRoundEnd
            ),
            [SMTransition]::new(
                [SMBattleStateMachine]::StateTurnExecution,
                [SMBattleStateMachine]::TransitionVictory,
                [SMBattleStateMachine]::StateVictory
            ),
            [SMTransition]::new(
                [SMBattleStateMachine]::StateTurnExecution,
                [SMBattleStateMachine]::TransitionDefeat,
                [SMBattleStateMachine]::StateDefeat
            ),
            [SMTransition]::new(
                [SMBattleStateMachine]::StateRoundEnd,
                [SMBattleStateMachine]::TransitionNextRound,
                [SMBattleStateMachine]::StatePlayerInput
            ),
            [SMTransition]::new(
                [SMBattleStateMachine]::StateRoundEnd,
                [SMBattleStateMachine]::TransitionVictory,
                [SMBattleStateMachine]::StateVictory
            ),
            [SMTransition]::new(
                [SMBattleStateMachine]::StateRoundEnd,
                [SMBattleStateMachine]::TransitionDefeat,
                [SMBattleStateMachine]::StateDefeat
            ),
            [SMTransition]::new(
                [SMBattleStateMachine]::StateInit,
                [SMBattleStateMachine]::TransitionReset,
                [SMBattleStateMachine]::StateInit
            ),
            [SMTransition]::new(
                [SMBattleStateMachine]::StatePlayerInput,
                [SMBattleStateMachine]::TransitionReset,
                [SMBattleStateMachine]::StateInit
            ),
            [SMTransition]::new(
                [SMBattleStateMachine]::StateTurnOrder,
                [SMBattleStateMachine]::TransitionReset,
                [SMBattleStateMachine]::StateInit
            ),
            [SMTransition]::new(
                [SMBattleStateMachine]::StateTurnExecution,
                [SMBattleStateMachine]::TransitionReset,
                [SMBattleStateMachine]::StateInit
            ),
            [SMTransition]::new(
                [SMBattleStateMachine]::StateRoundEnd,
                [SMBattleStateMachine]::TransitionReset,
                [SMBattleStateMachine]::StateInit
            ),
            [SMTransition]::new(
                [SMBattleStateMachine]::StateVictory,
                [SMBattleStateMachine]::TransitionReset,
                [SMBattleStateMachine]::StateInit
            ),
            [SMTransition]::new(
                [SMBattleStateMachine]::StateDefeat,
                [SMBattleStateMachine]::TransitionReset,
                [SMBattleStateMachine]::StateInit
            )
        ))
    }
}
