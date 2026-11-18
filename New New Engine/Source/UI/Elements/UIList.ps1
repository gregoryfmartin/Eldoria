using namespace System
using namespace System.Collections.Generic

Set-StrictMode -Version Latest





###############################################################################
#
# UI LIST
#
# A SCROLLABLE VERTICAL LIST OF SELECTABLE UILISTITEM ELEMENTS.
#
###############################################################################

Class UIList : UIBase {
    Static [Int]$DefaultVisibleItemCount = 10

    [Int]$SelectedIndex
    [Int]$ViewportOffset
    [Int]$VisibleItemCount
    [Int]$MaxItemWidth
    [List[UIListItem]]$Items
    [ATCoordinates]$DrawCoordinates
    [ScriptBlock]$OnSelectionChanged

    UIList() : base() {
        $this.Initialize(
            [ATCoordinates]::new(1, 1),
            $null,
            [UIList]::DefaultVisibleItemCount
        )
    }

    UIList(
        [ATCoordinates]$DrawCoordinates
    ) : base() {
        $this.Initialize(
            $DrawCoordinates,
            $null,
            [UIList]::DefaultVisibleItemCount
        )
    }

    UIList(
        [ATCoordinates]$DrawCoordinates,
        [String[]]$Labels
    ) : base() {
        $this.Initialize(
            $DrawCoordinates,
            $Labels,
            [UIList]::DefaultVisibleItemCount
        )
    }

    UIList(
        [ATCoordinates]$DrawCoordinates,
        [String[]]$Labels,
        [Int]$VisibleItemCount
    ) : base() {
        $this.Initialize(
            $DrawCoordinates,
            $Labels,
            $VisibleItemCount
        )
    }

    [Void]Initialize(
        [ATCoordinates]$DrawCoordinates,
        [String[]]$Labels,
        [Int]$VisibleItemCount
    ) {
        $this.SelectedIndex         = -1
        $this.ViewportOffset        = 0
        $this.VisibleItemCount      = ($VisibleItemCount -GT 0) ? $VisibleItemCount : [UIList]::DefaultVisibleItemCount
        $this.MaxItemWidth          = 0
        $this.Items                 = [List[UIListItem]]::new()
        $this.DrawCoordinates       = ($null -EQ $DrawCoordinates) ? [ATCoordinates]::new(1, 1) : $DrawCoordinates
        $this.OnSelectionChanged    = $null
        $this.Dirty                 = $true
        $this.Behavior.CanHaveFocus = $true

        $this.SetupStates()

        If($null -NE $Labels) {
            $this.SetItems($Labels)
        }
    }

    [Void]SetupStates() {
        $this.Subscribe(@{
            'SMUiElementInactive_OnEnter' = {
                Param(
                    [Context]$Context
                )

                [UIList]$SelfElement = $Context.References[[SMUiElementStateMachine]::ContextSelfElement]
                $SelfElement.Dirty   = $true
            }
            'SMUiElementActive_OnEnter' = {
                Param(
                    [Context]$Context
                )

                [UIList]$SelfElement = $Context.References[[SMUiElementStateMachine]::ContextSelfElement]
                $SelfElement.Dirty   = $true
            }
            'SMUiElementFocused_OnEnter' = {
                Param(
                    [Context]$Context
                )

                [UIList]$SelfElement = $Context.References[[SMUiElementStateMachine]::ContextSelfElement]
                $SelfElement.Dirty   = $true
            }
            'SMUiElementFocused_OnUpdate' = {
                Param(
                    [Context]$Context
                )

                [UIList]$SelfElement = $Context.References[[SMUiElementStateMachine]::ContextSelfElement]

                If(($null -NE $Context) -AND ($Context.References.ContainsKey([SMState]::ContextKeysPressed) -EQ $true)) {
                    [List[ConsoleKeyInfo]]$KeysPressed = $Context.References[[SMState]::ContextKeysPressed]

                    If($null -NE $KeysPressed) {
                        Foreach($KeyInfo in $KeysPressed) {
                            $SelfElement.HandleKey($KeyInfo, $Context)
                        }
                    }
                }
            }
        })
    }

    [Void]AddItem(
        [UIListItem]$Item
    ) {
        If($null -EQ $Item) {
            Return
        }

        $this.Items.Add($Item)

        If($Item.LabelText.Length -GT $this.MaxItemWidth) {
            $this.MaxItemWidth = $Item.LabelText.Length
        }

        If($this.IsActive() -EQ $true) {
            If($Item.IsActive() -EQ $false) {
                $Item.Activate($null)
            }

            If(($this.IsFocused() -EQ $true) -AND ($Item.IsFocused() -EQ $false)) {
                $Item.Focus($null)
            }
        }

        If($this.SelectedIndex -LT 0) {
            $this.SelectedIndex = 0

            $Item.SetSelected($true)
        }

        $this.LayoutItems()

        $this.Dirty = $true
    }

    [Void]AddItem(
        [String]$LabelText
    ) {
        [UIListItem]$Item = [UIListItem]::new($LabelText)

        $this.AddItem($Item)
    }

    [Void]ClearItems() {
        $this.Items.Clear()

        $this.SelectedIndex  = -1
        $this.ViewportOffset = 0
        $this.MaxItemWidth   = 0
        $this.Dirty          = $true
    }

    [Void]SetItems(
        [String[]]$Labels
    ) {
        $this.ClearItems()

        If($null -NE $Labels) {
            Foreach($Label in $Labels) {
                $this.AddItem($Label)
            }
        }
    }

    [Int]GetVisibleEndIndex() {
        If($this.Items.Count -EQ 0) {
            Return -1
        }

        [Int]$EffectiveVisibleCount = [Math]::Max(1, $this.VisibleItemCount)

        Return [Math]::Min(($this.Items.Count - 1), ($this.ViewportOffset + $EffectiveVisibleCount - 1))
    }

    [Void]LayoutItems() {
        If($this.Items.Count -EQ 0) {
            $this.ViewportOffset = 0

            Return
        }

        [Int]$ComputedMaxWidth = 0

        Foreach($Item in $this.Items) {
            If($Item.LabelText.Length -GT $ComputedMaxWidth) {
                $ComputedMaxWidth = $Item.LabelText.Length
            }
        }

        $this.MaxItemWidth = $ComputedMaxWidth

        [Int]$EffectiveVisibleCount = [Math]::Max(1, $this.VisibleItemCount)

        If($this.SelectedIndex -GE 0) {
            If($this.SelectedIndex -LT $this.ViewportOffset) {
                $this.ViewportOffset = $this.SelectedIndex
            } Elseif($this.SelectedIndex -GE ($this.ViewportOffset + $EffectiveVisibleCount)) {
                $this.ViewportOffset = $this.SelectedIndex - $EffectiveVisibleCount + 1
            }
        }

        [Int]$MaxOffset      = [Math]::Max(0, ($this.Items.Count - $EffectiveVisibleCount))
        $this.ViewportOffset = [Math]::Clamp($this.ViewportOffset, 0, $MaxOffset)
        [Int]$EndIdx         = $this.GetVisibleEndIndex()

        For([Int]$Idx = $this.ViewportOffset; $Idx -LE $EndIdx; $Idx++) {
            [UIListItem]$VisibleItem     = $this.Items[$Idx]
            [Int]$VisualRow              = $this.DrawCoordinates.Row.Value + ($Idx - $this.ViewportOffset)
            $VisibleItem.DrawCoordinates = [ATCoordinates]::new($VisualRow, $this.DrawCoordinates.Column.Value)

            $VisibleItem.SetBlankSize($this.MaxItemWidth + 2)

            $VisibleItem.Dirty = $true
        }
    }

    [Void]SelectIndex(
        [Int]$Index
    ) {
        If($this.Items.Count -EQ 0) {
            $this.SelectedIndex = -1

            Return
        }

        [Int]$PreviousIndex = $this.SelectedIndex
        [Int]$TargetIndex   = [Math]::Clamp($Index, 0, ($this.Items.Count - 1))

        If(($PreviousIndex -GE 0) -AND ($PreviousIndex -LT $this.Items.Count) -AND ($PreviousIndex -NE $TargetIndex)) {
            $this.Items[$PreviousIndex].SetSelected($false)
        }

        $this.SelectedIndex = $TargetIndex

        $this.Items[$TargetIndex].SetSelected($true)
        $this.LayoutItems()

        $this.Dirty = $true

        If(($TargetIndex -NE $PreviousIndex) -AND ($null -NE $this.OnSelectionChanged)) {
            $this.OnSelectionChanged.Invoke($this)
        }
    }

    [Void]MoveUp() {
        If($this.Items.Count -EQ 0) {
            Return
        }

        [Int]$NextIndex = ($this.SelectedIndex -LE 0) ? ($this.Items.Count - 1) : ($this.SelectedIndex - 1)

        $this.SelectIndex($NextIndex)
    }

    [Void]MoveDown() {
        If($this.Items.Count -EQ 0) {
            Return
        }

        [Int]$NextIndex = (($this.SelectedIndex -LT 0) -OR ($this.SelectedIndex -GE ($this.Items.Count - 1))) ? 0 : ($this.SelectedIndex + 1)

        $this.SelectIndex($NextIndex)
    }

    [UIListItem]GetSelectedItem() {
        If(($this.SelectedIndex -GE 0) -AND ($this.SelectedIndex -LT $this.Items.Count)) {
            Return $this.Items[$this.SelectedIndex]
        }

        Return $null
    }

    [String]GetSelectedLabel() {
        [UIListItem]$Selected = $this.GetSelectedItem()

        If($null -NE $Selected) {
            Return $Selected.LabelText
        }

        Return ''
    }

    [Void]HandleKey(
        [ConsoleKeyInfo]$KeyInfo
    ) {
        Switch($KeyInfo.Key) {
            ([ConsoleKey]::UpArrow) {
                $this.MoveUp()

                Break
            }

            ([ConsoleKey]::DownArrow) {
                $this.MoveDown()

                Break
            }

            Default {
                # IGNORE UNHANDLED KEYS
            }
        }
    }

    [Void]HandleKey(
        [ConsoleKeyInfo]$KeyInfo,
        [Context]$Context
    ) {
        $this.HandleKey($KeyInfo)
    }

    [Void]Activate(
        [Context]$Context
    ) {
        ([UIBase]$this).Activate($Context)

        Foreach($Item in $this.Items) {
            If($Item.IsActive() -EQ $false) {
                $Item.Activate($Context)
            }
        }

        $this.LayoutItems()

        $this.Dirty = $true
    }

    [Void]Deactivate(
        [Context]$Context
    ) {
        ([UIBase]$this).Deactivate($Context)

        Foreach($Item in $this.Items) {
            If($Item.IsActive() -EQ $true) {
                $Item.Deactivate($Context)
            }
        }

        $this.Dirty = $true
    }

    [Void]Focus(
        [Context]$Context
    ) {
        ([UIBase]$this).Focus($Context)

        If($this.IsFocused() -EQ $true) {
            Foreach($Item in $this.Items) {
                If(($Item.IsActive() -EQ $true) -AND ($Item.IsFocused() -EQ $false)) {
                    $Item.Focus($Context)
                }
            }
        }

        $this.Dirty = $true
    }

    [Void]Unfocus(
        [Context]$Context
    ) {
        ([UIBase]$this).Unfocus($Context)

        Foreach($Item in $this.Items) {
            If($Item.IsFocused() -EQ $true) {
                $Item.Unfocus($Context)
            }
        }

        $this.Dirty = $true
    }

    [Void]Update(
        [Context]$Context
    ) {
        ([UIBase]$this).Update($Context)

        If($this.IsActive() -EQ $true) {
            Foreach($Item in $this.Items) {
                $Item.Update($Context)
            }
        }
    }

    [String]ToAnsiControlSequenceString() {
        [String]$Composite = ''
        [Int]$EndIdx       = $this.GetVisibleEndIndex()

        If($EndIdx -GE $this.ViewportOffset) {
            For([Int]$Idx = $this.ViewportOffset; $Idx -LE $EndIdx; $Idx++) {
                $Composite += $this.Items[$Idx].ToAnsiControlSequenceString()
            }
        }

        Return "$($Composite)"
    }

    [Void]Draw() {
        [Int]$EndIdx = $this.GetVisibleEndIndex()

        If($EndIdx -GE $this.ViewportOffset) {
            For([Int]$Idx = $this.ViewportOffset; $Idx -LE $EndIdx; $Idx++) {
                $this.Items[$Idx].Draw()
            }
        }

        $this.Dirty = $false
    }
}
