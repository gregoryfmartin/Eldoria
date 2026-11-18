using namespace System
using namespace System.Collections.Generic

Set-StrictMode -Version Latest





###############################################################################
#
# GS COMMON ELEMENTS TEST SCREEN
#
# DEDICATED TEST STATE EXERCISING UIPANEL FOCUS FLOW AND COMMON UI CONTROLS
# (UILABEL, UITEXTINPUT, UIRADIOBUTTON, UINUMBERSPINNER, UIPROGRESSBAR, UILIST,
# UIMENU, AND UIBUTTON).
#
###############################################################################

Class GSCommonElementsTestScreen : SMState {
    [UIPanel]$TestPanel
    [ClampableInt]$StatValue
    [UILabel]$StatusLabel
    [UITextInput]$NameInput
    [UIRadioButton]$ClassWarriorRadio
    [UIRadioButton]$ClassMageRadio
    [UIRadioButton]$ClassRogueRadio
    [UINumberSpinner]$StatSpinner
    [UIProgressBar]$StatProgressBar
    [UIList]$ItemList
    [UIMenu]$ActionMenu
    [UIButton]$ConfirmButton

    GSCommonElementsTestScreen() : base('GSCommonElementsTestScreen') {
        [GSCommonElementsTestScreen]$Screen = $this

        $this.StatValue             = [ClampableInt]::new(50, 0, 100)
        $this.TestPanel             = [UIPanel]::new()
        $this.TestPanel.LeftTop     = [ATCoordinates]::new(2, 3)
        $this.TestPanel.RightBottom = [ATCoordinates]::new(24, 79)

        $this.TestPanel.UpdateDimensions()
        $this.TestPanel.SetupTitle(
            'Common Elements Test',
            [ColorLibrary]::TextColor
        )

        $this.NameInput = [UITextInput]::new(
            'Enter name',
            [ATCoordinates]::new(4, 18),
            12,
            ''
        )
        $this.NameInput.OnChange = {
            Param(
                [UITextInput]$ChangedInput
            )

            $Screen.UpdateStatus('Name')
        }.GetNewClosure()
        $this.NameInput.OnSubmit = {
            Param(
                [Context]$SubmitContext
            )

            $Screen.UpdateStatus('Name Submit')
        }.GetNewClosure()

        $this.ClassWarriorRadio = [UIRadioButton]::new(
            'Warrior',
            [ATCoordinates]::new(6, 18),
            'ClassGroup',
            $true
        )
        $this.ClassMageRadio = [UIRadioButton]::new(
            'Mage',
            [ATCoordinates]::new(6, 30),
            'ClassGroup',
            $false
        )
        $this.ClassRogueRadio = [UIRadioButton]::new(
            'Rogue',
            [ATCoordinates]::new(6, 40),
            'ClassGroup',
            $false
        )

        [ScriptBlock]$OnClassSelected = {
            Param(
                [UIRadioButton]$SelectedRadio
            )

            $Screen.UpdateStatus('Class')
        }.GetNewClosure()

        $this.ClassWarriorRadio.OnSelect = $OnClassSelected
        $this.ClassMageRadio.OnSelect    = $OnClassSelected
        $this.ClassRogueRadio.OnSelect   = $OnClassSelected

        $this.StatSpinner = [UINumberSpinner]::new(
            [ATCoordinates]::new(8, 18),
            $this.StatValue,
            5
        )
        $this.StatSpinner.OnValueChanged = {
            Param(
                [UINumberSpinner]$ChangedSpinner
            )

            $Screen.UpdateStatus('Power')
        }.GetNewClosure()

        $this.StatProgressBar = [UIProgressBar]::new(
            [ATCoordinates]::new(8, 28),
            $this.StatValue,
            20,
            $true,
            [ColorLibrary]::UIProgressBarFilled
        )

        $this.ItemList = [UIList]::new(
            [ATCoordinates]::new(11, 5),
            @('Health Potion', 'Mana Elixir', 'Iron Shield', 'Silver Key', 'Torch'),
            4
        )
        $this.ItemList.OnSelectionChanged = {
            Param(
                [UIList]$ChangedList
            )

            $Screen.UpdateStatus('Item')
        }.GetNewClosure()

        [Hashtable[]]$MenuEntries = @(
            @{
                Label  = 'Boost Power (+10)'
                Action = {
                    Param(
                        [Context]$ActionContext
                    )

                    [Int]$TargetPower = [Math]::Clamp(($Screen.StatValue.Value + 10), $Screen.StatValue.Floor, $Screen.StatValue.Ceiling)

                    $Screen.StatSpinner.SetValue($TargetPower)
                    $Screen.StatProgressBar.SetValue($Screen.StatValue.Value)
                    $Screen.UpdateStatus('Boost +10')
                }.GetNewClosure()
            },
            @{
                Label  = 'Drain Power (-10)'
                Action = {
                    Param(
                        [Context]$ActionContext
                    )

                    [Int]$TargetPower = [Math]::Clamp(($Screen.StatValue.Value - 10), $Screen.StatValue.Floor, $Screen.StatValue.Ceiling)

                    $Screen.StatSpinner.SetValue($TargetPower)
                    $Screen.StatProgressBar.SetValue($Screen.StatValue.Value)
                    $Screen.UpdateStatus('Drain -10')
                }.GetNewClosure()
            },
            @{
                Label  = 'Reset Defaults'
                Action = {
                    Param(
                        [Context]$ActionContext
                    )

                    $Screen.ResetDefaults()
                }.GetNewClosure()
            },
            @{
                Label   = 'Locked Action'
                Enabled = $false
                Action  = {
                    Param(
                        [Context]$ActionContext
                    )

                    $Screen.UpdateStatus('Locked')
                }.GetNewClosure()
            }
        )

        $this.ActionMenu = [UIMenu]::new(
            [ATCoordinates]::new(11, 38),
            $MenuEntries
        )

        $this.ConfirmButton = [UIButton]::new(
            'Confirm Selection',
            [ATCoordinates]::new(17, 5),
            {
                Param(
                    [Context]$ActionContext
                )

                $Screen.UpdateStatus('Confirmed')
            }.GetNewClosure()
        )

        $this.StatusLabel = [UILabel]::new(
            '',
            [ATCoordinates]::new(19, 18),
            [ColorLibrary]::AppleCyanLight
        )

        $this.TestPanel.UiElementListing[0]  = [UILabel]::new('Name      :', [ATCoordinates]::new(4, 5), [ColorLibrary]::TextColor)
        $this.TestPanel.UiElementListing[1]  = $this.NameInput
        $this.TestPanel.UiElementListing[2]  = [UILabel]::new('Class     :', [ATCoordinates]::new(6, 5), [ColorLibrary]::TextColor)
        $this.TestPanel.UiElementListing[3]  = $this.ClassWarriorRadio
        $this.TestPanel.UiElementListing[4]  = $this.ClassMageRadio
        $this.TestPanel.UiElementListing[5]  = $this.ClassRogueRadio
        $this.TestPanel.UiElementListing[6]  = [UILabel]::new('Power     :', [ATCoordinates]::new(8, 5), [ColorLibrary]::TextColor)
        $this.TestPanel.UiElementListing[7]  = $this.StatSpinner
        $this.TestPanel.UiElementListing[8]  = $this.StatProgressBar
        $this.TestPanel.UiElementListing[9]  = [UILabel]::new('Inventory :', [ATCoordinates]::new(10, 5), [ColorLibrary]::TextColor)
        $this.TestPanel.UiElementListing[10] = $this.ItemList
        $this.TestPanel.UiElementListing[11] = [UILabel]::new('Actions   :', [ATCoordinates]::new(10, 38), [ColorLibrary]::TextColor)
        $this.TestPanel.UiElementListing[12] = $this.ActionMenu
        $this.TestPanel.UiElementListing[13] = $this.ConfirmButton
        $this.TestPanel.UiElementListing[14] = [UILabel]::new('Status    :', [ATCoordinates]::new(19, 5), [ColorLibrary]::TextColor)
        $this.TestPanel.UiElementListing[15] = $this.StatusLabel
        $this.TestPanel.UiElementListing[16] = [UILabel]::new('[Tab/Shift+Tab] Focus  [Space/Enter] Activate  [Arrows] Nav/Adj', [ATCoordinates]::new(21, 5), [ColorLibrary]::TextColor)
        $this.TestPanel.UiElementListing[17] = [UILabel]::new('[F1] Toggle Panel Active/Inactive', [ATCoordinates]::new(22, 5), [ColorLibrary]::TextColor)

        $this.UpdateStatus('Ready')

        $this.OnEnter = {
            Param(
                [Context]$Context
            )

            Confirm-Context $Context

            [GSCommonElementsTestScreen]$SelfState = $Context.References[[SMState]::ContextSelfState]

            Write-Host "$([ATControlSequences]::CursorHide)" -NoNewline

            If([Console]::IsOutputRedirected -EQ $false) {
                Clear-Host
            }

            $SelfState.TestPanel.Activate($Context)
            $SelfState.TestPanel.FocusFirst($Context)
        }

        $this.OnExit = {
            Param(
                [Context]$Context
            )

            Confirm-Context $Context

            If([Console]::IsOutputRedirected -EQ $false) {
                Clear-Host
            }
        }

        $this.OnUpdate = {
            Param(
                [Context]$Context
            )

            Confirm-Context $Context

            [GSCommonElementsTestScreen]$SelfState = $Context.References[[SMState]::ContextSelfState]
            [List[ConsoleKeyInfo]]$KeysPressed    = $Context.References[[SMState]::ContextKeysPressed]
            [List[ConsoleKeyInfo]]$PanelKeys      = [List[ConsoleKeyInfo]]::new()

            If($null -NE $KeysPressed) {
                Foreach($KeyInfo in $KeysPressed) {
                    If($KeyInfo.Key -EQ [ConsoleKey]::F1) {
                        $SelfState.TogglePanelActive($Context)
                    } Elseif($KeyInfo.Key -EQ [ConsoleKey]::Tab) {
                        If($SelfState.TestPanel.IsActive() -EQ $true) {
                            If(($KeyInfo.Modifiers -BAND [ConsoleModifiers]::Shift) -EQ [ConsoleModifiers]::Shift) {
                                $SelfState.TestPanel.FocusPrevious($Context)
                            } Else {
                                $SelfState.TestPanel.FocusNext($Context)
                            }
                        }
                    } Else {
                        $PanelKeys.Add($KeyInfo)
                    }
                }

                $Context.References[[SMState]::ContextKeysPressed] = $PanelKeys
            }

            $SelfState.TestPanel.Update($Context)

            If($null -NE $KeysPressed) {
                $Context.References[[SMState]::ContextKeysPressed] = $KeysPressed
            }

            Write-Host "$([ATControlSequences]::DrawOptimizeOn)" -NoNewline
            $SelfState.TestPanel.Draw()
            Write-Host "$([ATControlSequences]::DrawOptimizeOff)" -NoNewline
        }
    }

    [Void]TogglePanelActive(
        [Context]$Context
    ) {
        $this.TestPanel.ToggleActive($Context)

        If($this.TestPanel.IsActive() -EQ $true) {
            [List[Int]]$FocusableKeys = $this.TestPanel.GetFocusableElementKeys()

            If($FocusableKeys.Contains($this.TestPanel.ActiveIndex) -EQ $true) {
                $this.TestPanel.FocusElementByKey($this.TestPanel.ActiveIndex, $Context)
            } Else {
                $this.TestPanel.FocusFirst($Context)
            }

            $this.UpdateStatus('Active')
        } Else {
            $this.StatusLabel.SetText('Panel Inactive (Press F1 to Resume)')
        }
    }

    [Void]ResetDefaults() {
        $this.NameInput.SetText('')
        $this.TestPanel.SelectRadioGroupMember($this.ClassWarriorRadio)
        $this.StatSpinner.SetValue(50)
        $this.StatProgressBar.SetValue($this.StatValue.Value)
        $this.ItemList.SelectIndex(0)
        $this.UpdateStatus('Reset')
    }

    [Void]UpdateStatus(
        [String]$EventSource
    ) {
        [String]$HeroName        = ($this.NameInput.Text.Length -GT 0) ? $this.NameInput.Text : '(none)'
        [UIRadioButton]$ClassBtn = $this.TestPanel.GetSelectedRadioGroupMember('ClassGroup')
        [String]$SelectedClass   = ($null -NE $ClassBtn) ? $ClassBtn.UserData : 'None'
        [String]$SelectedItem    = $this.ItemList.GetSelectedLabel()
        [String]$SummaryText     = "$($EventSource) | $($HeroName) | $($SelectedClass) | P:$($this.StatValue.Value) | $($SelectedItem)"

        $this.StatusLabel.SetText($SummaryText)
    }
}
