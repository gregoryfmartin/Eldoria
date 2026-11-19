using namespace System
using namespace System.Collections

Set-StrictMode -Version Latest





###############################################################################
#
# SI INTERNAL BASE
#
# A SPECIALIZATION OF SCENE IMAGE THAT LOADS COLOR MAP DATA FROM JSON OR
# DIRECT COLOR ARRAYS.
#
###############################################################################

Class SIInternalBase : SceneImage {
    [ATBackgroundColor24[]]$ColorMap

    SIInternalBase() : base() {
        $this.ColorMap = New-Object 'ATBackgroundColor24[]' ([Int32]([SceneImage]::Width * [SceneImage]::Height))
    }

    SIInternalBase(
        [String]$JsonConfigPath
    ) : base() {
        $this.ColorMap = New-Object 'ATBackgroundColor24[]' ([Int32]([SceneImage]::Width * [SceneImage]::Height))

        $this.LoadFromJson($JsonConfigPath)
    }

    SIInternalBase(
        [String]$JsonConfigPath,
        [ATCoordinates]$Origin
    ) : base() {
        $this.Initialize($Origin)
        $this.ColorMap = New-Object 'ATBackgroundColor24[]' ([Int32]([SceneImage]::Width * [SceneImage]::Height))

        $this.LoadFromJson($JsonConfigPath)
    }

    SIInternalBase(
        [ATBackgroundColor24[]]$ColorMap,
        [ATCoordinates]$Origin
    ) : base() {
        $this.Initialize($Origin)
        $this.ColorMap = $null

        $this.CreateSceneImageATString($ColorMap)
    }

    [Void]LoadFromJson(
        [String]$JsonConfigPath
    ) {
        If(([String]::IsNullOrEmpty($JsonConfigPath) -EQ $true) -OR ((Test-Path -Path $JsonConfigPath) -EQ $false)) {
            Return
        }

        [Hashtable]$JsonData = Get-Content -Raw -Path $JsonConfigPath | ConvertFrom-Json -AsHashtable

        If(($null -EQ $JsonData) -OR ($JsonData.ContainsKey('ColorData') -EQ $false) -OR ($null -EQ $JsonData['ColorData'])) {
            Return
        }

        If($null -EQ $this.ColorMap) {
            $this.ColorMap = New-Object 'ATBackgroundColor24[]' ([Int32]([SceneImage]::Width * [SceneImage]::Height))
        }

        [Int]$Index    = 0
        [Int]$MaxCells = $this.ColorMap.Length

        Foreach($Entry in $JsonData['ColorData']) {
            If($Index -GE $MaxCells) {
                Break
            }

            If($null -EQ $Entry) {
                $this.ColorMap[$Index] = [ATBackgroundColor24None]::new()
            } Elseif($Entry -IS [String]) {
                [String]$ColorName = $Entry

                If(($ColorName -EQ 'None') -OR ($ColorName.Length -EQ 0)) {
                    $this.ColorMap[$Index] = [ATBackgroundColor24None]::new()
                } Else {
                    $this.ColorMap[$Index] = [ATBackgroundColor24]::new([ColorLibrary]::$ColorName)
                }
            } Elseif((($Entry -IS [Array]) -OR ($Entry -IS [IList])) -AND ($Entry.Count -GE 3)) {
                $this.ColorMap[$Index] = [ATBackgroundColor24]::new(
                    [TrueColor]::new(
                        [ColorChannel]::new([Int]$Entry[0]),
                        [ColorChannel]::new([Int]$Entry[1]),
                        [ColorChannel]::new([Int]$Entry[2])
                    )
                )
            } Else {
                $this.ColorMap[$Index] = [ATBackgroundColor24None]::new()
            }

            $Index++
        }

        $this.CreateSceneImageATString($this.ColorMap)
        $this.ColorMap = $null
    }
}
