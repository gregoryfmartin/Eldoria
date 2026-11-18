using namespace System
using namespace System.Collections

Set-StrictMode -Version Latest





###############################################################################
#
# EEI INTERNAL BASE
#
# AN EXPRESSION OF THE ENEMY ENTITY IMAGE THAT LOADS COLOR MAP DATA FROM JSON
# OR DIRECT COLOR ARRAYS.
#
###############################################################################

Class EEIInternalBase : EnemyEntityImage {
    [ATBackgroundColor24[]]$ColorMap

    EEIInternalBase() : base() {
        $this.ColorMap = New-Object 'ATBackgroundColor24[]' ([Int32]($this.Width * $this.Height))
    }

    EEIInternalBase(
        [String]$JsonConfigPath
    ) : base() {
        $this.ColorMap = New-Object 'ATBackgroundColor24[]' ([Int32]($this.Width * $this.Height))

        $this.LoadFromJson($JsonConfigPath)
    }

    EEIInternalBase(
        [String]$JsonConfigPath,
        [ATCoordinates]$Origin
    ) : base($Origin) {
        $this.ColorMap = New-Object 'ATBackgroundColor24[]' ([Int32]($this.Width * $this.Height))

        $this.LoadFromJson($JsonConfigPath)
    }

    [Void]LoadFromJson(
        [String]$JsonConfigPath
    ) {
        If(([String]::IsNullOrEmpty($JsonConfigPath) -EQ $true) -OR ((Test-Path -Path $JsonConfigPath) -EQ $false)) {
            Return
        }

        [Hashtable]$JsonData = Get-Content -Raw -Path $JsonConfigPath | ConvertFrom-Json -AsHashtable

        If(($null -EQ $JsonData) -OR ($JsonData.ContainsKey('ColorData') -EQ $false)) {
            Return
        }

        If($null -EQ $this.ColorMap) {
            $this.ColorMap = New-Object 'ATBackgroundColor24[]' ([Int32]($this.Width * $this.Height))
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
            } Elseif(($Entry -IS [Array]) -OR ($Entry -IS [IList])) {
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

        $this.CreateImageATString($this.ColorMap)
        $this.ColorMap = $null
    }
}
