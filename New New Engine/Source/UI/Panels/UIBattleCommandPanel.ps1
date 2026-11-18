using namespace System
using namespace System.Collections.Generic

Set-StrictMode -Version Latest





###############################################################################
#
# UI BATTLE COMMAND PANEL
#
# BOTTOM-LEFT BATTLE PANEL HOSTING ACTION AND TARGET SELECTION MENUS FOR THE
# ACTIVE PLAYER PARTY MEMBER.
#
###############################################################################

Class UIBattleCommandPanel : UIPanel {
    Static [Int]$WindowLTRow    = 27
    Static [Int]$WindowLTColumn = 1
    Static [Int]$WindowRBRow    = 39
    Static [Int]$WindowRBColumn = 34

    [UILabel]$PromptLabel
    [UIMenu]$Menu
    [UILabel]$HintLabel
    [BattleManager]$BoundManager
    [Boolean]$ClearMenuAreaDirty
    [String]$CachedStateKey
    [String]$CachedTitle

    UIBattleCommandPanel() : base() {
        $this.LeftTop = [ATCoordinates]::new(
            [UIBattleCommandPanel]::WindowLTRow,
            [UIBattleCommandPanel]::WindowLTColumn
        )
        $this.RightBottom = [ATCoordinates]::new(
            [UIBattleCommandPanel]::WindowRBRow,
            [UIBattleCommandPanel]::WindowRBColumn
        )

        $this.UpdateDimensions()
        $this.SetupTitle('Command', [ColorLibrary]::TextColor)

        $this.PromptLabel = [UILabel]::new(
            'Ready',
            [ATCoordinates]::new(28, 3),
            [ColorLibrary]::AppleYellowLight
        )
        $this.Menu = [UIMenu]::new(
            [ATCoordinates]::new(30, 3)
        )
        $this.Menu.VisibleItemCount = 6

        $this.HintLabel = [UILabel]::new(
            '[Up/Dn] Pick  [Enter] OK',
            [ATCoordinates]::new(37, 3),
            [ColorLibrary]::AppleCyanLight
        )

        $this.UiElementListing[0] = $this.PromptLabel
        $this.UiElementListing[1] = $this.Menu
        $this.UiElementListing[2] = $this.HintLabel

        $this.BoundManager       = $null
        $this.ClearMenuAreaDirty = $false
        $this.CachedStateKey     = ''
        $this.CachedTitle        = 'Command'
    }

    [Void]BindManager(
        [BattleManager]$Manager
    ) {
        $this.BoundManager   = $Manager
        $this.CachedStateKey = ''
    }

    [String]FitText(
        [String]$Text
    ) {
        If([String]::IsNullOrEmpty($Text) -EQ $true) {
            Return ''
        }

        If($Text.Length -GT 29) {
            Return $Text.Substring(0, 29)
        }

        Return $Text
    }

    [Void]RebuildMenu(
        [BattleManager]$Manager,
        [Context]$Context
    ) {
        [String]$StateName       = $Manager.GetCurrentStateName()
        [PlayerEntity]$Actor     = $Manager.GetCurrentInputMember()
        [UIBattleCommandPanel]$SelfPanel = $this

        If($StateName -EQ [SMBattleStateMachine]::StatePlayerInput) {
            If($null -EQ $Actor) {
                $this.Menu.ClearItems()

                Return
            }

            If($Manager.IsSelectingTarget -EQ $true) {
                [BattleAction]$PendingAct   = $Actor.ActionListing[$Manager.PendingActionSlot] -AS [BattleAction]
                [String]$ActName            = ($null -NE $PendingAct) ? $PendingAct.Name : 'Action'
                [List[Entity]]$ValidTargets = $Manager.GetValidTargetsForPendingAction()
                [List[Hashtable]]$Entries   = [List[Hashtable]]::new()

                For([Int]$Idx = 0; $Idx -LT $ValidTargets.Count; $Idx++) {
                    [Entity]$Target = $ValidTargets[$Idx]
                    [String]$Label  = $this.FitText("$($Idx + 1). $($Target.Name) ($($Target.GetCurrentHp())/$($Target.GetMaxHp()))")

                    $Entries.Add(@{
                        Label   = $Label
                        Enabled = $true
                        Action  = {
                            Param(
                                [Context]$ActionContext
                            )

                            [UIListItem]$SelectedItem = $SelfPanel.Menu.GetSelectedItem()

                            If(($null -NE $SelectedItem) -AND ($null -NE $SelectedItem.Tag) -AND ($null -NE $SelfPanel.BoundManager)) {
                                [Entity]$ChosenTarget = $SelectedItem.Tag -AS [Entity]

                                $SelfPanel.BoundManager.SelectTargetForCurrentMember($ChosenTarget) | Out-Null
                                $SelfPanel.SyncWithManager($SelfPanel.BoundManager, $ActionContext)
                            }
                        }.GetNewClosure()
                    })
                }

                $this.Menu.InitializeMenuItems($Entries.ToArray())

                For([Int]$Idx = 0; $Idx -LT $ValidTargets.Count; $Idx++) {
                    $this.Menu.Items[$Idx].Tag = $ValidTargets[$Idx]
                }

                $this.Menu.OnSelectionChanged = {
                    Param(
                        [UIList]$ChangedList
                    )

                    [UIListItem]$SelectedItem = $ChangedList.GetSelectedItem()

                    If(($null -NE $SelectedItem) -AND ($null -NE $SelfPanel.BoundManager)) {
                        $SelfPanel.BoundManager.HighlightedTarget = $SelectedItem.Tag -AS [Entity]
                    }
                }.GetNewClosure()

                If($ValidTargets.Count -GT 0) {
                    $Manager.HighlightedTarget = $ValidTargets[0]
                }

                $this.PromptLabel.SetText($this.FitText("Target for $($ActName):"))
                $this.HintLabel.SetText($this.FitText('[Enter] Confirm  [Bksp] Back'))
                $this.SetupTitle($this.FitText("$($Actor.Name): Target"), $Actor.NameColor)
            } Else {
                [ActionSlot[]]$Slots      = @([ActionSlot]::A, [ActionSlot]::B, [ActionSlot]::C, [ActionSlot]::D)
                [List[Hashtable]]$Entries = [List[Hashtable]]::new()
                [List[ActionSlot]]$UsedSlots = [List[ActionSlot]]::new()

                Foreach($Slot in $Slots) {
                    [BattleAction]$Act = $Actor.ActionListing[$Slot] -AS [BattleAction]

                    If($null -EQ $Act) {
                        Continue
                    }

                    [String]$Glyph       = [BattleAction]::GetTypeGlyph($Act.Type)
                    [String]$Label       = $this.FitText("[$($Slot)] $($Glyph) $($Act.Name) ($($Act.Uses.Value)/$($Act.Uses.Ceiling))")
                    [Boolean]$HasUses    = $Act.HasUsesRemaining()

                    $UsedSlots.Add($Slot)
                    $Entries.Add(@{
                        Label   = $Label
                        Enabled = $HasUses
                        Action  = {
                            Param(
                                [Context]$ActionContext
                            )

                            [UIListItem]$SelectedItem = $SelfPanel.Menu.GetSelectedItem()

                            If(($null -NE $SelectedItem) -AND ($null -NE $SelectedItem.Tag) -AND ($null -NE $SelfPanel.BoundManager)) {
                                [ActionSlot]$ChosenSlot = [ActionSlot]$SelectedItem.Tag

                                $SelfPanel.BoundManager.SelectActionForCurrentMember($ChosenSlot) | Out-Null
                                $SelfPanel.SyncWithManager($SelfPanel.BoundManager, $ActionContext)
                            }
                        }.GetNewClosure()
                    })
                }

                $this.Menu.InitializeMenuItems($Entries.ToArray())

                For([Int]$Idx = 0; $Idx -LT $UsedSlots.Count; $Idx++) {
                    $this.Menu.Items[$Idx].Tag = $UsedSlots[$Idx]
                }

                $this.Menu.OnSelectionChanged = $null
                $Manager.HighlightedTarget    = $null

                $this.PromptLabel.SetText($this.FitText("Action for $($Actor.Name):"))
                $this.HintLabel.SetText($this.FitText('[Up/Dn] Pick [Enter] OK [Bksp]'))
                $this.SetupTitle($this.FitText("$($Actor.Name): Action"), $Actor.NameColor)
            }

            If(($this.IsActive() -EQ $true) -AND ($this.Menu.IsFocused() -EQ $false)) {
                $this.FocusElementByKey(1, $Context)
            }
        } Else {
            $this.Menu.ClearItems()
            $this.Menu.OnSelectionChanged = $null

            If($this.Menu.IsFocused() -EQ $true) {
                $this.Menu.Unfocus($Context)
            }

            If($StateName -EQ [SMBattleStateMachine]::StateVictory) {
                $this.PromptLabel.SetText('VICTORY!')
                $this.HintLabel.SetText('[Enter] Setup   [F2] Toggle')
                $this.SetupTitle('Victory', [ColorLibrary]::BattleHpSafe)
            } Elseif($StateName -EQ [SMBattleStateMachine]::StateDefeat) {
                $this.PromptLabel.SetText('DEFEAT!')
                $this.HintLabel.SetText('[Enter] Setup   [F2] Toggle')
                $this.SetupTitle('Defeat', [ColorLibrary]::BattleHpDanger)
            } Else {
                [String]$ActorName = ($null -NE $Manager.ActiveActor) ? $Manager.ActiveActor.Name : 'Combatants'

                $this.PromptLabel.SetText($this.FitText("Executing: $($ActorName)"))
                $this.HintLabel.SetText('[Space/Enter] Fast Step')
                $this.SetupTitle('Turn Execution', [ColorLibrary]::BattleBorderActiveTurn)
            }
        }

        $this.ClearMenuAreaDirty = $true

        $this.SetAllElementsDirty()
    }

    [Void]SyncWithManager(
        [BattleManager]$Manager,
        [Context]$Context
    ) {
        If($null -EQ $Manager) {
            Return
        }

        $this.BoundManager       = $Manager
        [String]$StateName       = $Manager.GetCurrentStateName()
        [PlayerEntity]$Actor     = $Manager.GetCurrentInputMember()
        [String]$ActorId         = ($null -NE $Actor) ? $Actor.Id : 'none'
        [String]$ActiveName      = ($null -NE $Manager.ActiveActor) ? $Manager.ActiveActor.Name : 'none'
        [String]$NextStateKey    = "$($StateName)|$($Manager.RoundCounter)|$($Manager.CurrentInputPartyIndex)|$($ActorId)|$($Manager.IsSelectingTarget)|$($Manager.PendingActionSlot)|$($ActiveName)"

        If($NextStateKey -NE $this.CachedStateKey) {
            $this.CachedStateKey = $NextStateKey

            $this.RebuildMenu($Manager, $Context)
        }
    }

    [Void]Draw() {
        If($this.ClearMenuAreaDirty -EQ $true) {
            [String]$ClearBuffer = ''
            [String]$BlankRow    = ' ' * 31

            For([Int]$RowIdx = 30; $RowIdx -LE 35; $RowIdx++) {
                [ATCoordinates]$Coord = [ATCoordinates]::new($RowIdx, 3)
                $ClearBuffer         += "$($Coord.ToAnsiControlSequenceString())$($BlankRow)"
            }

            Write-Host "$($ClearBuffer)" -NoNewline

            $this.ClearMenuAreaDirty = $false
        }

        ([UIPanel]$this).Draw()
    }
}
