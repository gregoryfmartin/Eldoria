using namespace System
using namespace System.Collections.Generic

Set-StrictMode -Version Latest





###############################################################################
#
# MAP TILE
#
# REPRESENTS A SINGLE WORLD OR SUB-MAP TILE INCLUDING TERRAIN BIOME, POI
# METADATA, CARDINAL EXITS, ROAD BITMASK, WARP TARGETS, AND RANDOM ENCOUNTERS.
#
###############################################################################

Class MapTile {
    Static [Int]$TileExitNorth            = 0
    Static [Int]$TileExitSouth            = 1
    Static [Int]$TileExitEast             = 2
    Static [Int]$TileExitWest             = 3
    Static [Int]$RoadNorth                = 1
    Static [Int]$RoadSouth                = 2
    Static [Int]$RoadEast                 = 4
    Static [Int]$RoadWest                 = 8

    Static [Hashtable]$RegionEncounterTable = @{
        0 = @('Bat', 'Nightwing')
        1 = @('Bat', 'Nightwing', 'Wingblight')
        2 = @('Nightwing', 'Wingblight', 'Darkfang')
        3 = @('Wingblight', 'Darkfang', 'Nocturna')
        4 = @('Darkfang', 'Nocturna', 'Bloodswoop')
        5 = @('Nocturna', 'Bloodswoop', 'Duskbane')
        6 = @('Bloodswoop', 'Duskbane')
    }

    [Boolean]$BattleAllowed
    [Double]$EncounterRate
    [Int]$RegionCode
    [Int]$MinSquadSize
    [Int]$MaxSquadSize
    [BiomeType]$Biome
    [MapPoiType]$PoiType
    [String]$PoiName
    [String]$PoiDescription
    [Boolean]$PoiInteracted
    [Int]$ConcentricRing
    [Int]$RoadMask
    [Boolean[]]$Exits
    [String]$WarpTargetMapId
    [Int]$WarpTargetRow
    [Int]$WarpTargetColumn

    MapTile() {
        $this.BattleAllowed = $true
        $this.EncounterRate = 0.50
        $this.RegionCode    = 0
        $this.MinSquadSize  = 1
        $this.MaxSquadSize  = 6
        $this.InitializeNavigationDefaults()
    }

    MapTile(
        [Boolean]$BattleAllowed,
        [Double]$EncounterRate,
        [Int]$RegionCode,
        [Int]$MinSquadSize,
        [Int]$MaxSquadSize
    ) {
        [Int]$SafeMin       = [Math]::Clamp($MinSquadSize, 1, 6)
        [Int]$SafeMax       = [Math]::Clamp($MaxSquadSize, $SafeMin, 6)
        $this.BattleAllowed = $BattleAllowed
        $this.EncounterRate = [Math]::Clamp($EncounterRate, 0.0, 1.0)
        $this.RegionCode    = $RegionCode
        $this.MinSquadSize  = $SafeMin
        $this.MaxSquadSize  = $SafeMax
        $this.InitializeNavigationDefaults()
    }

    [Void]InitializeNavigationDefaults() {
        $this.Biome            = [BiomeType]::Plains
        $this.PoiType          = [MapPoiType]::None
        $this.PoiName          = ''
        $this.PoiDescription   = ''
        $this.PoiInteracted    = $false
        $this.ConcentricRing   = 0
        $this.RoadMask         = 0
        $this.Exits            = [Boolean[]]@($true, $true, $true, $true)
        $this.WarpTargetMapId  = ''
        $this.WarpTargetRow    = 0
        $this.WarpTargetColumn = 0
    }

    [Boolean]CheckBattleStep() {
        If($this.BattleAllowed -EQ $false) {
            Return $false
        }

        [Double]$Roll = Get-Random -Minimum 0.0 -Maximum 1.0

        Return ($Roll -LE $this.EncounterRate)
    }

    [List[EnemyEntity]]GenerateEncounterSquad(
        [ATCoordinates]$ImageOrigin
    ) {
        [String[]]$Pool      = ([MapTile]::RegionEncounterTable.ContainsKey($this.RegionCode) -EQ $true) ? [String[]][MapTile]::RegionEncounterTable[$this.RegionCode] : [BattleCatalog]::GetEnemySpeciesNames()
        [Int]$SpeciesIdx     = Get-Random -Minimum 0 -Maximum $Pool.Length
        [String]$SpeciesName = $Pool[$SpeciesIdx]
        [Int]$SquadCount     = Get-Random -Minimum $this.MinSquadSize -Maximum ($this.MaxSquadSize + 1)

        Return [BattleCatalog]::CreateEnemySquad($SpeciesName, $SquadCount, $ImageOrigin)
    }
}
