using namespace System

Set-StrictMode -Version Latest





###############################################################################
#
# UI DIAL FACEPLATE
#
# DISPLAYS THE NUMBERS OF A DIAL. SUPPORTS EITHER 1, 2, 3, OR 4 DIGITS.
#
###############################################################################

Class UIDialFaceplate : UIBase {
    Static [Int]$MinDigits = 1
    Static [Int]$MaxDigits = 4
    Static [Int]$MaxValue  = 9999

    [Int]$DigitCount
    [Int]$CurrentValue
    [ClampableInt]$BoundValue
    [UIDialFaceplateDigit[]]$Digits
    [ATCoordinates]$DrawCoordinates

    UIDialFaceplate() : base() {
        $this.DrawCoordinates = [ATCoordinates]::new(1, 1)
        $this.DigitCount      = [UIDialFaceplate]::MaxDigits
        $this.BoundValue      = $null

        $this.InitializeDigits(0)
    }

    UIDialFaceplate(
        [ATCoordinates]$DrawCoordinates,
        [ClampableInt]$BoundValue
    ) : base() {
        $this.DrawCoordinates = $DrawCoordinates

        $this.BindValue($BoundValue, $true)
    }

    UIDialFaceplate(
        [ATCoordinates]$DrawCoordinates,
        [Int]$DigitCount,
        [Int]$InitialValue
    ) : base() {
        $this.DrawCoordinates = $DrawCoordinates
        $this.DigitCount      = [Math]::Clamp($DigitCount, [UIDialFaceplate]::MinDigits, [UIDialFaceplate]::MaxDigits)
        $this.BoundValue      = $null

        $this.InitializeDigits($InitialValue)
    }

    UIDialFaceplate(
        [ATCoordinates]$DrawCoordinates,
        [ClampableInt]$BoundValue,
        [Boolean]$UseCeilingForDigitCount
    ) : base() {
        $this.DrawCoordinates = $DrawCoordinates

        $this.BindValue($BoundValue, $UseCeilingForDigitCount)
    }

    Static [Int]GetDigitCountForValue(
        [Int]$Value
    ) {
        [Int]$ClampedValue = [Math]::Clamp($Value, 0, [UIDialFaceplate]::MaxValue)

        If($ClampedValue -GE 1000) {
            Return 4
        } Elseif($ClampedValue -GE 100) {
            Return 3
        } Elseif($ClampedValue -GE 10) {
            Return 2
        }

        Return 1
    }

    [Int]GetMaxValueForDigitCount() {
        Return ([Int][Math]::Pow(10, $this.DigitCount) - 1)
    }

    [Void]InitializeDigits(
        [Int]$InitialValue
    ) {
        [Int]$ClampedValue = [Math]::Clamp($InitialValue, 0, $this.GetMaxValueForDigitCount())
        $this.CurrentValue = $ClampedValue
        $this.Digits       = [UIDialFaceplateDigit[]]::new($this.DigitCount)

        For([Int]$Idx = 0; $Idx -LT $this.DigitCount; $Idx++) {
            [Int]$PlaceValue      = [Int][Math]::Pow(10, ($this.DigitCount - 1 - $Idx))
            [Int]$DigitVal        = ([Int][Math]::Floor($ClampedValue / $PlaceValue)) % 10
            [Boolean]$IsLeading   = ($ClampedValue -LT $PlaceValue)
            [ATCoordinates]$Coord = [ATCoordinates]::new($this.DrawCoordinates.Row, ($this.DrawCoordinates.Column + $Idx))
            $this.Digits[$Idx]    = [UIDialFaceplateDigit]::new($Coord, $DigitVal, $IsLeading)

            If($this.IsActive() -EQ $true) {
                $this.Digits[$Idx].Activate($null)
            }
        }

        $this.Dirty = $true
    }

    [Void]BindValue(
        [ClampableInt]$BoundValue,
        [Boolean]$UseCeilingForDigitCount
    ) {
        $this.BoundValue = $BoundValue

        If($null -NE $BoundValue) {
            $this.DigitCount = ($UseCeilingForDigitCount -EQ $true) ? [UIDialFaceplate]::GetDigitCountForValue($BoundValue.Ceiling) : [UIDialFaceplate]::MaxDigits

            $this.InitializeDigits($BoundValue.Value)
        } Else {
            $this.DigitCount = [UIDialFaceplate]::MaxDigits

            $this.InitializeDigits(0)
        }
    }

    [Void]SetValue(
        [Int]$NewValue
    ) {
        [Int]$ClampedNew = [Math]::Clamp($NewValue, 0, $this.GetMaxValueForDigitCount())

        If($ClampedNew -EQ $this.CurrentValue) {
            Return
        }

        [Int]$OldValue     = $this.CurrentValue
        [Int]$MaxMagnitude = [Math]::Max($OldValue, $ClampedNew)
        $this.CurrentValue = $ClampedNew

        For([Int]$Idx = 0; $Idx -LT $this.DigitCount; $Idx++) {
            [Int]$PlaceValue    = [Int][Math]::Pow(10, ($this.DigitCount - 1 - $Idx))
            [Int]$DigitVal      = ([Int][Math]::Floor($ClampedNew / $PlaceValue)) % 10
            [Boolean]$IsLeading = ($ClampedNew -LT $PlaceValue)

            If($MaxMagnitude -GE $PlaceValue) {
                $this.Digits[$Idx].StartSpin($DigitVal, $IsLeading)
            } Else {
                $this.Digits[$Idx].SetStaticDigit($DigitVal, $IsLeading)
            }
        }

        $this.Dirty = $true
    }

    [Boolean]IsSpinning() {
        Foreach($Digit in $this.Digits) {
            If($Digit.IsSpinning -EQ $true) {
                Return $true
            }
        }

        Return $false
    }

    [Void]Activate(
        [Context]$Context
    ) {
        ([UIBase]$this).Activate($Context)

        Foreach($Digit in $this.Digits) {
            $Digit.Activate($Context)
        }
    }

    [Void]Deactivate(
        [Context]$Context
    ) {
        ([UIBase]$this).Deactivate($Context)

        Foreach($Digit in $this.Digits) {
            $Digit.Deactivate($Context)
        }
    }

    [Void]Update(
        [Context]$Context
    ) {
        ([UIBase]$this).Update($Context)

        If($this.IsActive() -EQ $true) {
            If(($null -NE $this.BoundValue) -AND ($this.BoundValue.Value -NE $this.CurrentValue)) {
                $this.SetValue($this.BoundValue.Value)
            }

            Foreach($Digit in $this.Digits) {
                $Digit.Update($Context)
            }
        }
    }

    [String]ToAnsiControlSequenceString() {
        [String]$Composite = ''

        Foreach($Digit in $this.Digits) {
            $Composite += $Digit.ToAnsiControlSequenceString()
        }

        Return "$($Composite)"
    }

    [Void]Draw() {
        Foreach($Digit in $this.Digits) {
            $Digit.Draw()
        }

        $this.Dirty = $false
    }
}
