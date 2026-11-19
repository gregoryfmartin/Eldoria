using namespace System

Set-StrictMode -Version Latest





###############################################################################
#
# SCENE IMAGE
#
# DEFINES AN "IMAGE" THAT'S SHOWN ON THE NAVIGATION SCREEN. THIS LOOKS A LOT
# LIKE AN ENEMY IMAGE, JUST WITH DIFFERENT DIMENSIONS. SPECIALIZATIONS OF THIS
# ARE CREATED USING A SIMILAR PATTERN AS WELL.
#
# DUE TO THE MODULE-IZATION, THE STATIC MEMBER HAS BEEN MADE REGULAR MEMBERS.
#
###############################################################################

Class SceneImage {
    Static [Int]$Width  = 48
    Static [Int]$Height = 18

    [ATCoordinates]$Origin
    [ATSceneImageString[,]]$Image

    SceneImage() {
        $this.Initialize([ATCoordinates]::new(5, 17))
    }

    SceneImage(
        [ATCoordinates]$Origin
    ) {
        $this.Initialize($Origin)
    }

    SceneImage(
        [ATSceneImageString[,]]$Image
    ) {
        $this.Origin = [ATCoordinates]::new(5, 17)
        $this.Image  = $Image
    }

    [Void]Initialize(
        [ATCoordinates]$Origin
    ) {
        $this.Origin = ($null -EQ $Origin) ? [ATCoordinates]::new(5, 17) : [ATCoordinates]::new($Origin)
        $this.Image  = New-Object 'ATSceneImageString[,]' ([Int32]([SceneImage]::Height)), ([Int32]([SceneImage]::Width))
    }

    [Void]CreateSceneImageATString(
        [ATBackgroundColor24[]]$ImageColorMap
    ) {
        If($null -EQ $this.Origin) {
            $this.Origin = [ATCoordinates]::new(5, 17)
        }

        If($null -EQ $this.Image) {
            $this.Image = New-Object 'ATSceneImageString[,]' ([Int32]([SceneImage]::Height)), ([Int32]([SceneImage]::Width))
        }

        If($null -EQ $ImageColorMap) {
            $ImageColorMap = New-Object 'ATBackgroundColor24[]' 0
        }

        For([Int]$Row = 0; $Row -LT [SceneImage]::Height; $Row++) {
            For([Int]$Column = 0; $Column -LT [SceneImage]::Width; $Column++) {
                [Int]$RowFlattened           = ($Row * [SceneImage]::Width) + $Column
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

    [Void]CreateSceneImageATString(
        [ATBackgroundColor24[]]$ImageColorMap,
        [ATCoordinates]$Origin
    ) {
        If($null -NE $Origin) {
            $this.Origin = [ATCoordinates]::new($Origin)
        }

        $this.CreateSceneImageATString($ImageColorMap)
    }

    [String]ToAnsiControlSequenceString() {
        [String]$Composite = ''

        If($null -EQ $this.Image) {
            Return ''
        }

        For([Int]$Row = 0; $Row -LT [SceneImage]::Height; $Row++) {
            For([Int]$Column = 0; $Column -LT [SceneImage]::Width; $Column++) {
                [ATSceneImageString]$Cell = $this.Image[$Row, $Column]

                If($null -NE $Cell) {
                    $Composite += "$($Cell.ToAnsiControlSequenceString())"
                }
            }
        }

        Return "$($Composite)"
    }
}
