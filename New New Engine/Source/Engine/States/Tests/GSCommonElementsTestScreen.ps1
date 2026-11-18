using namespace System
using namespace System.Collections.Generic

Set-StrictMode -Version Latest





###############################################################################
#
# GS COMMON ELEMENTS TEST SCREEN
#
# DEDICATED TEST STATE EXERCISING UITABCONTAINER, UITABGROUP, UITAB, AND ALL
# COMMON UI CONTROLS (UILABEL, UITEXTINPUT, UIRADIOBUTTON, UINUMBERSPINNER,
# UIPROGRESSBAR, UILIST, UIMENU, AND UIBUTTON).
#
###############################################################################

Class GSCommonElementsTestScreen : SMState {
    [UITabContainer]$TabContainer
    [UIPanel]$CharacterPagePanel
    [UIPanel]$StatsPagePanel
    [UIPanel]$InventoryPagePanel
    [UIPanel]$FooterPanel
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

        $this.StatValue          = [ClampableInt]::new(50, 0, 100)
        $this.CharacterPagePanel = [UIPanel]::new()
        $this.StatsPagePanel     = [UIPanel]::new()
        $this.InventoryPagePanel = [UIPanel]::new()
        $this.FooterPanel        = [UIPanel]::new()
        $this.TabContainer       = [UITabContainer]::new(
            [ATCoordinates]::new(2, 3),
            [ATCoordinates]::new(19, 79),
            [UITabAlignment]::Top
        )

        $this.TabContainer.SetupTitle(
            'Common Elements',
            [ColorLibrary]::TextColor
        )

        $this.NameInput = [UITextInput]::new(
            'Enter name',
            [ATCoordinates]::new(5, 19),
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
            [ATCoordinates]::new(7, 19),
            'ClassGroup',
            $true
        )
        $this.ClassMageRadio = [UIRadioButton]::new(
            'Mage',
            [ATCoordinates]::new(7, 31),
            'ClassGroup',
            $false
        )
        $this.ClassRogueRadio = [UIRadioButton]::new(
            'Rogue',
            [ATCoordinates]::new(7, 41),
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

        $this.ConfirmButton = [UIButton]::new(
            'Confirm Selection',
            [ATCoordinates]::new(12, 6),
            {
                Param(
                    [Context]$ActionContext
                )

                $Screen.UpdateStatus('Confirmed')
            }.GetNewClosure()
        )

        $this.CharacterPagePanel.UiElementListing[0] = [UILabel]::new('Name      :', [ATCoordinates]::new(5, 6), [ColorLibrary]::TextColor)
        $this.CharacterPagePanel.UiElementListing[1] = $this.NameInput
        $this.CharacterPagePanel.UiElementListing[2] = [UILabel]::new('Class     :', [ATCoordinates]::new(7, 6), [ColorLibrary]::TextColor)
        $this.CharacterPagePanel.UiElementListing[3] = $this.ClassWarriorRadio
        $this.CharacterPagePanel.UiElementListing[4] = $this.ClassMageRadio
        $this.CharacterPagePanel.UiElementListing[5] = $this.ClassRogueRadio
        $this.CharacterPagePanel.UiElementListing[6] = [UILabel]::new('Hint      :', [ATCoordinates]::new(9, 6), [ColorLibrary]::TextColor)
        $this.CharacterPagePanel.UiElementListing[7] = [UILabel]::new('Tab cycles controls; Left/Right on tabs switches pages.', [ATCoordinates]::new(9, 19), [ColorLibrary]::TextColor)
        $this.CharacterPagePanel.UiElementListing[8] = $this.ConfirmButton

        $this.StatSpinner = [UINumberSpinner]::new(
            [ATCoordinates]::new(5, 19),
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
            [ATCoordinates]::new(5, 29),
            $this.StatValue,
            20,
            $true,
            [ColorLibrary]::UIProgressBarFilled
        )

        $this.StatsPagePanel.UiElementListing[0] = [UILabel]::new('Power     :', [ATCoordinates]::new(5, 6), [ColorLibrary]::TextColor)
        $this.StatsPagePanel.UiElementListing[1] = $this.StatSpinner
        $this.StatsPagePanel.UiElementListing[2] = $this.StatProgressBar
        $this.StatsPagePanel.UiElementListing[3] = [UILabel]::new('Tip       :', [ATCoordinates]::new(8, 6), [ColorLibrary]::TextColor)
        $this.StatsPagePanel.UiElementListing[4] = [UILabel]::new('Focus the spinner and use Left/Right arrows (+/-5).', [ATCoordinates]::new(8, 19), [ColorLibrary]::TextColor)

        $this.ItemList = [UIList]::new(
            [ATCoordinates]::new(6, 6),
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
            [ATCoordinates]::new(6, 38),
            $MenuEntries
        )

        $this.InventoryPagePanel.UiElementListing[0] = [UILabel]::new('Inventory :', [ATCoordinates]::new(5, 6), [ColorLibrary]::TextColor)
        $this.InventoryPagePanel.UiElementListing[1] = $this.ItemList
        $this.InventoryPagePanel.UiElementListing[2] = [UILabel]::new('Actions   :', [ATCoordinates]::new(5, 38), [ColorLibrary]::TextColor)
        $this.InventoryPagePanel.UiElementListing[3] = $this.ActionMenu

        $this.TabContainer.AddTab('Character', $this.CharacterPagePanel) | Out-Null
        $this.TabContainer.AddTab('Stats', $this.StatsPagePanel)         | Out-Null
        $this.TabContainer.AddTab('Inventory', $this.InventoryPagePanel) | Out-Null

        $this.StatusLabel = [UILabel]::new(
            '',
            [ATCoordinates]::new(21, 18),
            [ColorLibrary]::AppleCyanLight
        )

        $this.FooterPanel.UiElementListing[0] = [UILabel]::new('Status    :', [ATCoordinates]::new(21, 5), [ColorLibrary]::TextColor)
        $this.FooterPanel.UiElementListing[1] = $this.StatusLabel
        $this.FooterPanel.UiElementListing[2] = [UILabel]::new('[Tab/Shift+Tab] Focus  [Left/Right on Tabs] Switch Tab  [Space/Enter] Act', [ATCoordinates]::new(22, 5), [ColorLibrary]::TextColor)
        $this.FooterPanel.UiElementListing[3] = [UILabel]::new('[F1] Toggle Active/Inactive  [F2] Toggle Top/Bottom Tabs', [ATCoordinates]::new(23, 5), [ColorLibrary]::TextColor)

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

            $SelfState.TabContainer.Activate($Context)
            $SelfState.FooterPanel.Activate($Context)
            $SelfState.TabContainer.FocusFirst($Context)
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
                        $SelfState.ToggleContainerActive($Context)
                    } Elseif($KeyInfo.Key -EQ [ConsoleKey]::F2) {
                        $SelfState.ToggleTabAlignment()
                    } Elseif($KeyInfo.Key -EQ [ConsoleKey]::Tab) {
                        If($SelfState.TabContainer.IsActive() -EQ $true) {
                            If(($KeyInfo.Modifiers -BAND [ConsoleModifiers]::Shift) -EQ [ConsoleModifiers]::Shift) {
                                $SelfState.TabContainer.FocusPrevious($Context)
                            } Else {
                                $SelfState.TabContainer.FocusNext($Context)
                            }
                        }
                    } Else {
                        $PanelKeys.Add($KeyInfo)
                    }
                }

                $Context.References[[SMState]::ContextKeysPressed] = $PanelKeys
            }

            $SelfState.TabContainer.Update($Context)
            $SelfState.FooterPanel.Update($Context)

            If($null -NE $KeysPressed) {
                $Context.References[[SMState]::ContextKeysPressed] = $KeysPressed
            }

            Write-Host "$([ATControlSequences]::DrawOptimizeOn)" -NoNewline
            $SelfState.TabContainer.Draw()
            $SelfState.FooterPanel.Draw()
            Write-Host "$([ATControlSequences]::DrawOptimizeOff)" -NoNewline
        }
    }

    [Void]ToggleContainerActive(
        [Context]$Context
    ) {
        $this.TabContainer.ToggleActive($Context)

        If($this.TabContainer.IsActive() -EQ $true) {
            $this.TabContainer.FocusFirst($Context)
            $this.UpdateStatus('Active')
        } Else {
            $this.StatusLabel.SetText('TabContainer Inactive (Press F1 to Resume)')
        }
    }

    [Void]ToggleTabAlignment() {
        [UITabAlignment]$NextAlignment = ($this.TabContainer.TabAlignment -EQ [UITabAlignment]::Top) ? [UITabAlignment]::Bottom : [UITabAlignment]::Top

        $this.TabContainer.SetTabAlignment($NextAlignment)
        $this.UpdateStatus("Align $($NextAlignment)")
    }

    [Void]ResetDefaults() {
        $this.NameInput.SetText('')
        $this.CharacterPagePanel.SelectRadioGroupMember($this.ClassWarriorRadio)
        $this.StatSpinner.SetValue(50)
        $this.StatProgressBar.SetValue($this.StatValue.Value)
        $this.ItemList.SelectIndex(0)
        $this.UpdateStatus('Reset')
    }

    [Void]UpdateStatus(
        [String]$EventSource
    ) {
        [String]$HeroName        = ($this.NameInput.Text.Length -GT 0) ? $this.NameInput.Text : '(none)'
        [UIRadioButton]$ClassBtn = $this.CharacterPagePanel.GetSelectedRadioGroupMember('ClassGroup')
        [String]$SelectedClass   = ($null -NE $ClassBtn) ? $ClassBtn.UserData : 'None'
        [String]$SelectedItem    = $this.ItemList.GetSelectedLabel()
        [UITab]$ActiveTab        = $this.TabContainer.TabGroup.GetSelectedTab()
        [String]$ActiveTabName   = ($null -NE $ActiveTab) ? $ActiveTab.LabelText : 'None'
        [String]$SummaryText     = "$($EventSource) | [$($ActiveTabName)] | $($HeroName) | $($SelectedClass) | P:$($this.StatValue.Value) | $($SelectedItem)"

        $this.StatusLabel.SetText($SummaryText)
    }
}
