using namespace System
using namespace System.Collections.Generic

Set-StrictMode -Version Latest





###############################################################################
#
# WORLD GENERATOR
#
# INCREMENTAL 6-PHASE PROCEDURAL GENERATOR FOR OVERWORLD BIOMES, CONNECTIVITY,
# CONCENTRIC DIFFICULTY RINGS, POIS, A-STAR TOWN ROADS, AND MULTI-FLOOR CAVES
# AND DUNGEONS.
#
###############################################################################

Class WorldGenerator {
    Static [String[]]$TownNames = @(
        'Willowbrook', 'Ironford', 'Sunspire', 'Briarwood', 'Mistvale',
        'Goldcrest', 'Ashenhold', 'Frostwatch', 'Silverport', 'Thornwick',
        'Amberfall', 'Stonebridge', 'Ravenrock', 'Dawnwatch', 'Cindervale',
        'Starfall', 'Highreach', 'Mossgate', 'Redcliff', 'Duskhollow',
        'Evermoor', 'Clearwater', 'Oakenshield', 'Stormhaven'
    )

    Static [String[]]$CaveNames = @(
        'Whispering Cavern', 'Obsidian Hollow', 'Crystal Grotto', 'Frostfang Cave',
        'Echoing Rift', 'Deepstone Maw', 'Gloomhollow Cavern', 'Shalebarrow Pit',
        'Sunken Burrow', 'Ambervein Mine', 'Rimecrest Cavern', 'Hollowfang Den',
        'Basalt Chasm', 'Wyrmscar Tunnel', 'Cragspire Grotto', 'Duskreach Cave',
        'Ashfall Caverns', 'Ironvein Hollow', 'Silvermist Cave', 'Coldspring Vault'
    )

    Static [String[]]$DungeonNames = @(
        'Sunken Keep', 'Blighted Citadel', 'Dread Vault', 'Ashen Crypt',
        'Shadowspire Ruins', 'Ironclad Bastion', 'Forsaken Sanctum', 'Bloodmoon Keep',
        'Shattered Stronghold', 'Withered Spire', 'Obsidian Fortress', 'Grimwatch Abbey',
        'Netherstone Keep', 'Bonechill Catacombs', 'Cursed Reliquary', 'Thornspire Ruins'
    )

    Static [String[]]$LandmarkNames = @(
        'Sunstone Obelisk', 'Whispering Monolith', 'Astral Waystone', 'Elder Cairn',
        'Moonwell Pillar', 'Shattered Altar', 'Beacon of Dawn', 'Verdant Spire',
        'Starweaver Shrine', 'Sentinel Arch', 'Runed Dolmen', 'Chronicle Pillar',
        'Windcarved Spire', 'Solstice Marker', 'Azure Sanctuary', 'Oakhaven Memorial'
    )

    [WorldGenPhase]$Phase
    [ClampableInt]$Progress
    [String]$StatusText
    [WorldMapSizePreset]$SizePreset
    [Int]$Seed
    [WorldMap]$World

    Hidden [Int]$MapSize
    Hidden [Random]$Rng
    Hidden [FastNoiseLite]$ElevNoise
    Hidden [FastNoiseLite]$TempNoise
    Hidden [FastNoiseLite]$MoistNoise
    Hidden [Double[,]]$ElevGrid
    Hidden [Double[,]]$TempGrid
    Hidden [Double[,]]$MoistGrid
    Hidden [Int]$CurrentRow
    Hidden [List[Int[]]]$TownCoords
    Hidden [List[Hashtable]]$SubMapTargets
    Hidden [Int]$SubMapCursor

    WorldGenerator() {
        $this.Phase         = [WorldGenPhase]::Idle
        $this.Progress      = [ClampableInt]::new(0, 0, 100)
        $this.StatusText    = 'Idle'
        $this.SizePreset    = [WorldMapSizePreset]::Normal
        $this.Seed          = 1337
        $this.World         = $null
        $this.MapSize       = 60
        $this.Rng           = [Random]::new(1337)
        $this.ElevNoise     = [FastNoiseLite]::new()
        $this.TempNoise     = [FastNoiseLite]::new()
        $this.MoistNoise    = [FastNoiseLite]::new()
        $this.ElevGrid      = [Double[,]]::new(0, 0)
        $this.TempGrid      = [Double[,]]::new(0, 0)
        $this.MoistGrid     = [Double[,]]::new(0, 0)
        $this.CurrentRow    = 0
        $this.TownCoords    = [List[Int[]]]::new()
        $this.SubMapTargets = [List[Hashtable]]::new()
        $this.SubMapCursor  = 0
    }

    [Void]StartGeneration(
        [WorldMapSizePreset]$SizePreset,
        [Int]$Seed,
        [ClampableInt]$BoundProgress
    ) {
        $this.SizePreset = $SizePreset
        $this.Seed       = $Seed
        $this.MapSize    = [Int]$SizePreset

        If($null -NE $BoundProgress) {
            $this.Progress = $BoundProgress
        } Else {
            $this.Progress = [ClampableInt]::new(0, 0, 100)
        }

        $this.Progress.SetValue(0)

        $this.Phase         = [WorldGenPhase]::NoiseSampling
        $this.StatusText    = 'Sampling terrain noise...'
        $this.Rng           = [Random]::new($Seed)
        $this.World         = [WorldMap]::new('world', "Eldoria ($($SizePreset))", $this.MapSize, $this.MapSize)
        $this.ElevGrid      = [Double[,]]::new($this.MapSize, $this.MapSize)
        $this.TempGrid      = [Double[,]]::new($this.MapSize, $this.MapSize)
        $this.MoistGrid     = [Double[,]]::new($this.MapSize, $this.MapSize)
        $this.CurrentRow    = 0
        $this.TownCoords    = [List[Int[]]]::new()
        $this.SubMapTargets = [List[Hashtable]]::new()
        $this.SubMapCursor  = 0

        [Single]$ElevFreq  = [Single]((2.8 / [Single]$this.MapSize) + 0.012)
        [Single]$TempFreq  = [Single]((2.0 / [Single]$this.MapSize) + 0.008)
        [Single]$MoistFreq = [Single]((2.2 / [Single]$this.MapSize) + 0.010)

        $this.ElevNoise = [FastNoiseLite]::new()
        $this.ElevNoise.SetSeed($Seed)
        $this.ElevNoise.SetNoiseType([FnlNoiseType]::OpenSimplex2)
        $this.ElevNoise.SetFractalType([FnlFractalType]::FBm)
        $this.ElevNoise.SetFractalOctaves(2)
        $this.ElevNoise.SetFrequency($ElevFreq)

        $this.TempNoise = [FastNoiseLite]::new()
        $this.TempNoise.SetSeed($Seed + 1013)
        $this.TempNoise.SetNoiseType([FnlNoiseType]::OpenSimplex2)
        $this.TempNoise.SetFractalType([FnlFractalType]::None)
        $this.TempNoise.SetFrequency($TempFreq)

        $this.MoistNoise = [FastNoiseLite]::new()
        $this.MoistNoise.SetSeed($Seed + 2027)
        $this.MoistNoise.SetNoiseType([FnlNoiseType]::OpenSimplex2)
        $this.MoistNoise.SetFractalType([FnlFractalType]::None)
        $this.MoistNoise.SetFrequency($MoistFreq)
    }

    [Boolean]Step() {
        If(($this.Phase -EQ [WorldGenPhase]::Idle) -OR ($this.Phase -EQ [WorldGenPhase]::Complete)) {
            Return $false
        }

        Switch($this.Phase) {
            ([WorldGenPhase]::NoiseSampling) {
                $this.StepNoiseSampling()

                Return $true
            }

            ([WorldGenPhase]::BiomeAndConnectivity) {
                $this.StepBiomeAndConnectivity()

                Return $true
            }

            ([WorldGenPhase]::RingsAndDifficulty) {
                $this.StepRingsAndDifficulty()

                Return $true
            }

            ([WorldGenPhase]::PoiPlacement) {
                $this.StepPoiPlacement()

                Return $true
            }

            ([WorldGenPhase]::RoadNetwork) {
                $this.StepRoadNetwork()

                Return $true
            }

            ([WorldGenPhase]::SubMapGeneration) {
                Return $this.StepSubMapGeneration()
            }

            Default {
                Return $false
            }
        }

        Return $false
    }

    Hidden [Void]StepNoiseSampling() {
        [Int]$N                 = $this.MapSize
        [Int]$EndRow            = [Math]::Min($N, $this.CurrentRow + 25)
        [Double]$Half           = ($N - 1) / 2.0
        [FastNoiseLite]$ENoise  = $this.ElevNoise
        [FastNoiseLite]$TNoise  = $this.TempNoise
        [FastNoiseLite]$MNoise  = $this.MoistNoise
        [Double[,]]$EGrid       = $this.ElevGrid
        [Double[,]]$TGrid       = $this.TempGrid
        [Double[,]]$MGrid       = $this.MoistGrid

        For([Int]$Row = $this.CurrentRow; $Row -LT $EndRow; $Row++) {
            [Double]$Dy         = ($Half -GT 0.0) ? (($Row - $Half) / $Half) : 0.0
            [Boolean]$RowBorder = (($Row -EQ 0) -OR ($Row -EQ ($N - 1)))

            For([Int]$Col = 0; $Col -LT $N; $Col++) {
                [Double]$RawT      = (($TNoise.GetNoise($Col, $Row) + 1.0) * 0.5)
                [Double]$RawM      = (($MNoise.GetNoise($Col, $Row) + 1.0) * 0.5)
                $TGrid[$Row, $Col] = [Math]::Clamp((($RawT - 0.5) * 1.75) + 0.5, 0.0, 1.0)
                $MGrid[$Row, $Col] = [Math]::Clamp((($RawM - 0.5) * 1.75) + 0.5, 0.0, 1.0)

                If(($RowBorder -EQ $true) -OR ($Col -EQ 0) -OR ($Col -EQ ($N - 1))) {
                    $EGrid[$Row, $Col] = 0.0
                } Else {
                    [Double]$Dx        = ($Half -GT 0.0) ? (($Col - $Half) / $Half) : 0.0
                    [Double]$Dist      = [Math]::Sqrt(($Dx * $Dx) + ($Dy * $Dy))
                    [Double]$Falloff   = [Math]::Pow([Math]::Min(1.0, $Dist), 2.2) * 0.62
                    [Double]$RawE      = (($ENoise.GetNoise($Col, $Row) + 1.0) * 0.5)
                    [Double]$ScaledE   = [Math]::Clamp((($RawE - 0.5) * 1.45) + 0.5, 0.0, 1.0)
                    $EGrid[$Row, $Col] = [Math]::Clamp($ScaledE + 0.14 - $Falloff, 0.0, 1.0)
                }
            }
        }

        $this.CurrentRow = $EndRow

        If($this.CurrentRow -GE $N) {
            $this.Phase      = [WorldGenPhase]::BiomeAndConnectivity
            $this.StatusText = 'Classifying biomes and connecting landmass...'
            $this.Progress.SetValue(30)
        } Else {
            [Int]$Pct = [Int][Math]::Round((30.0 * $this.CurrentRow) / [Double]$N)
            $this.Progress.SetValue($Pct)
            $this.StatusText = "Sampling terrain noise ($($this.CurrentRow)/$($N) rows)..."
        }
    }

    Hidden [BiomeType]ClassifyBiome(
        [Double]$Elev,
        [Double]$Temp,
        [Double]$Moist
    ) {
        If($Elev -LT 0.36) {
            Return [BiomeType]::Ocean
        }

        If($Elev -GE 0.74) {
            If($Temp -LT 0.42) {
                Return [BiomeType]::HighTundra
            }

            If(($Temp -GT 0.65) -AND ($Moist -LT 0.45)) {
                Return [BiomeType]::Badlands
            }

            Return [BiomeType]::Highlands
        }

        If($Temp -LT 0.32) {
            If($Elev -GE 0.60) {
                Return [BiomeType]::HighTundra
            }

            Return [BiomeType]::Tundra
        }

        If(($Temp -GT 0.66) -AND ($Moist -LT 0.44)) {
            If(($Elev -GE 0.62) -OR ($Moist -LT 0.24)) {
                Return [BiomeType]::Badlands
            }

            Return [BiomeType]::Desert
        }

        If($Moist -GT 0.62) {
            If(($Temp -GT 0.56) -AND ($Elev -LT 0.52)) {
                Return [BiomeType]::Swamp
            }

            If(($Moist -GT 0.76) -OR ($Temp -LT 0.46)) {
                Return [BiomeType]::DarkForest
            }

            Return [BiomeType]::Forest
        }

        If($Moist -GT 0.46) {
            Return [BiomeType]::Forest
        }

        If($Elev -GE 0.64) {
            Return [BiomeType]::Highlands
        }

        Return [BiomeType]::Plains
    }

    Hidden [Void]StepBiomeAndConnectivity() {
        [Int]$N              = $this.MapSize
        [MapTile[,]]$Grid    = $this.World.Tiles
        [Double[,]]$EGrid    = $this.ElevGrid
        [Double[,]]$TGrid    = $this.TempGrid
        [Double[,]]$MGrid    = $this.MoistGrid
        [Int]$TotalLandCount = 0

        For([Int]$Row = 0; $Row -LT $N; $Row++) {
            For([Int]$Col = 0; $Col -LT $N; $Col++) {
                [MapTile]$Tile  = [MapTile]::new()
                [BiomeType]$Bio = $this.ClassifyBiome($EGrid[$Row, $Col], $TGrid[$Row, $Col], $MGrid[$Row, $Col])
                $Tile.Biome     = $Bio

                If($Bio -EQ [BiomeType]::Ocean) {
                    $Tile.BattleAllowed = $false
                    $Tile.EncounterRate = 0.0
                } Else {
                    $TotalLandCount++
                }

                $Grid[$Row, $Col] = $Tile
            }
        }

        # SPIRAL OUT FROM CENTER TO LOCATE A PLAINS OR FOREST SPAWN TILE
        [Int]$CenterR    = [Int][Math]::Floor($N / 2)
        [Int]$CenterC    = [Int][Math]::Floor($N / 2)
        [Int]$MaxSearch  = [Math]::Max(2, [Int][Math]::Floor($N / 4))
        [Int]$SpawnR     = -1
        [Int]$SpawnC     = -1

        For([Int]$Radius = 0; $Radius -LE $MaxSearch; $Radius++) {
            For([Int]$Dr = -$Radius; $Dr -LE $Radius; $Dr++) {
                For([Int]$Dc = -$Radius; $Dc -LE $Radius; $Dc++) {
                    If(([Math]::Abs($Dr) -NE $Radius) -AND ([Math]::Abs($Dc) -NE $Radius)) {
                        Continue
                    }

                    [Int]$R = $CenterR + $Dr
                    [Int]$C = $CenterC + $Dc

                    If(($R -LE 0) -OR ($R -GE ($N - 1)) -OR ($C -LE 0) -OR ($C -GE ($N - 1))) {
                        Continue
                    }

                    [BiomeType]$B = $Grid[$R, $C].Biome

                    If(($B -EQ [BiomeType]::Plains) -OR ($B -EQ [BiomeType]::Forest)) {
                        $SpawnR = $R
                        $SpawnC = $C

                        Break
                    }
                }

                If($SpawnR -GE 0) {
                    Break
                }
            }

            If($SpawnR -GE 0) {
                Break
            }
        }

        # FORCE A SAFE 3X3 PLAINS STARTER CLUSTER IF CENTER REGION LACKED PLAINS/FOREST
        If($SpawnR -LT 0) {
            $SpawnR = $CenterR
            $SpawnC = $CenterC

            For([Int]$Dr = -1; $Dr -LE 1; $Dr++) {
                For([Int]$Dc = -1; $Dc -LE 1; $Dc++) {
                    [Int]$R = [Math]::Clamp($SpawnR + $Dr, 1, $N - 2)
                    [Int]$C = [Math]::Clamp($SpawnC + $Dc, 1, $N - 2)
                    $Grid[$R, $C].Biome         = [BiomeType]::Plains
                    $Grid[$R, $C].BattleAllowed = $true
                }
            }
        } Else {
            # ENSURE AT LEAST TWO ADJACENT LAND TILES AROUND SPAWN
            [Int]$AdjLand = 0
            [Int[]]$DirsR = @(-1, 1, 0, 0)
            [Int[]]$DirsC = @(0, 0, 1, -1)

            For([Int]$D = 0; $D -LT 4; $D++) {
                [Int]$Nr = $SpawnR + $DirsR[$D]
                [Int]$Nc = $SpawnC + $DirsC[$D]

                If(($Nr -GT 0) -AND ($Nr -LT ($N - 1)) -AND ($Nc -GT 0) -AND ($Nc -LT ($N - 1))) {
                    If($Grid[$Nr, $Nc].Biome -NE [BiomeType]::Ocean) {
                        $AdjLand++
                    }
                }
            }

            If($AdjLand -LT 2) {
                For([Int]$Dr = -1; $Dr -LE 1; $Dr++) {
                    For([Int]$Dc = -1; $Dc -LE 1; $Dc++) {
                        [Int]$R = [Math]::Clamp($SpawnR + $Dr, 1, $N - 2)
                        [Int]$C = [Math]::Clamp($SpawnC + $Dc, 1, $N - 2)

                        If($Grid[$R, $C].Biome -EQ [BiomeType]::Ocean) {
                            $Grid[$R, $C].Biome         = [BiomeType]::Plains
                            $Grid[$R, $C].BattleAllowed = $true
                        }
                    }
                }
            }
        }

        $this.World.SpawnRow    = $SpawnR
        $this.World.SpawnColumn = $SpawnC

        # BFS FLOOD-FILL TO ENSURE MAIN LANDMASS SIZE AND 100% FOOT CONNECTIVITY
        [Int]$TotalCells     = $N * $N
        [Int[]]$Queue        = [Int[]]::new($TotalCells)
        [Boolean[]]$Visited  = [Boolean[]]::new($TotalCells)
        [Int]$MinLandNeeded  = [Math]::Max(60, [Int][Math]::Floor($TotalCells * 0.25))
        [Int]$ReachableCount = $this.RunLandBfs($SpawnR, $SpawnC, $Queue, $Visited)

        For([Int]$BridgeAttempt = 0; $BridgeAttempt -LT 4; $BridgeAttempt++) {
            If($ReachableCount -GE $MinLandNeeded) {
                Break
            }

            # FIND AN UNVISITED LAND TILE AND BRIDGE IT TO NEAREST REACHABLE LAND
            [Int]$TargetR = -1
            [Int]$TargetC = -1
            [Int]$BestD   = [Int]::MaxValue

            For([Int]$R = 1; $R -LT ($N - 1); $R++) {
                For([Int]$C = 1; $C -LT ($N - 1); $C++) {
                    [Int]$Idx = ($R * $N) + $C

                    If(($Visited[$Idx] -EQ $false) -AND ($Grid[$R, $C].Biome -NE [BiomeType]::Ocean)) {
                        [Int]$Dist = [Math]::Abs($R - $SpawnR) + [Math]::Abs($C - $SpawnC)

                        If($Dist -LT $BestD) {
                            $BestD   = $Dist
                            $TargetR = $R
                            $TargetC = $C
                        }
                    }
                }
            }

            If($TargetR -LT 0) {
                Break
            }

            [Int]$FromR    = $SpawnR
            [Int]$FromC    = $SpawnC
            [Int]$BestFrom = [Int]::MaxValue

            For([Int]$I = 0; $I -LT $ReachableCount; $I++) {
                [Int]$QIdx = $Queue[$I]
                [Int]$Qr   = [Int][Math]::Floor($QIdx / $N)
                [Int]$Qc   = $QIdx % $N
                [Int]$D    = [Math]::Abs($Qr - $TargetR) + [Math]::Abs($Qc - $TargetC)

                If($D -LT $BestFrom) {
                    $BestFrom = $D
                    $FromR    = $Qr
                    $FromC    = $Qc
                }
            }

            $this.CarvePlainsBridge($FromR, $FromC, $TargetR, $TargetC)
            $ReachableCount = $this.RunLandBfs($SpawnR, $SpawnC, $Queue, $Visited)
        }

        # CONVERT ANY REMAINING DISCONNECTED LAND POCKETS TO OCEAN
        For([Int]$R = 0; $R -LT $N; $R++) {
            For([Int]$C = 0; $C -LT $N; $C++) {
                [Int]$Idx      = ($R * $N) + $C
                [MapTile]$Tile = $Grid[$R, $C]

                If(($Tile.Biome -NE [BiomeType]::Ocean) -AND ($Visited[$Idx] -EQ $false)) {
                    $Tile.Biome         = [BiomeType]::Ocean
                    $Tile.BattleAllowed = $false
                    $Tile.EncounterRate = 0.0
                }
            }
        }

        # WIRE CARDINAL EXITS BASED ON ADJACENT NON-OCEAN NEIGHBORS
        For([Int]$R = 0; $R -LT $N; $R++) {
            For([Int]$C = 0; $C -LT $N; $C++) {
                [Boolean]$ExitN = (($R -GT 0) -AND ($Grid[($R - 1), $C].Biome -NE [BiomeType]::Ocean))
                [Boolean]$ExitS = (($R -LT ($N - 1)) -AND ($Grid[($R + 1), $C].Biome -NE [BiomeType]::Ocean))
                [Boolean]$ExitE = (($C -LT ($N - 1)) -AND ($Grid[$R, ($C + 1)].Biome -NE [BiomeType]::Ocean))
                [Boolean]$ExitW = (($C -GT 0) -AND ($Grid[$R, ($C - 1)].Biome -NE [BiomeType]::Ocean))

                $Grid[$R, $C].Exits = [Boolean[]]@($ExitN, $ExitS, $ExitE, $ExitW)
            }
        }

        $this.Phase      = [WorldGenPhase]::RingsAndDifficulty
        $this.StatusText = 'Computing concentric difficulty rings...'
        $this.Progress.SetValue(45)
    }

    Hidden [Int]RunLandBfs(
        [Int]$StartR,
        [Int]$StartC,
        [Int[]]$Queue,
        [Boolean[]]$Visited
    ) {
        [Array]::Clear($Visited, 0, $Visited.Length)

        [Int]$N           = $this.MapSize
        [MapTile[,]]$Grid = $this.World.Tiles
        [Int]$StartIdx    = ($StartR * $N) + $StartC
        [Int]$Head        = 0
        [Int]$Tail        = 0

        $Queue[$Tail++]    = $StartIdx
        $Visited[$StartIdx] = $true

        While($Head -LT $Tail) {
            [Int]$Curr = $Queue[$Head++]
            [Int]$R    = [Int][Math]::Floor($Curr / $N)
            [Int]$C    = $Curr % $N

            If($R -GT 0) {
                [Int]$NIdx = (($R - 1) * $N) + $C

                If(($Visited[$NIdx] -EQ $false) -AND ($Grid[($R - 1), $C].Biome -NE [BiomeType]::Ocean)) {
                    $Visited[$NIdx] = $true
                    $Queue[$Tail++] = $NIdx
                }
            }

            If($R -LT ($N - 1)) {
                [Int]$SIdx = (($R + 1) * $N) + $C

                If(($Visited[$SIdx] -EQ $false) -AND ($Grid[($R + 1), $C].Biome -NE [BiomeType]::Ocean)) {
                    $Visited[$SIdx] = $true
                    $Queue[$Tail++] = $SIdx
                }
            }

            If($C -LT ($N - 1)) {
                [Int]$EIdx = ($R * $N) + ($C + 1)

                If(($Visited[$EIdx] -EQ $false) -AND ($Grid[$R, ($C + 1)].Biome -NE [BiomeType]::Ocean)) {
                    $Visited[$EIdx] = $true
                    $Queue[$Tail++] = $EIdx
                }
            }

            If($C -GT 0) {
                [Int]$WIdx = ($R * $N) + ($C - 1)

                If(($Visited[$WIdx] -EQ $false) -AND ($Grid[$R, ($C - 1)].Biome -NE [BiomeType]::Ocean)) {
                    $Visited[$WIdx] = $true
                    $Queue[$Tail++] = $WIdx
                }
            }
        }

        Return $Tail
    }

    Hidden [Void]CarvePlainsBridge(
        [Int]$StartR,
        [Int]$StartC,
        [Int]$EndR,
        [Int]$EndC
    ) {
        [Int]$N           = $this.MapSize
        [MapTile[,]]$Grid = $this.World.Tiles
        [Int]$R           = [Math]::Clamp($StartR, 1, $N - 2)
        [Int]$C           = [Math]::Clamp($StartC, 1, $N - 2)
        [Int]$SafeEndR    = [Math]::Clamp($EndR, 1, $N - 2)
        [Int]$SafeEndC    = [Math]::Clamp($EndC, 1, $N - 2)

        While($R -NE $SafeEndR) {
            If($Grid[$R, $C].Biome -EQ [BiomeType]::Ocean) {
                $Grid[$R, $C].Biome         = [BiomeType]::Plains
                $Grid[$R, $C].BattleAllowed = $true
            }

            $R += ($SafeEndR -GT $R) ? 1 : -1
        }

        While($C -NE $SafeEndC) {
            If($Grid[$R, $C].Biome -EQ [BiomeType]::Ocean) {
                $Grid[$R, $C].Biome         = [BiomeType]::Plains
                $Grid[$R, $C].BattleAllowed = $true
            }

            $C += ($SafeEndC -GT $C) ? 1 : -1
        }

        If($Grid[$R, $C].Biome -EQ [BiomeType]::Ocean) {
            $Grid[$R, $C].Biome         = [BiomeType]::Plains
            $Grid[$R, $C].BattleAllowed = $true
        }
    }

    Hidden [Int]GetBiomeDifficultyOffset(
        [BiomeType]$Biome
    ) {
        Switch($Biome) {
            ([BiomeType]::Plains) {
                Return 0
            }

            { ($_ -EQ [BiomeType]::Forest) -OR ($_ -EQ [BiomeType]::Tundra) -OR ($_ -EQ [BiomeType]::Highlands) -OR ($_ -EQ [BiomeType]::Desert) } {
                Return 1
            }

            { ($_ -EQ [BiomeType]::Swamp) -OR ($_ -EQ [BiomeType]::HighTundra) -OR ($_ -EQ [BiomeType]::Badlands) -OR ($_ -EQ [BiomeType]::DarkForest) } {
                Return 2
            }

            Default {
                Return 0
            }
        }

        Return 0
    }

    Hidden [Void]StepRingsAndDifficulty() {
        [Int]$N              = $this.MapSize
        [MapTile[,]]$Grid    = $this.World.Tiles
        [Double[,]]$MGrid    = $this.MoistGrid
        [Int]$SpawnR         = $this.World.SpawnRow
        [Int]$SpawnC         = $this.World.SpawnColumn
        [Double]$MaxLandDist = 1.0

        For([Int]$R = 0; $R -LT $N; $R++) {
            [Double]$DrSq = [Double](($R - $SpawnR) * ($R - $SpawnR))

            For([Int]$C = 0; $C -LT $N; $C++) {
                If($Grid[$R, $C].Biome -NE [BiomeType]::Ocean) {
                    [Double]$Dc   = [Double]($C - $SpawnC)
                    [Double]$Dist = [Math]::Sqrt($DrSq + ($Dc * $Dc))

                    If($Dist -GT $MaxLandDist) {
                        $MaxLandDist = $Dist
                    }
                }
            }
        }

        For([Int]$R = 0; $R -LT $N; $R++) {
            [Double]$DrSq = [Double](($R - $SpawnR) * ($R - $SpawnR))

            For([Int]$C = 0; $C -LT $N; $C++) {
                [MapTile]$Tile   = $Grid[$R, $C]
                [Double]$Dc      = [Double]($C - $SpawnC)
                [Double]$Euclid  = [Math]::Sqrt($DrSq + ($Dc * $Dc))
                [Double]$Perturb = ($MGrid[$R, $C] - 0.5) * 0.08
                [Double]$NormD   = (($R -EQ $SpawnR) -AND ($C -EQ $SpawnC)) ? 0.0 : [Math]::Clamp(($Euclid / $MaxLandDist) + $Perturb, 0.0, 1.0)
                [Int]$Ring       = 4

                If($NormD -LT 0.16) {
                    $Ring = 0
                } Elseif($NormD -LT 0.36) {
                    $Ring = 1
                } Elseif($NormD -LT 0.58) {
                    $Ring = 2
                } Elseif($NormD -LT 0.80) {
                    $Ring = 3
                }

                $Tile.ConcentricRing = $Ring

                If($Tile.Biome -EQ [BiomeType]::Ocean) {
                    $Tile.BattleAllowed = $false
                    $Tile.EncounterRate = 0.0
                    $Tile.RegionCode    = 0
                    $Tile.MinSquadSize  = 1
                    $Tile.MaxSquadSize  = 1
                } Elseif($Ring -EQ 0) {
                    $Tile.BattleAllowed = $true
                    $Tile.RegionCode    = 0
                    $Tile.MinSquadSize  = 1
                    $Tile.MaxSquadSize  = 2
                    $Tile.EncounterRate = 0.12
                } Else {
                    [Int]$Offset        = $this.GetBiomeDifficultyOffset($Tile.Biome)
                    [Int]$Region        = [Math]::Clamp($Ring + $Offset, 0, 6)
                    $Tile.BattleAllowed = $true
                    $Tile.RegionCode    = $Region
                    $Tile.MinSquadSize  = [Math]::Clamp(1 + [Int][Math]::Floor($Region / 2), 1, 5)
                    $Tile.MaxSquadSize  = [Math]::Clamp(2 + $Region, 2, 6)
                    $Tile.EncounterRate = [Math]::Clamp(0.14 + ($Ring * 0.035) + ($Offset * 0.025), 0.12, 0.36)
                }
            }
        }

        $this.Phase      = [WorldGenPhase]::PoiPlacement
        $this.StatusText = 'Placing Towns, Caves, Dungeons, and Landmarks...'
        $this.Progress.SetValue(55)
    }

    Hidden [String]GetCompassDirection(
        [Int]$FromR,
        [Int]$FromC,
        [Int]$ToR,
        [Int]$ToC
    ) {
        [Int]$Dr = $ToR - $FromR
        [Int]$Dc = $ToC - $FromC

        If(($Dr -EQ 0) -AND ($Dc -EQ 0)) {
            Return 'Here'
        }

        [Double]$Angle = [Math]::Atan2(-$Dr, $Dc) * (180.0 / [Math]::PI)

        If(($Angle -GE -22.5) -AND ($Angle -LT 22.5)) {
            Return 'East'
        } Elseif(($Angle -GE 22.5) -AND ($Angle -LT 67.5)) {
            Return 'North-East'
        } Elseif(($Angle -GE 67.5) -AND ($Angle -LT 112.5)) {
            Return 'North'
        } Elseif(($Angle -GE 112.5) -AND ($Angle -LT 157.5)) {
            Return 'North-West'
        } Elseif(($Angle -GE -67.5) -AND ($Angle -LT -22.5)) {
            Return 'South-East'
        } Elseif(($Angle -GE -112.5) -AND ($Angle -LT -67.5)) {
            Return 'South'
        } Elseif(($Angle -GE -157.5) -AND ($Angle -LT -112.5)) {
            Return 'South-West'
        }

        Return 'West'
    }

    Hidden [String]PickPoiName(
        [String[]]$Pool,
        [Int]$Index
    ) {
        [String]$Base = $Pool[($Index % $Pool.Length)]
        [Int]$Tier    = [Int][Math]::Floor($Index / $Pool.Length)

        If($Tier -LE 0) {
            Return $Base
        }

        Return "$($Base) $($Tier + 1)"
    }

    Hidden [List[Int[]]]PlacePoiGroup(
        [List[Int[]]]$Candidates,
        [List[Int[]]]$PlacedCoords,
        [Int]$Count,
        [MapPoiType]$PoiType,
        [Int]$MinRing,
        [Int]$MaxRing,
        [BiomeType[]]$PreferredBiomes,
        [Int]$MinSpacing,
        [Boolean]$IsSafe,
        [String[]]$NamePool,
        [Int]$StartNameIdx
    ) {
        [MapTile[,]]$Grid         = $this.World.Tiles
        [List[Int[]]]$NewlyPlaced = [List[Int[]]]::new()

        [Hashtable[]]$Passes = @(
            @{ CheckBiome = ($PreferredBiomes.Length -GT 0); CheckRing = $true;  Spacing = $MinSpacing },
            @{ CheckBiome = $false;                          CheckRing = $true;  Spacing = $MinSpacing },
            @{ CheckBiome = $false;                          CheckRing = $true;  Spacing = [Math]::Max(2, [Int][Math]::Floor($MinSpacing / 2)) },
            @{ CheckBiome = $false;                          CheckRing = $false; Spacing = [Math]::Max(2, [Int][Math]::Floor($MinSpacing / 2)) },
            @{ CheckBiome = $false;                          CheckRing = $false; Spacing = 1 }
        )

        Foreach($Pass in $Passes) {
            If($NewlyPlaced.Count -GE $Count) {
                Break
            }

            [Boolean]$CheckBio  = [Boolean]$Pass['CheckBiome']
            [Boolean]$CheckRing = [Boolean]$Pass['CheckRing']
            [Int]$Spacing       = [Int]$Pass['Spacing']

            Foreach($Coord in $Candidates) {
                If($NewlyPlaced.Count -GE $Count) {
                    Break
                }

                [Int]$R        = $Coord[0]
                [Int]$C        = $Coord[1]
                [MapTile]$Tile = $Grid[$R, $C]

                If($Tile.PoiType -NE [MapPoiType]::None) {
                    Continue
                }

                If(($CheckRing -EQ $true) -AND (($Tile.ConcentricRing -LT $MinRing) -OR ($Tile.ConcentricRing -GT $MaxRing))) {
                    Continue
                }

                If($CheckBio -EQ $true) {
                    [Boolean]$BioOk = $false

                    Foreach($Pref in $PreferredBiomes) {
                        If($Tile.Biome -EQ $Pref) {
                            $BioOk = $true

                            Break
                        }
                    }

                    If($BioOk -EQ $false) {
                        Continue
                    }
                }

                [Boolean]$TooClose = $false

                Foreach($Existing in $PlacedCoords) {
                    [Int]$Dist = [Math]::Abs($R - $Existing[0]) + [Math]::Abs($C - $Existing[1])

                    If($Dist -LT $Spacing) {
                        $TooClose = $true

                        Break
                    }
                }

                If($TooClose -EQ $true) {
                    Continue
                }

                [Int]$NameIdx       = $StartNameIdx + $NewlyPlaced.Count
                [String]$PoiTitle   = $this.PickPoiName($NamePool, $NameIdx)
                $Tile.PoiType       = $PoiType
                $Tile.PoiName       = $PoiTitle
                $Tile.PoiInteracted = $false

                If($IsSafe -EQ $true) {
                    $Tile.BattleAllowed = $false
                    $Tile.EncounterRate = 0.0
                }

                Switch($PoiType) {
                    ([MapPoiType]::Town) {
                        $Tile.PoiDescription = "A peaceful Ring $($Tile.ConcentricRing) settlement offering shops, a pub, and an inn."

                        Break
                    }

                    ([MapPoiType]::Cave) {
                        $Tile.PoiDescription = "A subterranean cavern descending beneath the $($Tile.Biome) (Ring $($Tile.ConcentricRing))."

                        Break
                    }

                    ([MapPoiType]::Dungeon) {
                        $Tile.PoiDescription = "An ancient fortified ruin in the $($Tile.Biome) (Ring $($Tile.ConcentricRing))."

                        Break
                    }

                    ([MapPoiType]::Landmark) {
                        $Tile.PoiDescription = "An ancient Ring $($Tile.ConcentricRing) monument radiating restorative light."

                        Break
                    }
                }

                [Int[]]$Pair = @($R, $C)

                $PlacedCoords.Add($Pair)
                $NewlyPlaced.Add($Pair)
            }
        }

        Return $NewlyPlaced
    }

    Hidden [Void]StepPoiPlacement() {
        [Int]$N           = $this.MapSize
        [MapTile[,]]$Grid = $this.World.Tiles
        [Int]$SpawnR      = $this.World.SpawnRow
        [Int]$SpawnC      = $this.World.SpawnColumn

        [Int]$TownTarget     = 5
        [Int]$CaveTarget     = 7
        [Int]$DungeonTarget  = 5
        [Int]$LandmarkTarget = 6
        [Int]$MinSpacing     = 6

        Switch($this.SizePreset) {
            ([WorldMapSizePreset]::Small) {
                $TownTarget     = 3
                $CaveTarget     = 4
                $DungeonTarget  = 3
                $LandmarkTarget = 4
                $MinSpacing     = 4

                Break
            }

            ([WorldMapSizePreset]::Normal) {
                $TownTarget     = 5
                $CaveTarget     = 7
                $DungeonTarget  = 5
                $LandmarkTarget = 6
                $MinSpacing     = 6

                Break
            }

            ([WorldMapSizePreset]::Large) {
                $TownTarget     = 9
                $CaveTarget     = 14
                $DungeonTarget  = 10
                $LandmarkTarget = 12
                $MinSpacing     = 9

                Break
            }

            ([WorldMapSizePreset]::Colossal) {
                $TownTarget     = 22
                $CaveTarget     = 35
                $DungeonTarget  = 25
                $LandmarkTarget = 30
                $MinSpacing     = 14

                Break
            }
        }

        [List[Int[]]]$PlacedCoords = [List[Int[]]]::new()

        # GUARANTEED STARTER TOWN AT SPAWN (RING 0)
        [MapTile]$StarterTile       = $Grid[$SpawnR, $SpawnC]
        [String]$StarterTownName    = [WorldGenerator]::TownNames[0]
        $StarterTile.PoiType        = [MapPoiType]::Town
        $StarterTile.PoiName        = $StarterTownName
        $StarterTile.PoiDescription = 'Your quiet home village in Ring 0. Offers shops, a pub, and an inn.'
        $StarterTile.PoiInteracted  = $false
        $StarterTile.BattleAllowed  = $false
        $StarterTile.EncounterRate  = 0.0

        [Int[]]$StarterCoord = @($SpawnR, $SpawnC)
        $PlacedCoords.Add($StarterCoord)
        $this.TownCoords.Add($StarterCoord)

        # COLLECT AND SHUFFLE ALL OTHER NON-OCEAN CANDIDATES
        [List[Int[]]]$Candidates = [List[Int[]]]::new()

        For([Int]$R = 1; $R -LT ($N - 1); $R++) {
            For([Int]$C = 1; $C -LT ($N - 1); $C++) {
                If(($R -EQ $SpawnR) -AND ($C -EQ $SpawnC)) {
                    Continue
                }

                If($Grid[$R, $C].Biome -NE [BiomeType]::Ocean) {
                    $Candidates.Add(@($R, $C))
                }
            }
        }

        For([Int]$I = $Candidates.Count - 1; $I -GT 0; $I--) {
            [Int]$J          = $this.Rng.Next(0, $I + 1)
            [Int[]]$Temp     = $Candidates[$I]
            $Candidates[$I]  = $Candidates[$J]
            $Candidates[$J]  = $Temp
        }

        # PLACE REMAINING TOWNS IN RINGS 1..3
        [List[Int[]]]$ExtraTowns = $this.PlacePoiGroup(
            $Candidates,
            $PlacedCoords,
            [Math]::Max(0, $TownTarget - 1),
            [MapPoiType]::Town,
            1,
            3,
            [BiomeType[]]@([BiomeType]::Plains, [BiomeType]::Forest, [BiomeType]::Highlands),
            $MinSpacing,
            $true,
            [WorldGenerator]::TownNames,
            1
        )

        Foreach($Tc in $ExtraTowns) {
            $this.TownCoords.Add($Tc)
        }

        # PLACE CAVES IN RINGS 1..3
        [List[Int[]]]$Caves = $this.PlacePoiGroup(
            $Candidates,
            $PlacedCoords,
            $CaveTarget,
            [MapPoiType]::Cave,
            1,
            3,
            [BiomeType[]]@([BiomeType]::Highlands, [BiomeType]::Badlands, [BiomeType]::HighTundra, [BiomeType]::Forest),
            $MinSpacing,
            $false,
            [WorldGenerator]::CaveNames,
            0
        )

        # PLACE DUNGEONS IN RINGS 2..4
        [List[Int[]]]$Dungeons = $this.PlacePoiGroup(
            $Candidates,
            $PlacedCoords,
            $DungeonTarget,
            [MapPoiType]::Dungeon,
            2,
            4,
            [BiomeType[]]@([BiomeType]::DarkForest, [BiomeType]::Swamp, [BiomeType]::Badlands, [BiomeType]::HighTundra, [BiomeType]::Desert),
            $MinSpacing,
            $false,
            [WorldGenerator]::DungeonNames,
            0
        )

        # PLACE LANDMARKS ACROSS RINGS 0..4
        [List[Int[]]]$Landmarks = $this.PlacePoiGroup(
            $Candidates,
            $PlacedCoords,
            $LandmarkTarget,
            [MapPoiType]::Landmark,
            0,
            4,
            [BiomeType[]]@(),
            $MinSpacing,
            $true,
            [WorldGenerator]::LandmarkNames,
            0
        )

        # QUEUE SUB-MAP TARGETS AND POPULATE PUB RUMORS
        $this.World.PubRumors.Clear()

        Foreach($Coord in $Caves) {
            [Int]$R        = $Coord[0]
            [Int]$C        = $Coord[1]
            [MapTile]$Tile = $Grid[$R, $C]
            [String]$Dir   = $this.GetCompassDirection($SpawnR, $SpawnC, $R, $C)

            $this.SubMapTargets.Add(@{
                Row        = $R
                Column     = $C
                PoiType    = [MapPoiType]::Cave
                PoiName    = $Tile.PoiName
                Ring       = $Tile.ConcentricRing
                RegionCode = $Tile.RegionCode
                Prefix     = "cave_$($R)_$($C)"
            })
            $this.World.PubRumors.Add("Miners spoke of $($Tile.PoiName) (Cave, Ring $($Tile.ConcentricRing)) at ($($R), $($C)) - $($Dir) of $($StarterTownName).")
        }

        Foreach($Coord in $Dungeons) {
            [Int]$R        = $Coord[0]
            [Int]$C        = $Coord[1]
            [MapTile]$Tile = $Grid[$R, $C]
            [String]$Dir   = $this.GetCompassDirection($SpawnR, $SpawnC, $R, $C)

            $this.SubMapTargets.Add(@{
                Row        = $R
                Column     = $C
                PoiType    = [MapPoiType]::Dungeon
                PoiName    = $Tile.PoiName
                Ring       = $Tile.ConcentricRing
                RegionCode = $Tile.RegionCode
                Prefix     = "dungeon_$($R)_$($C)"
            })
            $this.World.PubRumors.Add("Scouts spotted $($Tile.PoiName) (Dungeon, Ring $($Tile.ConcentricRing)) at ($($R), $($C)) - $($Dir) of $($StarterTownName).")
        }

        Foreach($Coord in $Landmarks) {
            [Int]$R        = $Coord[0]
            [Int]$C        = $Coord[1]
            [MapTile]$Tile = $Grid[$R, $C]
            [String]$Dir   = $this.GetCompassDirection($SpawnR, $SpawnC, $R, $C)

            $this.World.PubRumors.Add("A bard sang of $($Tile.PoiName) (Landmark, Ring $($Tile.ConcentricRing)) at ($($R), $($C)) - $($Dir) of $($StarterTownName).")
        }

        $this.Phase      = [WorldGenPhase]::RoadNetwork
        $this.StatusText = 'Connecting Towns with A* road network...'
        $this.Progress.SetValue(65)
    }

    Hidden [Void]HeapPush(
        [List[Int]]$HeapNodes,
        [List[Int]]$HeapScores,
        [Int]$Node,
        [Int]$Score
    ) {
        $HeapNodes.Add($Node)
        $HeapScores.Add($Score)

        [Int]$Idx = $HeapNodes.Count - 1

        While($Idx -GT 0) {
            [Int]$ParentIdx = [Int][Math]::Floor(($Idx - 1) / 2)

            If($HeapScores[$Idx] -GE $HeapScores[$ParentIdx]) {
                Break
            }

            [Int]$TmpNode           = $HeapNodes[$Idx]
            [Int]$TmpScore          = $HeapScores[$Idx]
            $HeapNodes[$Idx]        = $HeapNodes[$ParentIdx]
            $HeapScores[$Idx]       = $HeapScores[$ParentIdx]
            $HeapNodes[$ParentIdx]  = $TmpNode
            $HeapScores[$ParentIdx] = $TmpScore
            $Idx                    = $ParentIdx
        }
    }

    Hidden [Int]HeapPop(
        [List[Int]]$HeapNodes,
        [List[Int]]$HeapScores
    ) {
        [Int]$Top       = $HeapNodes[0]
        [Int]$LastIndex = $HeapNodes.Count - 1
        $HeapNodes[0]   = $HeapNodes[$LastIndex]
        $HeapScores[0]  = $HeapScores[$LastIndex]

        $HeapNodes.RemoveAt($LastIndex)
        $HeapScores.RemoveAt($LastIndex)

        [Int]$Count = $HeapNodes.Count
        [Int]$Idx   = 0

        While($true) {
            [Int]$Left     = (2 * $Idx) + 1
            [Int]$Right    = $Left + 1
            [Int]$Smallest = $Idx

            If(($Left -LT $Count) -AND ($HeapScores[$Left] -LT $HeapScores[$Smallest])) {
                $Smallest = $Left
            }

            If(($Right -LT $Count) -AND ($HeapScores[$Right] -LT $HeapScores[$Smallest])) {
                $Smallest = $Right
            }

            If($Smallest -EQ $Idx) {
                Break
            }

            [Int]$TmpNode          = $HeapNodes[$Idx]
            [Int]$TmpScore         = $HeapScores[$Idx]
            $HeapNodes[$Idx]       = $HeapNodes[$Smallest]
            $HeapScores[$Idx]      = $HeapScores[$Smallest]
            $HeapNodes[$Smallest]  = $TmpNode
            $HeapScores[$Smallest] = $TmpScore
            $Idx                   = $Smallest
        }

        Return $Top
    }

    Hidden [Void]CarveAStarRoad(
        [Int]$StartR,
        [Int]$StartC,
        [Int]$GoalR,
        [Int]$GoalC,
        [Int[]]$GScore,
        [Int[]]$Parent,
        [Int[]]$OpenStamp,
        [Int[]]$ClosedStamp,
        [Int]$SearchId
    ) {
        [Int]$N            = $this.MapSize
        [MapTile[,]]$Grid  = $this.World.Tiles
        [Int]$StartIdx     = ($StartR * $N) + $StartC
        [Int]$GoalIdx      = ($GoalR * $N) + $GoalC
        [List[Int]]$HNodes = [List[Int]]::new()
        [List[Int]]$HF     = [List[Int]]::new()

        $OpenStamp[$StartIdx] = $SearchId
        $GScore[$StartIdx]    = 0
        $Parent[$StartIdx]    = -1

        [Int]$StartH = 2 * ([Math]::Abs($StartR - $GoalR) + [Math]::Abs($StartC - $GoalC))
        $this.HeapPush($HNodes, $HF, $StartIdx, $StartH)

        [Boolean]$Found = $false
        [Int[]]$Dr      = @(-1, 1, 0, 0)
        [Int[]]$Dc      = @(0, 0, 1, -1)

        While($HNodes.Count -GT 0) {
            [Int]$Curr = $this.HeapPop($HNodes, $HF)

            If($ClosedStamp[$Curr] -EQ $SearchId) {
                Continue
            }

            $ClosedStamp[$Curr] = $SearchId

            If($Curr -EQ $GoalIdx) {
                $Found = $true

                Break
            }

            [Int]$R     = [Int][Math]::Floor($Curr / $N)
            [Int]$C     = $Curr % $N
            [Int]$BaseG = $GScore[$Curr]

            For([Int]$D = 0; $D -LT 4; $D++) {
                [Int]$Nr = $R + $Dr[$D]
                [Int]$Nc = $C + $Dc[$D]

                If(($Nr -LT 0) -OR ($Nr -GE $N) -OR ($Nc -LT 0) -OR ($Nc -GE $N)) {
                    Continue
                }

                [MapTile]$NextTile = $Grid[$Nr, $Nc]

                If($NextTile.Biome -EQ [BiomeType]::Ocean) {
                    Continue
                }

                [Int]$NIdx = ($Nr * $N) + $Nc

                If($ClosedStamp[$NIdx] -EQ $SearchId) {
                    Continue
                }

                [Int]$StepCost   = ($NextTile.RoadMask -NE 0) ? 2 : 3
                [Int]$TentativeG = $BaseG + $StepCost

                If(($OpenStamp[$NIdx] -NE $SearchId) -OR ($TentativeG -LT $GScore[$NIdx])) {
                    $OpenStamp[$NIdx] = $SearchId
                    $GScore[$NIdx]    = $TentativeG
                    $Parent[$NIdx]    = $Curr

                    [Int]$H = 2 * ([Math]::Abs($Nr - $GoalR) + [Math]::Abs($Nc - $GoalC))
                    $this.HeapPush($HNodes, $HF, $NIdx, ($TentativeG + $H))
                }
            }
        }

        If($Found -EQ $false) {
            Return
        }

        [Int]$StepIdx = $GoalIdx

        While(($StepIdx -GE 0) -AND ($Parent[$StepIdx] -GE 0)) {
            [Int]$PrevIdx = $Parent[$StepIdx]
            [Int]$R2      = [Int][Math]::Floor($StepIdx / $N)
            [Int]$C2      = $StepIdx % $N
            [Int]$R1      = [Int][Math]::Floor($PrevIdx / $N)
            [Int]$C1      = $PrevIdx % $N
            [MapTile]$T1  = $Grid[$R1, $C1]
            [MapTile]$T2  = $Grid[$R2, $C2]

            If($R2 -EQ ($R1 - 1)) {
                $T1.RoadMask = $T1.RoadMask -BOR [MapTile]::RoadNorth
                $T2.RoadMask = $T2.RoadMask -BOR [MapTile]::RoadSouth
            } Elseif($R2 -EQ ($R1 + 1)) {
                $T1.RoadMask = $T1.RoadMask -BOR [MapTile]::RoadSouth
                $T2.RoadMask = $T2.RoadMask -BOR [MapTile]::RoadNorth
            } Elseif($C2 -EQ ($C1 + 1)) {
                $T1.RoadMask = $T1.RoadMask -BOR [MapTile]::RoadEast
                $T2.RoadMask = $T2.RoadMask -BOR [MapTile]::RoadWest
            } Elseif($C2 -EQ ($C1 - 1)) {
                $T1.RoadMask = $T1.RoadMask -BOR [MapTile]::RoadWest
                $T2.RoadMask = $T2.RoadMask -BOR [MapTile]::RoadEast
            }

            $StepIdx = $PrevIdx
        }
    }

    Hidden [Void]StepRoadNetwork() {
        [Int]$TownCount = $this.TownCoords.Count

        If($TownCount -GT 1) {
            [Int]$N             = $this.MapSize
            [Int]$TotalCells    = $N * $N
            [Int[]]$GScore      = [Int[]]::new($TotalCells)
            [Int[]]$Parent      = [Int[]]::new($TotalCells)
            [Int[]]$OpenStamp   = [Int[]]::new($TotalCells)
            [Int[]]$ClosedStamp = [Int[]]::new($TotalCells)
            [Boolean[]]$InTree  = [Boolean[]]::new($TownCount)
            [Int]$SearchId      = 1

            $InTree[0] = $true

            # PRIM'S MST CONNECTING EACH TOWN TO ITS NEAREST TREE NEIGHBOR
            For([Int]$Edge = 1; $Edge -LT $TownCount; $Edge++) {
                [Int]$BestU    = -1
                [Int]$BestV    = -1
                [Int]$BestDist = [Int]::MaxValue

                For([Int]$U = 0; $U -LT $TownCount; $U++) {
                    If($InTree[$U] -EQ $false) {
                        Continue
                    }

                    [Int[]]$CoordU = $this.TownCoords[$U]

                    For([Int]$V = 0; $V -LT $TownCount; $V++) {
                        If($InTree[$V] -EQ $true) {
                            Continue
                        }

                        [Int[]]$CoordV = $this.TownCoords[$V]
                        [Int]$Dist     = [Math]::Abs($CoordU[0] - $CoordV[0]) + [Math]::Abs($CoordU[1] - $CoordV[1])

                        If($Dist -LT $BestDist) {
                            $BestDist = $Dist
                            $BestU    = $U
                            $BestV    = $V
                        }
                    }
                }

                If(($BestU -GE 0) -AND ($BestV -GE 0)) {
                    $InTree[$BestV] = $true
                    [Int[]]$A       = $this.TownCoords[$BestU]
                    [Int[]]$B       = $this.TownCoords[$BestV]

                    $this.CarveAStarRoad($A[0], $A[1], $B[0], $B[1], $GScore, $Parent, $OpenStamp, $ClosedStamp, $SearchId)
                    $SearchId++
                }
            }

            # HALVE ENCOUNTER RATE ON ALL ROAD TILES IN A SINGLE PASS
            [MapTile[,]]$Grid = $this.World.Tiles

            For([Int]$R = 0; $R -LT $N; $R++) {
                For([Int]$C = 0; $C -LT $N; $C++) {
                    [MapTile]$Tile = $Grid[$R, $C]

                    If(($Tile.RoadMask -NE 0) -AND ($Tile.BattleAllowed -EQ $true)) {
                        $Tile.EncounterRate = $Tile.EncounterRate * 0.5
                    }
                }
            }
        }

        $this.Phase      = [WorldGenPhase]::SubMapGeneration
        $this.StatusText = 'Generating Cave and Dungeon interiors...'
        $this.Progress.SetValue(75)
    }

    Hidden [Boolean[,]]GenerateCaveLayout() {
        [Int]$Size            = 12
        [Boolean[,]]$Passable = [Boolean[,]]::new($Size, $Size)

        For([Int]$R = 1; $R -LT ($Size - 1); $R++) {
            For([Int]$C = 1; $C -LT ($Size - 1); $C++) {
                If($this.Rng.Next(0, 100) -LT 58) {
                    $Passable[$R, $C] = $true
                }
            }
        }

        $Passable[5, 5] = $true
        $Passable[5, 6] = $true
        $Passable[6, 5] = $true
        $Passable[6, 6] = $true

        # CELLULAR AUTOMATA SMOOTHING (2 PASSES)
        For([Int]$Pass = 0; $Pass -LT 2; $Pass++) {
            [Boolean[,]]$NextGrid = [Boolean[,]]::new($Size, $Size)

            For([Int]$R = 1; $R -LT ($Size - 1); $R++) {
                For([Int]$C = 1; $C -LT ($Size - 1); $C++) {
                    [Int]$OpenNeighbors = 0

                    For([Int]$Dr = -1; $Dr -LE 1; $Dr++) {
                        For([Int]$Dc = -1; $Dc -LE 1; $Dc++) {
                            If(($Dr -EQ 0) -AND ($Dc -EQ 0)) {
                                Continue
                            }

                            If($Passable[($R + $Dr), ($C + $Dc)] -EQ $true) {
                                $OpenNeighbors++
                            }
                        }
                    }

                    If($Passable[$R, $C] -EQ $true) {
                        $NextGrid[$R, $C] = ($OpenNeighbors -GE 3)
                    } Else {
                        $NextGrid[$R, $C] = ($OpenNeighbors -GE 5)
                    }
                }
            }

            $Passable = $NextGrid
        }

        # ENSURE HEALTHY CAVERN VOLUME VIA SHORT RANDOM WALK IF SPARSE
        [Int]$OpenCount = 0

        For([Int]$R = 0; $R -LT $Size; $R++) {
            For([Int]$C = 0; $C -LT $Size; $C++) {
                If($Passable[$R, $C] -EQ $true) {
                    $OpenCount++
                }
            }
        }

        If($OpenCount -LT 40) {
            [Int]$Wr   = 5
            [Int]$Wc   = 5
            [Int[]]$Dr = @(-1, 1, 0, 0)
            [Int[]]$Dc = @(0, 0, 1, -1)

            For([Int]$Step = 0; $Step -LT 60; $Step++) {
                $Passable[$Wr, $Wc] = $true
                [Int]$Dir           = $this.Rng.Next(0, 4)
                $Wr                 = [Math]::Clamp($Wr + $Dr[$Dir], 1, $Size - 2)
                $Wc                 = [Math]::Clamp($Wc + $Dc[$Dir], 1, $Size - 2)
            }
        }

        $this.EnsureSubMapConnected($Passable, $Size)

        Return $Passable
    }

    Hidden [Boolean[,]]GenerateDungeonLayout() {
        [Int]$Size            = 12
        [Boolean[,]]$Passable = [Boolean[,]]::new($Size, $Size)
        [List[Int[]]]$Centers = [List[Int[]]]::new()

        [Int[][]]$Slots = @(
            @(1, 1),
            @(1, 6),
            @(6, 1),
            @(6, 6)
        )

        Foreach($Slot in $Slots) {
            [Int]$RoomH = $this.Rng.Next(3, 5)
            [Int]$RoomW = $this.Rng.Next(3, 5)
            [Int]$TopR  = [Math]::Clamp($Slot[0] + $this.Rng.Next(0, 2), 1, $Size - $RoomH - 1)
            [Int]$LeftC = [Math]::Clamp($Slot[1] + $this.Rng.Next(0, 2), 1, $Size - $RoomW - 1)

            For([Int]$R = $TopR; $R -LT ($TopR + $RoomH); $R++) {
                For([Int]$C = $LeftC; $C -LT ($LeftC + $RoomW); $C++) {
                    $Passable[$R, $C] = $true
                }
            }

            [Int]$CenterR = $TopR + [Int][Math]::Floor($RoomH / 2)
            [Int]$CenterC = $LeftC + [Int][Math]::Floor($RoomW / 2)

            $Centers.Add(@($CenterR, $CenterC))
        }

        # CONNECT ROOM CENTERS WITH ORTHOGONAL CORRIDORS
        For([Int]$I = 0; $I -LT ($Centers.Count - 1); $I++) {
            [Int]$R1 = $Centers[$I][0]
            [Int]$C1 = $Centers[$I][1]
            [Int]$R2 = $Centers[$I + 1][0]
            [Int]$C2 = $Centers[$I + 1][1]

            If($this.Rng.Next(0, 2) -EQ 0) {
                While($C1 -NE $C2) {
                    $Passable[$R1, $C1] = $true
                    $C1 += ($C2 -GT $C1) ? 1 : -1
                }

                While($R1 -NE $R2) {
                    $Passable[$R1, $C1] = $true
                    $R1 += ($R2 -GT $R1) ? 1 : -1
                }
            } Else {
                While($R1 -NE $R2) {
                    $Passable[$R1, $C1] = $true
                    $R1 += ($R2 -GT $R1) ? 1 : -1
                }

                While($C1 -NE $C2) {
                    $Passable[$R1, $C1] = $true
                    $C1 += ($C2 -GT $C1) ? 1 : -1
                }
            }

            $Passable[$R2, $C2] = $true
        }

        $this.EnsureSubMapConnected($Passable, $Size)

        Return $Passable
    }

    Hidden [Void]EnsureSubMapConnected(
        [Boolean[,]]$Passable,
        [Int]$Size
    ) {
        [List[Int[]]]$PassList = [List[Int[]]]::new()

        For([Int]$R = 0; $R -LT $Size; $R++) {
            For([Int]$C = 0; $C -LT $Size; $C++) {
                If($Passable[$R, $C] -EQ $true) {
                    $PassList.Add(@($R, $C))
                }
            }
        }

        If($PassList.Count -EQ 0) {
            $Passable[5, 5] = $true
            $Passable[5, 6] = $true
            $Passable[6, 5] = $true
            $Passable[6, 6] = $true

            Return
        }

        [Int[]]$SeedCell     = $PassList[0]
        [Boolean[,]]$Visited = [Boolean[,]]::new($Size, $Size)
        [Queue[Int[]]]$Q     = [Queue[Int[]]]::new()
        [Int[]]$Dr           = @(-1, 1, 0, 0)
        [Int[]]$Dc           = @(0, 0, 1, -1)

        $Visited[$SeedCell[0], $SeedCell[1]] = $true
        $Q.Enqueue($SeedCell)

        While($Q.Count -GT 0) {
            [Int[]]$Curr = $Q.Dequeue()

            For([Int]$D = 0; $D -LT 4; $D++) {
                [Int]$Nr = $Curr[0] + $Dr[$D]
                [Int]$Nc = $Curr[1] + $Dc[$D]

                If(($Nr -GE 0) -AND ($Nr -LT $Size) -AND ($Nc -GE 0) -AND ($Nc -LT $Size)) {
                    If(($Visited[$Nr, $Nc] -EQ $false) -AND ($Passable[$Nr, $Nc] -EQ $true)) {
                        $Visited[$Nr, $Nc] = $true
                        $Q.Enqueue(@($Nr, $Nc))
                    }
                }
            }
        }

        # CARVE CORRIDOR FROM ANY UNREACHABLE CELL TO SEED CELL
        Foreach($Cell in $PassList) {
            If($Visited[$Cell[0], $Cell[1]] -EQ $true) {
                Continue
            }

            [Int]$R = $Cell[0]
            [Int]$C = $Cell[1]

            While($R -NE $SeedCell[0]) {
                $Passable[$R, $C] = $true
                $Visited[$R, $C]  = $true
                $R               += ($SeedCell[0] -GT $R) ? 1 : -1
            }

            While($C -NE $SeedCell[1]) {
                $Passable[$R, $C] = $true
                $Visited[$R, $C]  = $true
                $C               += ($SeedCell[1] -GT $C) ? 1 : -1
            }
        }
    }

    Hidden [Int[]]FindFarthestPassablePair(
        [Boolean[,]]$Passable,
        [Int]$Size
    ) {
        [Int]$StartR = 5
        [Int]$StartC = 5

        For([Int]$R = 0; $R -LT $Size; $R++) {
            [Boolean]$Found = $false

            For([Int]$C = 0; $C -LT $Size; $C++) {
                If($Passable[$R, $C] -EQ $true) {
                    $StartR = $R
                    $StartC = $C
                    $Found  = $true

                    Break
                }
            }

            If($Found -EQ $true) {
                Break
            }
        }

        [Int[]]$EndA = $this.BfsFarthestCell($Passable, $Size, $StartR, $StartC)
        [Int[]]$EndB = $this.BfsFarthestCell($Passable, $Size, $EndA[0], $EndA[1])

        Return @($EndA[0], $EndA[1], $EndB[0], $EndB[1])
    }

    Hidden [Int[]]BfsFarthestCell(
        [Boolean[,]]$Passable,
        [Int]$Size,
        [Int]$StartR,
        [Int]$StartC
    ) {
        [Boolean[,]]$Visited = [Boolean[,]]::new($Size, $Size)
        [Queue[Int[]]]$Q     = [Queue[Int[]]]::new()
        [Int[]]$Farthest     = @($StartR, $StartC)
        [Int[]]$Dr           = @(-1, 1, 0, 0)
        [Int[]]$Dc           = @(0, 0, 1, -1)

        $Visited[$StartR, $StartC] = $true
        $Q.Enqueue(@($StartR, $StartC))

        While($Q.Count -GT 0) {
            [Int[]]$Curr = $Q.Dequeue()
            $Farthest    = $Curr

            For([Int]$D = 0; $D -LT 4; $D++) {
                [Int]$Nr = $Curr[0] + $Dr[$D]
                [Int]$Nc = $Curr[1] + $Dc[$D]

                If(($Nr -GE 0) -AND ($Nr -LT $Size) -AND ($Nc -GE 0) -AND ($Nc -LT $Size)) {
                    If(($Visited[$Nr, $Nc] -EQ $false) -AND ($Passable[$Nr, $Nc] -EQ $true)) {
                        $Visited[$Nr, $Nc] = $true
                        $Q.Enqueue(@($Nr, $Nc))
                    }
                }
            }
        }

        Return $Farthest
    }

    Hidden [Void]GeneratePoiSubMaps(
        [Hashtable]$Target
    ) {
        [Int]$WorldRow         = [Int]$Target['Row']
        [Int]$WorldCol         = [Int]$Target['Column']
        [MapPoiType]$PoiType   = [MapPoiType]$Target['PoiType']
        [String]$PoiName       = [String]$Target['PoiName']
        [Int]$PoiRing          = [Int]$Target['Ring']
        [Int]$BaseRegionCode   = [Int]$Target['RegionCode']
        [String]$Prefix        = [String]$Target['Prefix']
        [Boolean]$IsCave       = ($PoiType -EQ [MapPoiType]::Cave)
        [BiomeType]$FloorBiome = $IsCave ? [BiomeType]::CaveInterior : [BiomeType]::DungeonInterior
        [Int]$TotalFloors      = 3

        Switch($PoiRing) {
            0 {
                $TotalFloors = $this.Rng.Next(3, 5)

                Break
            }

            1 {
                $TotalFloors = $this.Rng.Next(3, 5)

                Break
            }

            2 {
                $TotalFloors = $this.Rng.Next(5, 7)

                Break
            }

            3 {
                $TotalFloors = $this.Rng.Next(7, 9)

                Break
            }

            Default {
                $TotalFloors = $this.Rng.Next(8, 10)

                Break
            }
        }

        [Int]$SubSize               = 12
        [List[WorldMap]]$FloorMaps  = [List[WorldMap]]::new()
        [List[Int[]]]$FloorUpCoords = [List[Int[]]]::new()
        [List[Int[]]]$FloorDnCoords = [List[Int[]]]::new()

        For([Int]$Floor = 1; $Floor -LE $TotalFloors; $Floor++) {
            [Boolean[,]]$Layout = $IsCave ? $this.GenerateCaveLayout() : $this.GenerateDungeonLayout()
            [Int[]]$Endpoints   = $this.FindFarthestPassablePair($Layout, $SubSize)
            [Int]$UpR           = $Endpoints[0]
            [Int]$UpC           = $Endpoints[1]
            [Int]$FarR          = $Endpoints[2]
            [Int]$FarC          = $Endpoints[3]
            [String]$MapId      = "$($Prefix)_f$($Floor)"
            [WorldMap]$FMap     = [WorldMap]::new($MapId, "$($PoiName) (Floor $($Floor)/$($TotalFloors))", $SubSize, $SubSize)

            $FMap.IsSubMap       = $true
            $FMap.ThemeBiome     = $FloorBiome
            $FMap.FloorIndex     = $Floor
            $FMap.TotalFloors    = $TotalFloors
            $FMap.ConcentricRing = $PoiRing
            $FMap.SpawnRow       = $UpR
            $FMap.SpawnColumn    = $UpC

            [Int]$FloorRegion   = [Math]::Clamp($BaseRegionCode + [Int][Math]::Floor($Floor / 2), 0, 6)
            [Int]$FloorMinSquad = [Math]::Clamp(1 + [Int][Math]::Floor($FloorRegion / 2), 1, 5)
            [Int]$FloorMaxSquad = [Math]::Clamp(2 + $FloorRegion, 2, 6)
            [Double]$FloorEnc   = [Math]::Clamp(0.18 + ($Floor * 0.025), 0.18, 0.40)

            For([Int]$R = 0; $R -LT $SubSize; $R++) {
                For([Int]$C = 0; $C -LT $SubSize; $C++) {
                    [MapTile]$Tile       = [MapTile]::new()
                    $Tile.Biome          = $FloorBiome
                    $Tile.ConcentricRing = $PoiRing
                    $Tile.RegionCode     = $FloorRegion
                    $Tile.MinSquadSize   = $FloorMinSquad
                    $Tile.MaxSquadSize   = $FloorMaxSquad

                    If($Layout[$R, $C] -EQ $true) {
                        $Tile.BattleAllowed = $true
                        $Tile.EncounterRate = $FloorEnc

                        [Boolean]$EN = (($R -GT 0) -AND ($Layout[($R - 1), $C] -EQ $true))
                        [Boolean]$ES = (($R -LT ($SubSize - 1)) -AND ($Layout[($R + 1), $C] -EQ $true))
                        [Boolean]$EE = (($C -LT ($SubSize - 1)) -AND ($Layout[$R, ($C + 1)] -EQ $true))
                        [Boolean]$EW = (($C -GT 0) -AND ($Layout[$R, ($C - 1)] -EQ $true))

                        $Tile.Exits = [Boolean[]]@($EN, $ES, $EE, $EW)
                    } Else {
                        $Tile.BattleAllowed = $false
                        $Tile.EncounterRate = 0.0
                        $Tile.Exits         = [Boolean[]]@($false, $false, $false, $false)
                    }

                    $FMap.Tiles[$R, $C] = $Tile
                }
            }

            $FloorMaps.Add($FMap)
            $FloorUpCoords.Add(@($UpR, $UpC))
            $FloorDnCoords.Add(@($FarR, $FarC))
            $this.World.SubMaps[$MapId] = $FMap
        }

        # WIRE WORLD ENTRANCE TILE TO FLOOR 1 STAIRS UP
        [MapTile]$WorldPoiTile          = $this.World.Tiles[$WorldRow, $WorldCol]
        $WorldPoiTile.WarpTargetMapId   = $FloorMaps[0].MapId
        $WorldPoiTile.WarpTargetRow     = $FloorUpCoords[0][0]
        $WorldPoiTile.WarpTargetColumn  = $FloorUpCoords[0][1]

        # WIRE TWO-WAY STAIRS BETWEEN FLOORS AND ESCAPE ROPE ON BOTTOM FLOOR
        For([Int]$Idx = 0; $Idx -LT $TotalFloors; $Idx++) {
            [Int]$FloorNum   = $Idx + 1
            [WorldMap]$FMap  = $FloorMaps[$Idx]
            [Int[]]$UpPt     = $FloorUpCoords[$Idx]
            [Int[]]$DnPt     = $FloorDnCoords[$Idx]
            [MapTile]$UpTile = $FMap.Tiles[$UpPt[0], $UpPt[1]]
            [MapTile]$DnTile = $FMap.Tiles[$DnPt[0], $DnPt[1]]

            $UpTile.PoiType       = [MapPoiType]::StairsUp
            $UpTile.BattleAllowed = $false
            $UpTile.EncounterRate = 0.0

            If($FloorNum -EQ 1) {
                $UpTile.PoiName          = 'Exit to Surface'
                $UpTile.PoiDescription   = "Ascending stairs returning to $($PoiName) on the overworld."
                $UpTile.WarpTargetMapId  = 'world'
                $UpTile.WarpTargetRow    = $WorldRow
                $UpTile.WarpTargetColumn = $WorldCol
            } Else {
                [Int[]]$PrevDn           = $FloorDnCoords[$Idx - 1]
                $UpTile.PoiName          = "Stairs Up (Floor $($FloorNum - 1))"
                $UpTile.PoiDescription   = "Ascending stairs leading back up to Floor $($FloorNum - 1)."
                $UpTile.WarpTargetMapId  = $FloorMaps[$Idx - 1].MapId
                $UpTile.WarpTargetRow    = $PrevDn[0]
                $UpTile.WarpTargetColumn = $PrevDn[1]
            }

            $DnTile.BattleAllowed = $false
            $DnTile.EncounterRate = 0.0

            If($FloorNum -LT $TotalFloors) {
                [Int[]]$NextUp           = $FloorUpCoords[$Idx + 1]
                $DnTile.PoiType          = [MapPoiType]::StairsDown
                $DnTile.PoiName          = "Stairs Down (Floor $($FloorNum + 1))"
                $DnTile.PoiDescription   = "Descending stairs leading deeper to Floor $($FloorNum + 1)."
                $DnTile.WarpTargetMapId  = $FloorMaps[$Idx + 1].MapId
                $DnTile.WarpTargetRow    = $NextUp[0]
                $DnTile.WarpTargetColumn = $NextUp[1]
            } Else {
                $DnTile.PoiType          = [MapPoiType]::EscapeRope
                $DnTile.PoiName          = 'Escape Rope'
                $DnTile.PoiDescription   = "A braided escape rope leading directly back to the overworld above $($PoiName)."
                $DnTile.WarpTargetMapId  = 'world'
                $DnTile.WarpTargetRow    = $WorldRow
                $DnTile.WarpTargetColumn = $WorldCol
            }
        }
    }

    Hidden [Boolean]StepSubMapGeneration() {
        [Int]$TotalTargets = $this.SubMapTargets.Count

        If($TotalTargets -EQ 0) {
            $this.Phase      = [WorldGenPhase]::Complete
            $this.StatusText = 'World generation complete!'
            $this.Progress.SetValue(100)

            Return $false
        }

        [Int]$EndCursor = [Math]::Min($TotalTargets, $this.SubMapCursor + 4)

        For([Int]$Idx = $this.SubMapCursor; $Idx -LT $EndCursor; $Idx++) {
            $this.GeneratePoiSubMaps($this.SubMapTargets[$Idx])
        }

        $this.SubMapCursor = $EndCursor

        If($this.SubMapCursor -GE $TotalTargets) {
            $this.Phase      = [WorldGenPhase]::Complete
            $this.StatusText = 'World generation complete!'
            $this.Progress.SetValue(100)

            Return $false
        }

        [Int]$Pct        = 75 + [Int][Math]::Floor((24.0 * $this.SubMapCursor) / [Double]$TotalTargets)
        $this.StatusText = "Generating sub-maps ($($this.SubMapCursor)/$($TotalTargets))..."
        $this.Progress.SetValue($Pct)

        Return $true
    }
}
