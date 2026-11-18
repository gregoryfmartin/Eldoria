using namespace System
using namespace System.Collections.Generic

Set-StrictMode -Version Latest





###############################################################################
#
# MAP TILE
#
# REPRESENTS A WORLD MAP TILE AND SERVES AS THE RANDOM ENCOUNTER ENTRY POINT
# INTO NVN COMBAT FOR A GIVEN REGION CODE AND ENCOUNTER RATE.
#
###############################################################################

Class MapTile {
    Static [Hashtable]$RegionEncounterTable = @{
        0 = @('Bat', 'Nightwing', 'Wingblight', 'Darkfang', 'Nocturna', 'Bloodswoop', 'Duskbane')
    }

    [Boolean]$BattleAllowed
    [Double]$EncounterRate
    [Int]$RegionCode
    [Int]$MinSquadSize
    [Int]$MaxSquadSize

    MapTile() {
        $this.BattleAllowed = $true
        $this.EncounterRate = 0.50
        $this.RegionCode    = 0
        $this.MinSquadSize  = 1
        $this.MaxSquadSize  = 6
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
        [String[]]$Pool = [MapTile]::RegionEncounterTable.ContainsKey($this.RegionCode) ? [String[]][MapTile]::RegionEncounterTable[$this.RegionCode] : [BattleCatalog]::GetEnemySpeciesNames()
        [Int]$SpeciesIdx     = Get-Random -Minimum 0 -Maximum $Pool.Length
        [String]$SpeciesName = $Pool[$SpeciesIdx]
        [Int]$SquadCount     = Get-Random -Minimum $this.MinSquadSize -Maximum ($this.MaxSquadSize + 1)

        Return [BattleCatalog]::CreateEnemySquad($SpeciesName, $SquadCount, $ImageOrigin)
    }
}
