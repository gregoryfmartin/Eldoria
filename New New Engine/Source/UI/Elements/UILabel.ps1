using namespace System

Set-StrictMode -Version Latest





###############################################################################
#
# UI LABEL
#
# A TEXT LABEL UI ELEMENT WITH ACTIVE AND INACTIVE STATE COLORS.
#
###############################################################################

Class UILabel : UIBase {
    [ATCoordinates]$DrawCoordinates
    [TrueColor]$ActiveColor
    [TrueColor]$InactiveColor

    UILabel() : base() {
        $this.Initialize(
            '',
            [ATCoordinatesNone]::new(),
            [ColorLibrary]::UILabelActive
        )
    }

    UILabel(
        [String]$LabelText
    ) : base() {
        $this.Initialize(
            $LabelText,
            [ATCoordinates]::new(1, 1),
            [ColorLibrary]::UILabelActive
        )
    }

    UILabel(
        [String]$LabelText,
        [ATCoordinates]$DrawCoordinates
    ) : base() {
        $this.Initialize(
            $LabelText,
            $DrawCoordinates,
            [ColorLibrary]::UILabelActive
        )
    }

    UILabel(
        [String]$LabelText,
        [ATCoordinates]$DrawCoordinates,
        [TrueColor]$ActiveColor
    ) : base() {
        $this.Initialize(
            $LabelText,
            $DrawCoordinates,
            $ActiveColor
        )
    }

    [Void]Initialize(
        [String]$LabelText,
        [ATCoordinates]$DrawCoordinates,
        [TrueColor]$ActiveColor
    ) {
        $this.DrawCoordinates        = ($null -EQ $DrawCoordinates) ? [ATCoordinatesNone]::new() : $DrawCoordinates
        $this.ActiveColor            = ($null -EQ $ActiveColor) ? [ColorLibrary]::UILabelActive : $ActiveColor
        $this.InactiveColor          = [ColorLibrary]::UILabelInactive
        $this.UseATReset             = $true
        $this.Dirty                  = $true
        $this.Prefix.ForegroundColor = [ATForegroundColor24]::new($this.ActiveColor)

        $this.SetText($LabelText)
        $this.SetupStates()
    }

    [Void]SetupStates() {
        $this.Subscribe(@{
            'SMUiElementInactive_OnEnter' = {
                Param(
                    [Context]$Context
                )

                [UILabel]$SelfElement = $Context.References[[SMUiElementStateMachine]::ContextSelfElement]

                $SelfElement.Prefix.ForegroundColor = [ATForegroundColor24]::new($SelfElement.InactiveColor)
                $SelfElement.Dirty                  = $true
            }
            'SMUiElementActive_OnEnter' = {
                Param(
                    [Context]$Context
                )

                [UILabel]$SelfElement = $Context.References[[SMUiElementStateMachine]::ContextSelfElement]

                $SelfElement.Prefix.ForegroundColor = [ATForegroundColor24]::new($SelfElement.ActiveColor)
                $SelfElement.Dirty                  = $true
            }
        })
    }

    [Void]SetText(
        [String]$Text
    ) {
        If($null -EQ $Text) {
            $Text = ''
        }

        If($Text.Length -EQ 0) {
            $this.UserData = ''
        } Else {
            $this.SetUserData($Text)
        }

        $this.Dirty = $true
    }

    [Void]SetActiveColor(
        [TrueColor]$Color
    ) {
        If($null -EQ $Color) {
            Return
        }

        $this.ActiveColor = $Color

        If(($this.IsActive() -EQ $true) -OR ($this.BaseStateMachine.CurrentState -EQ [SMUiElementStateMachine]::StateInit)) {
            $this.Prefix.ForegroundColor = [ATForegroundColor24]::new($this.ActiveColor)
            $this.Dirty                  = $true
        }
    }

    [String]ToAnsiControlSequenceString() {
        If(($this.DrawCoordinates -IS [ATCoordinatesNone]) -EQ $false) {
            $this.Prefix.Coordinates = [ATCoordinates]::new($this.DrawCoordinates)
        }

        Return "$(([UIBase]$this).ToAnsiControlSequenceString())"
    }
}
