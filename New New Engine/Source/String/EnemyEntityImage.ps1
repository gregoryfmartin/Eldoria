using namespace System

Set-StrictMode -Version Latest





###############################################################################
#
# ENEMY ENTITY IMAGE
#
# A COMPOSITION OF AT SCENE IMAGE STRING INTENDED TO BE USED WITH AN ENEMY
# ENTITY. THIS ISN'T AN "IMAGE" PER-SE, RATHER A LARGE ARRAY OF ANSI
# TERMINATED STRINGS THAT COALESCE INTO AN IMAGE.
#
###############################################################################

Class EnemyEntityImage {
    [Int]$Width
    [Int]$Height
    [ATCoordinates]$Origin
    [ATSceneImageString[,]]$Image

    EnemyEntityImage() {
        $this.Initialize([ATCoordinates]::new(2, 43))
    }

    EnemyEntityImage(
        [ATCoordinates]$Origin
    ) {
        $this.Initialize($Origin)
    }

    [Void]Initialize(
        [ATCoordinates]$Origin
    ) {
        $this.Width  = 37
        $this.Height = 15
        $this.Origin = ($null -EQ $Origin) ? [ATCoordinates]::new(2, 43) : [ATCoordinates]::new($Origin)
        $this.Image  = New-Object 'ATSceneImageString[,]' ([Int32]$this.Height), ([Int32]$this.Width)
    }

    [Void]CreateImageATString(
        [ATBackgroundColor24[]]$ImageColorMap
    ) {
        For([Int]$Row = 0; $Row -LT $this.Height; $Row++) {
            For([Int]$Column = 0; $Column -LT $this.Width; $Column++) {
                [Int]$RowFlattened           = ($Row * $this.Width) + $Column
                [ATBackgroundColor24]$BgCell = ($RowFlattened -LT $ImageColorMap.Length) ? $ImageColorMap[$RowFlattened] : [ATBackgroundColor24None]::new()

                If($null -EQ $BgCell) {
                    $BgCell = [ATBackgroundColor24None]::new()
                }

                $this.Image[$Row, $Column] = [ATSceneImageString]::new(
                    $BgCell,
                    [ATCoordinates]::new(
                        ($this.Origin.Row.Value + $Row),
                        ($this.Origin.Column.Value + $Column)
                    )
                )
            }
        }
    }

    [Void]CreateImageATString(
        [ATBackgroundColor24[]]$ImageColorMap,
        [ATCoordinates]$Origin
    ) {
        If($null -NE $Origin) {
            $this.Origin = [ATCoordinates]::new($Origin)
        }

        $this.CreateImageATString($ImageColorMap)
    }

    [String]ToAnsiControlSequenceString() {
        [String]$Composite = ''

        For([Int]$Row = 0; $Row -LT $this.Height; $Row++) {
            For([Int]$Column = 0; $Column -LT $this.Width; $Column++) {
                [ATSceneImageString]$Cell = $this.Image[$Row, $Column]

                If($null -NE $Cell) {
                    $Composite += "$($Cell.ToAnsiControlSequenceString())"
                }
            }
        }

        Return "$($Composite)"
    }
}
