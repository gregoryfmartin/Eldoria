using namespace System
using namespace System.Collections.Generic

Set-StrictMode -Version Latest





###############################################################################
#
# WORLD MAP
#
# REPRESENTS AN OVERWORLD OR MULTI-FLOOR SUB-MAP GRID WITH TILE ACCESSORS,
# SUB-MAP REGISTRY, AND PUB RUMORS.
#
###############################################################################

Class WorldMap {
    [String]$MapId
    [String]$Name
    [Int]$Width
    [Int]$Height
    [Boolean]$IsSubMap
    [BiomeType]$ThemeBiome
    [Int]$FloorIndex
    [Int]$TotalFloors
    [Int]$ConcentricRing
    [Int]$SpawnRow
    [Int]$SpawnColumn
    [MapTile[,]]$Tiles
    [Dictionary[String, WorldMap]]$SubMaps
    [List[String]]$PubRumors

    WorldMap() {
        $this.MapId          = 'world'
        $this.Name           = ''
        $this.Width          = 0
        $this.Height         = 0
        $this.IsSubMap       = $false
        $this.ThemeBiome     = [BiomeType]::Plains
        $this.FloorIndex     = 0
        $this.TotalFloors    = 1
        $this.ConcentricRing = 0
        $this.SpawnRow       = 0
        $this.SpawnColumn    = 0
        $this.Tiles          = [MapTile[,]]::new(0, 0)
        $this.SubMaps        = [Dictionary[String, WorldMap]]::new([StringComparer]::OrdinalIgnoreCase)
        $this.PubRumors      = [List[String]]::new()
    }

    WorldMap(
        [String]$MapId,
        [String]$Name,
        [Int]$Width,
        [Int]$Height
    ) {
        $this.MapId          = $MapId
        $this.Name           = $Name
        $this.Width          = $Width
        $this.Height         = $Height
        $this.IsSubMap       = $false
        $this.ThemeBiome     = [BiomeType]::Plains
        $this.FloorIndex     = 0
        $this.TotalFloors    = 1
        $this.ConcentricRing = 0
        $this.SpawnRow       = 0
        $this.SpawnColumn    = 0
        $this.Tiles          = [MapTile[,]]::new($Height, $Width)
        $this.SubMaps        = [Dictionary[String, WorldMap]]::new([StringComparer]::OrdinalIgnoreCase)
        $this.PubRumors      = [List[String]]::new()
    }

    [Boolean]InBounds(
        [Int]$Row,
        [Int]$Column
    ) {
        Return (($Row -GE 0) -AND ($Row -LT $this.Height) -AND ($Column -GE 0) -AND ($Column -LT $this.Width))
    }

    [MapTile]GetTile(
        [Int]$Row,
        [Int]$Column
    ) {
        If($this.InBounds($Row, $Column) -EQ $false) {
            Return $null
        }

        Return $this.Tiles[$Row, $Column]
    }

    [Void]SetTile(
        [Int]$Row,
        [Int]$Column,
        [MapTile]$Tile
    ) {
        If($this.InBounds($Row, $Column) -EQ $true) {
            $this.Tiles[$Row, $Column] = $Tile
        }
    }

    [WorldMap]GetMapById(
        [String]$TargetMapId
    ) {
        If([String]::IsNullOrEmpty($TargetMapId) -EQ $true) {
            Return $null
        }

        If(($TargetMapId -EQ 'world') -OR ($TargetMapId -EQ $this.MapId)) {
            Return $this
        }

        If($this.SubMaps.ContainsKey($TargetMapId) -EQ $true) {
            Return $this.SubMaps[$TargetMapId]
        }

        Return $null
    }
}
