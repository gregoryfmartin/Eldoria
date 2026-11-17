using namespace System

Set-StrictMode -Version Latest





###############################################################################
#
# UI DIAL FACEPLATE DIGIT
#
# DISPLAYS A SINGLE DIGIT ON A DIAL'S FACEPLATE.
#
###############################################################################

Class UIDialFaceplateDigit : UIBase {
    Static [Double]$DefaultSpinDuration     = 2.0
    Static [Double]$DefaultSpinTickInterval = 0.05

    [Int]$TargetDigit
    [Boolean]$IsLeadingZero
    [Boolean]$IsSpinning
    [Double]$SpinDuration
    [Double]$SpinElapsed
    [Double]$SpinTickInterval
    [Double]$SpinTickElapsed
    [ATCoordinates]$DrawCoordinates

    UIDialFaceplateDigit() : base() {
        $this.Initialize(
            [ATCoordinates]::new(1, 1),
            0,
            $true
        )
    }

    UIDialFaceplateDigit(
        [ATCoordinates]$DrawCoordinates,
        [Int]$InitialDigit,
        [Boolean]$IsLeadingZero
    ) : base() {
        $this.Initialize(
            $DrawCoordinates,
            $InitialDigit,
            $IsLeadingZero
        )
    }

    [Void]Initialize(
        [ATCoordinates]$DrawCoordinates,
        [Int]$InitialDigit,
        [Boolean]$IsLeadingZero
    ) {
        $this.TargetDigit            = [Math]::Clamp($InitialDigit, 0, 9)
        $this.IsLeadingZero          = $IsLeadingZero
        $this.IsSpinning             = $false
        $this.SpinDuration           = [UIDialFaceplateDigit]::DefaultSpinDuration
        $this.SpinElapsed            = 0.0
        $this.SpinTickInterval       = [UIDialFaceplateDigit]::DefaultSpinTickInterval
        $this.SpinTickElapsed        = 0.0
        $this.DrawCoordinates        = $DrawCoordinates
        $this.UseATReset             = $true
        $this.Dirty                  = $true
        $this.Prefix.ForegroundColor = [ATForegroundColor24]::new([ColorLibrary]::UIDialDigitInactive)

        $this.SetUserData("$($this.TargetDigit)")
        $this.SetupStates()
    }

    [Void]SetupStates() {
        $this.Subscribe(@{
            'SMUiElementInactive_OnEnter' = {
                Param(
                    [Context]$Context
                )

                [UIDialFaceplateDigit]$SelfElement = $Context.References[[SMUiElementStateMachine]::ContextSelfElement]

                $SelfElement.StopSpin()
            }
            'SMUiElementActive_OnEnter' = {
                Param(
                    [Context]$Context
                )

                [UIDialFaceplateDigit]$SelfElement = $Context.References[[SMUiElementStateMachine]::ContextSelfElement]

                $SelfElement.ApplySettledVisuals()
            }
            'SMUiElementActive_OnUpdate' = {
                Param(
                    [Context]$Context
                )

                [UIDialFaceplateDigit]$SelfElement = $Context.References[[SMUiElementStateMachine]::ContextSelfElement]

                If($SelfElement.IsSpinning -EQ $true) {
                    [Double]$DeltaTime            = $Context.References[[SMState]::ContextDeltaTime]
                    $SelfElement.SpinElapsed     += $DeltaTime
                    $SelfElement.SpinTickElapsed += $DeltaTime

                    If($SelfElement.SpinElapsed -GE $SelfElement.SpinDuration) {
                        $SelfElement.StopSpin()
                    } Elseif($SelfElement.SpinTickElapsed -GE $SelfElement.SpinTickInterval) {
                        [Int]$RandomDigit                   = Get-Random -Minimum 0 -Maximum 10
                        $SelfElement.SpinTickElapsed        = 0.0
                        $SelfElement.Prefix.ForegroundColor = [ATForegroundColor24]::new([ColorLibrary]::UIDialDigitActive)

                        $SelfElement.SetUserData("$($RandomDigit)")

                        $SelfElement.Dirty = $true
                    }
                }
            }
        })
    }

    [Void]ApplySettledVisuals() {
        If($this.IsActive() -EQ $true) {
            If($this.IsLeadingZero -EQ $true) {
                $this.Prefix.ForegroundColor = [ATForegroundColor24]::new([ColorLibrary]::UIDialDigitLeadingZero)
            } Else {
                $this.Prefix.ForegroundColor = [ATForegroundColor24]::new([ColorLibrary]::UIDialDigitActive)
            }
        } Else {
            $this.Prefix.ForegroundColor = [ATForegroundColor24]::new([ColorLibrary]::UIDialDigitInactive)
        }

        $this.SetUserData("$($this.TargetDigit)")

        $this.Dirty = $true
    }

    [Void]StartSpin(
        [Int]$TargetDigit,
        [Boolean]$IsLeadingZero
    ) {
        $this.TargetDigit     = [Math]::Clamp($TargetDigit, 0, 9)
        $this.IsLeadingZero   = $IsLeadingZero
        $this.IsSpinning      = $true
        $this.SpinElapsed     = 0.0
        $this.SpinTickElapsed = $this.SpinTickInterval
        $this.Dirty           = $true
    }

    [Void]StopSpin() {
        $this.IsSpinning      = $false
        $this.SpinElapsed     = 0.0
        $this.SpinTickElapsed = 0.0

        $this.ApplySettledVisuals()
    }

    [Void]SetStaticDigit(
        [Int]$TargetDigit,
        [Boolean]$IsLeadingZero
    ) {
        $this.TargetDigit   = [Math]::Clamp($TargetDigit, 0, 9)
        $this.IsLeadingZero = $IsLeadingZero

        $this.StopSpin()
    }

    [String]ToAnsiControlSequenceString() {
        $this.Prefix.Coordinates = [ATCoordinates]::new($this.DrawCoordinates)

        Return "$(([UIBase]$this).ToAnsiControlSequenceString())"
    }
}
