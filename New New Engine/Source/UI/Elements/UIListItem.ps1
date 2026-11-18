using namespace System

Set-StrictMode -Version Latest





###############################################################################
#
# UI LIST ITEM
#
# REPRESENTS A SINGLE SELECTABLE ROW WITHIN A UILIST OR UIMENU.
#
###############################################################################

Class UIListItem : UIBase {
    Static [String]$SelectionIndicator = "`u{2771}"
    Static [String]$UnselectedPrefix   = '  '

    [String]$LabelText
    [Object]$Tag
    [Boolean]$IsSelected
    [ATCoordinates]$DrawCoordinates

    UIListItem() : base() {
        $this.Initialize(
            '',
            [ATCoordinates]::new(1, 1),
            $null
        )
    }

    UIListItem(
        [String]$LabelText
    ) : base() {
        $this.Initialize(
            $LabelText,
            [ATCoordinates]::new(1, 1),
            $null
        )
    }

    UIListItem(
        [String]$LabelText,
        [ATCoordinates]$DrawCoordinates
    ) : base() {
        $this.Initialize(
            $LabelText,
            $DrawCoordinates,
            $null
        )
    }

    UIListItem(
        [String]$LabelText,
        [ATCoordinates]$DrawCoordinates,
        [Object]$Tag
    ) : base() {
        $this.Initialize(
            $LabelText,
            $DrawCoordinates,
            $Tag
        )
    }

    [Void]Initialize(
        [String]$LabelText,
        [ATCoordinates]$DrawCoordinates,
        [Object]$Tag
    ) {
        $this.LabelText             = ($null -EQ $LabelText) ? '' : $LabelText
        $this.Tag                   = $Tag
        $this.IsSelected            = $false
        $this.DrawCoordinates       = ($null -EQ $DrawCoordinates) ? [ATCoordinates]::new(1, 1) : $DrawCoordinates
        $this.UseATReset            = $true
        $this.Dirty                 = $true
        $this.Behavior.CanHaveFocus = $true

        $this.SetupStates()
        $this.ApplyVisuals()
    }

    [Void]SetupStates() {
        $this.Subscribe(@{
            'SMUiElementInactive_OnEnter' = {
                Param(
                    [Context]$Context
                )

                [UIListItem]$SelfElement = $Context.References[[SMUiElementStateMachine]::ContextSelfElement]

                $SelfElement.ApplyVisuals()
            }
            'SMUiElementActive_OnEnter' = {
                Param(
                    [Context]$Context
                )

                [UIListItem]$SelfElement = $Context.References[[SMUiElementStateMachine]::ContextSelfElement]

                $SelfElement.ApplyVisuals()
            }
            'SMUiElementFocused_OnEnter' = {
                Param(
                    [Context]$Context
                )

                [UIListItem]$SelfElement = $Context.References[[SMUiElementStateMachine]::ContextSelfElement]

                $SelfElement.ApplyVisuals()
            }
        })
    }

    [Void]SetSelected(
        [Boolean]$Selected
    ) {
        $this.IsSelected = $Selected

        $this.ApplyVisuals()
    }

    [Void]SetLabel(
        [String]$LabelText
    ) {
        $this.LabelText = ($null -EQ $LabelText) ? '' : $LabelText

        $this.ApplyVisuals()
    }

    [TrueColor]ResolveForegroundColor() {
        If($this.IsActive() -EQ $false) {
            Return [ColorLibrary]::UIListItemInactive
        } Elseif($this.IsSelected -EQ $true) {
            Return [ColorLibrary]::UIListItemSelected
        } Elseif($this.IsFocused() -EQ $true) {
            Return [ColorLibrary]::UIListItemHasFocus
        }

        Return [ColorLibrary]::UIListItemActive
    }

    [Void]ApplyVisuals() {
        $this.Prefix.ForegroundColor = [ATForegroundColor24]::new($this.ResolveForegroundColor())

        [String]$DisplayText = ($this.IsSelected -EQ $true) ? "$([UIListItem]::SelectionIndicator) $($this.LabelText)" : "$([UIListItem]::UnselectedPrefix)$($this.LabelText)"

        $this.SetUserData($DisplayText)

        $this.Dirty = $true
    }

    [String]ToAnsiControlSequenceString() {
        $this.Prefix.Coordinates = [ATCoordinates]::new($this.DrawCoordinates)

        Return "$(([UIBase]$this).ToAnsiControlSequenceString())"
    }
}
