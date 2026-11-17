using namespace System
using namespace System.Collections.Generic

Set-StrictMode -Version Latest





###############################################################################
#
# GS DIAL FACEPLATE TEST SCREEN
#
# DEDICATED TEST STATE FOR ANIMATING AND VERIFYING UIDIALFACEPLATE AND
# UIDIALFACEPLATEDIGIT BEHAVIOR.
#
###############################################################################

Class GSDialFaceplateTestScreen : SMState {
    Static [Hashtable]$PresetKeyMap = @{
        [ConsoleKey]::D1      = 1500
        [ConsoleKey]::NumPad1 = 1500
        [ConsoleKey]::D2      = 750
        [ConsoleKey]::NumPad2 = 750
        [ConsoleKey]::D3      = 500
        [ConsoleKey]::NumPad3 = 500
        [ConsoleKey]::D4      = 1450
        [ConsoleKey]::NumPad4 = 1450
        [ConsoleKey]::D0      = 0
        [ConsoleKey]::NumPad0 = 0
    }

    Static [Hashtable]$DeltaKeyMap = @{
        [ConsoleKey]::UpArrow    = 100
        [ConsoleKey]::DownArrow  = -100
        [ConsoleKey]::RightArrow = 25
        [ConsoleKey]::LeftArrow  = -25
    }

    [UIPanel]$TestPanel
    [ClampableInt]$BoundStatValue
    [UIDialFaceplate]$DialFaceplate
    [UILabel]$TargetValueLabel
    [UILabel]$StatusHintLabel

    GSDialFaceplateTestScreen() : base('GSDialFaceplateTestScreen') {
        $this.BoundStatValue        = [ClampableInt]::new(1500, 0, 9999)
        $this.TestPanel             = [UIPanel]::new()
        $this.TestPanel.LeftTop     = [ATCoordinates]::new(2, 4)
        $this.TestPanel.RightBottom = [ATCoordinates]::new(16, 62)

        $this.TestPanel.UpdateDimensions()
        $this.TestPanel.SetupTitle(
            'Dial Faceplate Test',
            [ColorLibrary]::TextColor
        )

        $this.DialFaceplate = [UIDialFaceplate]::new(
            [ATCoordinates]::new(4, 20),
            $this.BoundStatValue,
            $true
        )
        $this.TargetValueLabel = $this.CreateLabel(5, 20, "$($this.BoundStatValue.Value)", [ColorLibrary]::TextColor)
        $this.StatusHintLabel  = $this.CreateLabel(6, 20, 'Active (Idle)', [ColorLibrary]::TextColor)

        $this.TestPanel.UiElementListing[0] = $this.CreateLabel(4, 6, 'Dial Output :', [ColorLibrary]::TextColor)
        $this.TestPanel.UiElementListing[1] = $this.DialFaceplate
        $this.TestPanel.UiElementListing[2] = $this.CreateLabel(5, 6, 'Target Stat :', [ColorLibrary]::TextColor)
        $this.TestPanel.UiElementListing[3] = $this.TargetValueLabel
        $this.TestPanel.UiElementListing[4] = $this.CreateLabel(6, 6, 'Dial Status :', [ColorLibrary]::TextColor)
        $this.TestPanel.UiElementListing[5] = $this.StatusHintLabel
        $this.TestPanel.UiElementListing[6] = $this.CreateLabel(8, 6, '[Space] Toggle Panel Active/Inactive', [ColorLibrary]::TextColor)
        $this.TestPanel.UiElementListing[7] = $this.CreateLabel(9, 6, '[1] 1500  [2] 750  [3] 500  [4] 1450  [0] 0', [ColorLibrary]::TextColor)
        $this.TestPanel.UiElementListing[8] = $this.CreateLabel(10, 6, '[Up/Down] +/-100   [Right/Left] +/-25   [R] Random', [ColorLibrary]::TextColor)

        $this.OnEnter = {
            Param(
                [Context]$Context
            )

            Confirm-Context $Context

            [GSDialFaceplateTestScreen]$SelfState = $Context.References[[SMState]::ContextSelfState]

            Write-Host "$([ATControlSequences]::CursorHide)" -NoNewline

            If([Console]::IsOutputRedirected -EQ $false) {
                Clear-Host
            }

            $SelfState.TestPanel.Activate($Context)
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

            [GSDialFaceplateTestScreen]$SelfState = $Context.References[[SMState]::ContextSelfState]
            [List[ConsoleKeyInfo]]$KeysPressed    = $Context.References[[SMState]::ContextKeysPressed]

            If($null -NE $KeysPressed) {
                Foreach($KeyInfo in $KeysPressed) {
                    If([GSDialFaceplateTestScreen]::PresetKeyMap.ContainsKey($KeyInfo.Key) -EQ $true) {
                        $SelfState.SetTargetStat([GSDialFaceplateTestScreen]::PresetKeyMap[$KeyInfo.Key])
                    } Elseif([GSDialFaceplateTestScreen]::DeltaKeyMap.ContainsKey($KeyInfo.Key) -EQ $true) {
                        $SelfState.SetTargetStat($SelfState.BoundStatValue.Value + [GSDialFaceplateTestScreen]::DeltaKeyMap[$KeyInfo.Key])
                    } Elseif($KeyInfo.Key -EQ [ConsoleKey]::Spacebar) {
                        $SelfState.TestPanel.ToggleActive($Context)
                    } Elseif($KeyInfo.Key -EQ [ConsoleKey]::R) {
                        $SelfState.SetTargetStat((Get-Random -Minimum 0 -Maximum 10000))
                    }
                }
            }

            $SelfState.TestPanel.Update($Context)

            [String]$StatusText = ($SelfState.TestPanel.IsActive() -EQ $true) ? (($SelfState.DialFaceplate.IsSpinning() -EQ $true) ? 'Active (Spinning)' : 'Active (Idle)') : 'Inactive'

            If($SelfState.StatusHintLabel.UserData -NE $StatusText) {
                $SelfState.StatusHintLabel.SetUserData($StatusText)

                $SelfState.StatusHintLabel.Dirty = $true
            }

            Write-Host "$([ATControlSequences]::DrawOptimizeOn)" -NoNewline
            $SelfState.TestPanel.Draw()
            Write-Host "$([ATControlSequences]::DrawOptimizeOff)" -NoNewline
        }
    }

    [UILabel]CreateLabel(
        [Int]$Row,
        [Int]$Column,
        [String]$Text,
        [TrueColor]$Color
    ) {
        [UILabel]$Label               = [UILabel]::new()
        $Label.Prefix.Coordinates     = [ATCoordinates]::new($Row, $Column)
        $Label.Prefix.ForegroundColor = [ATForegroundColor24]::new($Color)
        $Label.UseATReset             = $true

        $Label.SetUserData($Text)

        Return $Label
    }

    [Void]SetTargetStat(
        [Int]$NewValue
    ) {
        $this.BoundStatValue.SetValue($NewValue)
        $this.TargetValueLabel.SetUserData("$($this.BoundStatValue.Value)")

        $this.TargetValueLabel.Dirty = $true
    }
}
