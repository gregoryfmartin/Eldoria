using namespace System
using namespace System.Collections.Generic

Set-StrictMode -Version Latest





###############################################################################
#
# UI TEXT INPUT
#
# A SINGLE-LINE TEXT INPUT FIELD WITH CURSOR MOVEMENT, PLACEHOLDER DISPLAY,
# AND SUBMIT/CHANGE CALLBACKS.
#
###############################################################################

Class UITextInput : UIBase {
    Static [Int]$DefaultMaxLength = 16
    Static [String]$CursorGlyph   = '_'
    Static [String]$LeftBracket   = '['
    Static [String]$RightBracket  = ']'

    [Int]$MaxLength
    [Int]$CursorIndex
    [String]$Text
    [String]$Placeholder
    [ATCoordinates]$DrawCoordinates
    [ScriptBlock]$OnSubmit
    [ScriptBlock]$OnChange

    UITextInput() : base() {
        $this.Initialize(
            '',
            [ATCoordinates]::new(1, 1),
            [UITextInput]::DefaultMaxLength,
            ''
        )
    }

    UITextInput(
        [String]$Placeholder
    ) : base() {
        $this.Initialize(
            $Placeholder,
            [ATCoordinates]::new(1, 1),
            [UITextInput]::DefaultMaxLength,
            ''
        )
    }

    UITextInput(
        [String]$Placeholder,
        [ATCoordinates]$DrawCoordinates
    ) : base() {
        $this.Initialize(
            $Placeholder,
            $DrawCoordinates,
            [UITextInput]::DefaultMaxLength,
            ''
        )
    }

    UITextInput(
        [String]$Placeholder,
        [ATCoordinates]$DrawCoordinates,
        [Int]$MaxLength
    ) : base() {
        $this.Initialize(
            $Placeholder,
            $DrawCoordinates,
            $MaxLength,
            ''
        )
    }

    UITextInput(
        [String]$Placeholder,
        [ATCoordinates]$DrawCoordinates,
        [Int]$MaxLength,
        [String]$InitialText
    ) : base() {
        $this.Initialize(
            $Placeholder,
            $DrawCoordinates,
            $MaxLength,
            $InitialText
        )
    }

    [Void]Initialize(
        [String]$Placeholder,
        [ATCoordinates]$DrawCoordinates,
        [Int]$MaxLength,
        [String]$InitialText
    ) {
        [String]$SafePlaceholder = ($null -EQ $Placeholder) ? '' : $Placeholder
        [String]$SafeInitialText = ($null -EQ $InitialText) ? '' : $InitialText
        [Int]$SafeMaxLength      = [Math]::Max(1, $MaxLength)

        If($SafeInitialText.Length -GT $SafeMaxLength) {
            $SafeInitialText = $SafeInitialText.Substring(0, $SafeMaxLength)
        }

        $this.Placeholder            = $SafePlaceholder
        $this.DrawCoordinates        = ($null -EQ $DrawCoordinates) ? [ATCoordinates]::new(1, 1) : $DrawCoordinates
        $this.MaxLength              = $SafeMaxLength
        $this.Text                   = $SafeInitialText
        $this.CursorIndex            = $SafeInitialText.Length
        $this.OnSubmit               = $null
        $this.OnChange               = $null
        $this.UseATReset             = $true
        $this.Dirty                  = $true
        $this.Behavior.CanHaveFocus  = $true
        $this.Prefix.ForegroundColor = [ATForegroundColor24]::new([ColorLibrary]::UITextInputInactive)

        $this.SetBlankSize($this.MaxLength + 4)
        $this.SetupStates()
    }

    [Void]SetupStates() {
        $this.Subscribe(@{
            'SMUiElementInactive_OnEnter' = {
                Param(
                    [Context]$Context
                )

                [UITextInput]$SelfElement = $Context.References[[SMUiElementStateMachine]::ContextSelfElement]

                $SelfElement.Prefix.ForegroundColor = [ATForegroundColor24]::new([ColorLibrary]::UITextInputInactive)
                $SelfElement.Dirty                  = $true
            }
            'SMUiElementActive_OnEnter' = {
                Param(
                    [Context]$Context
                )

                [UITextInput]$SelfElement = $Context.References[[SMUiElementStateMachine]::ContextSelfElement]

                $SelfElement.Prefix.ForegroundColor = [ATForegroundColor24]::new([ColorLibrary]::UITextInputActive)
                $SelfElement.Dirty                  = $true
            }
            'SMUiElementFocused_OnEnter' = {
                Param(
                    [Context]$Context
                )

                [UITextInput]$SelfElement = $Context.References[[SMUiElementStateMachine]::ContextSelfElement]

                $SelfElement.Prefix.ForegroundColor = [ATForegroundColor24]::new([ColorLibrary]::UITextInputHasFocus)
                $SelfElement.Dirty                  = $true
            }
            'SMUiElementFocused_OnUpdate' = {
                Param(
                    [Context]$Context
                )

                [UITextInput]$SelfElement          = $Context.References[[SMUiElementStateMachine]::ContextSelfElement]
                [List[ConsoleKeyInfo]]$KeysPressed = $Context.References[[SMState]::ContextKeysPressed]

                If($null -NE $KeysPressed) {
                    Foreach($KeyInfo in $KeysPressed) {
                        $SelfElement.HandleKey($KeyInfo, $Context)
                    }
                }
            }
        })
    }

    [Void]SetText(
        [String]$NewText
    ) {
        [String]$Normalized = ($null -EQ $NewText) ? '' : $NewText

        If($Normalized.Length -GT $this.MaxLength) {
            $Normalized = $Normalized.Substring(0, $this.MaxLength)
        }

        $this.Text        = $Normalized
        $this.CursorIndex = [Math]::Clamp($this.CursorIndex, 0, $this.Text.Length)
        $this.Dirty       = $true

        If($null -NE $this.OnChange) {
            $this.OnChange.Invoke($this)
        }
    }

    [Void]AppendChar(
        [Char]$Character
    ) {
        If($this.Text.Length -LT $this.MaxLength) {
            $this.Text  = $this.Text.Insert($this.CursorIndex, "$($Character)")
            $this.Dirty = $true
            $this.CursorIndex++

            If($null -NE $this.OnChange) {
                $this.OnChange.Invoke($this)
            }
        }
    }

    [Void]Backspace() {
        If(($this.CursorIndex -GT 0) -AND ($this.Text.Length -GT 0)) {
            $this.Text  = $this.Text.Remove($this.CursorIndex - 1, 1)
            $this.Dirty = $true
            $this.CursorIndex--

            If($null -NE $this.OnChange) {
                $this.OnChange.Invoke($this)
            }
        }
    }

    [Void]DeleteChar() {
        If($this.CursorIndex -LT $this.Text.Length) {
            $this.Text  = $this.Text.Remove($this.CursorIndex, 1)
            $this.Dirty = $true

            If($null -NE $this.OnChange) {
                $this.OnChange.Invoke($this)
            }
        }
    }

    [Void]MoveCursorLeft() {
        If($this.CursorIndex -GT 0) {
            $this.CursorIndex--
            $this.Dirty = $true
        }
    }

    [Void]MoveCursorRight() {
        If($this.CursorIndex -LT $this.Text.Length) {
            $this.CursorIndex++
            $this.Dirty = $true
        }
    }

    [Void]Clear() {
        $this.CursorIndex = 0
        $this.SetText('')
    }

    [Void]Submit(
        [Context]$Context
    ) {
        If($null -NE $this.OnSubmit) {
            $this.OnSubmit.Invoke($Context)
        }
    }

    [Void]HandleKey(
        [ConsoleKeyInfo]$KeyInfo,
        [Context]$Context
    ) {
        Switch($KeyInfo.Key) {
            ([ConsoleKey]::Enter) {
                $this.Submit($Context)

                Break
            }

            ([ConsoleKey]::Backspace) {
                $this.Backspace()

                Break
            }

            ([ConsoleKey]::Delete) {
                $this.DeleteChar()

                Break
            }

            ([ConsoleKey]::LeftArrow) {
                $this.MoveCursorLeft()

                Break
            }

            ([ConsoleKey]::RightArrow) {
                $this.MoveCursorRight()

                Break
            }

            ([ConsoleKey]::Home) {
                If($this.CursorIndex -NE 0) {
                    $this.CursorIndex = 0
                    $this.Dirty       = $true
                }

                Break
            }

            ([ConsoleKey]::End) {
                If($this.CursorIndex -NE $this.Text.Length) {
                    $this.CursorIndex = $this.Text.Length
                    $this.Dirty       = $true
                }

                Break
            }

            Default {
                If([Char]::IsControl($KeyInfo.KeyChar) -EQ $false) {
                    $this.AppendChar($KeyInfo.KeyChar)
                }

                Break
            }
        }
    }

    [ATString]CreateSegment(
        [ATForegroundColor24]$Color,
        [ATDecoration]$Decorations,
        [ATCoordinates]$Coordinates,
        [String]$Content
    ) {
        Return [ATString]@{
            Prefix = [ATStringPrefix]@{
                ForegroundColor = $Color
                Decorations     = $Decorations
                Coordinates     = $Coordinates
            }
            UserData   = "$($Content)"
            UseATReset = $true
        }
    }

    [String]ToAnsiControlSequenceString() {
        [ATStringComposite]$Composite = [ATStringComposite]::new()
        [ATDecorationNone]$NoDecor    = [ATDecorationNone]::new()
        [ATCoordinatesNone]$NoCoords  = [ATCoordinatesNone]::new()

        $Composite.CompositeActual.Add(
            $this.CreateSegment(
                $this.Prefix.ForegroundColor,
                $NoDecor,
                [ATCoordinates]::new($this.DrawCoordinates),
                "$([UITextInput]::LeftBracket) "
            )
        )

        If(($this.Text.Length -EQ 0) -AND ($this.IsFocused() -EQ $false)) {
            [String]$DisplayPlaceholder = ($this.Placeholder.Length -GT $this.MaxLength) ? $this.Placeholder.Substring(0, $this.MaxLength) : $this.Placeholder
            [String]$PaddedPlaceholder  = $DisplayPlaceholder.PadRight($this.MaxLength, ' ')

            $Composite.CompositeActual.Add(
                $this.CreateSegment(
                    [ATForegroundColor24]::new([ColorLibrary]::UITextInputPlaceholder),
                    $NoDecor,
                    $NoCoords,
                    $PaddedPlaceholder
                )
            )
        } Elseif($this.IsFocused() -EQ $false) {
            [String]$PaddedText = $this.Text.PadRight($this.MaxLength, ' ')

            $Composite.CompositeActual.Add(
                $this.CreateSegment(
                    $this.Prefix.ForegroundColor,
                    $NoDecor,
                    $NoCoords,
                    $PaddedText
                )
            )
        } Else {
            [Int]$SafeCursor                  = [Math]::Clamp($this.CursorIndex, 0, $this.Text.Length)
            [ATForegroundColor24]$CursorColor = [ATForegroundColor24]::new([ColorLibrary]::UITextInputCursor)

            If($SafeCursor -LT $this.Text.Length) {
                If($SafeCursor -GT 0) {
                    $Composite.CompositeActual.Add(
                        $this.CreateSegment(
                            $this.Prefix.ForegroundColor,
                            $NoDecor,
                            $NoCoords,
                            $this.Text.Substring(0, $SafeCursor)
                        )
                    )
                }

                $Composite.CompositeActual.Add(
                    $this.CreateSegment(
                        $CursorColor,
                        [ATDecoration]@{
                            Underline = $true
                        },
                        $NoCoords,
                        $this.Text.Substring($SafeCursor, 1)
                    )
                )

                [String]$AfterText = ($SafeCursor + 1 -LT $this.Text.Length) ? $this.Text.Substring($SafeCursor + 1) : ''
                [Int]$PadCount     = $this.MaxLength - $this.Text.Length
                [String]$Trailing  = "$($AfterText)$(' ' * $PadCount)"

                If($Trailing.Length -GT 0) {
                    $Composite.CompositeActual.Add(
                        $this.CreateSegment(
                            $this.Prefix.ForegroundColor,
                            $NoDecor,
                            $NoCoords,
                            $Trailing
                        )
                    )
                }
            } Elseif($SafeCursor -LT $this.MaxLength) {
                If($this.Text.Length -GT 0) {
                    $Composite.CompositeActual.Add(
                        $this.CreateSegment(
                            $this.Prefix.ForegroundColor,
                            $NoDecor,
                            $NoCoords,
                            $this.Text
                        )
                    )
                }

                $Composite.CompositeActual.Add(
                    $this.CreateSegment(
                        $CursorColor,
                        $NoDecor,
                        $NoCoords,
                        [UITextInput]::CursorGlyph
                    )
                )

                [Int]$PadCount = $this.MaxLength - $SafeCursor - 1

                If($PadCount -GT 0) {
                    $Composite.CompositeActual.Add(
                        $this.CreateSegment(
                            $this.Prefix.ForegroundColor,
                            $NoDecor,
                            $NoCoords,
                            (' ' * $PadCount)
                        )
                    )
                }
            } Else {
                $Composite.CompositeActual.Add(
                    $this.CreateSegment(
                        $this.Prefix.ForegroundColor,
                        $NoDecor,
                        $NoCoords,
                        $this.Text
                    )
                )
            }
        }

        $Composite.CompositeActual.Add(
            $this.CreateSegment(
                $this.Prefix.ForegroundColor,
                $NoDecor,
                $NoCoords,
                " $([UITextInput]::RightBracket)"
            )
        )

        Return "$($Composite.ToAnsiControlSequenceString())"
    }
}
