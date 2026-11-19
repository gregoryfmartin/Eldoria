using namespace System
using namespace System.Collections
using namespace System.Collections.Generic
using namespace System.IO

Set-StrictMode -Version Latest





###############################################################################
#
# SCENE IMAGE CATALOG
#
# LOADS AND CACHES 48X18 BIOME AND INTERIOR SCENE IMAGES FROM JSON, COMPOSITES
# PERSPECTIVE ROAD OVERLAYS AND GRAPHICAL POI HINTS, AND RETURNS DYNAMICALLY
# POSITIONED SCENE IMAGE INSTANCES.
#
###############################################################################

Class SceneImageCatalog {
    Static [String]$SceneImageDirectory   = ''
    Static [Hashtable]$RawColorCache      = @{}
    Static [Hashtable]$CompiledImageCache = @{}

    Static [TrueColor]NewRgb(
        [Int]$Red,
        [Int]$Green,
        [Int]$Blue
    ) {
        Return [TrueColor]::new(
            [ColorChannel]::new($Red),
            [ColorChannel]::new($Green),
            [ColorChannel]::new($Blue)
        )
    }

    Static [String]ResolveSceneImageDirectory() {
        If(([String]::IsNullOrEmpty([SceneImageCatalog]::SceneImageDirectory) -EQ $false) -AND ((Test-Path -Path [SceneImageCatalog]::SceneImageDirectory) -EQ $true)) {
            Return [SceneImageCatalog]::SceneImageDirectory
        }

        [String[]]$Candidates = @(
            (Join-Path -Path (Get-Location).Path -ChildPath 'New New Engine\Resources\ImageData\Scenes'),
            (Join-Path -Path (Get-Location).Path -ChildPath 'Resources\ImageData\Scenes')
        )

        Foreach($Candidate in $Candidates) {
            If((Test-Path -Path $Candidate) -EQ $true) {
                [SceneImageCatalog]::SceneImageDirectory = $Candidate

                Return $Candidate
            }
        }

        Return ''
    }

    Static [Void]SetPixel(
        [TrueColor[]]$Buffer,
        [Int]$Row,
        [Int]$Column,
        [TrueColor]$Color
    ) {
        If(($Row -GE 0) -AND ($Row -LT [SceneImage]::Height) -AND ($Column -GE 0) -AND ($Column -LT [SceneImage]::Width)) {
            [Int]$Index     = ($Row * [SceneImage]::Width) + $Column
            $Buffer[$Index] = $Color
        }
    }

    Static [Void]FillPixelRect(
        [TrueColor[]]$Buffer,
        [Int]$StartRow,
        [Int]$StartColumn,
        [Int]$EndRow,
        [Int]$EndColumn,
        [TrueColor]$Color
    ) {
        For([Int]$Row = $StartRow; $Row -LE $EndRow; $Row++) {
            For([Int]$Column = $StartColumn; $Column -LE $EndColumn; $Column++) {
                [SceneImageCatalog]::SetPixel($Buffer, $Row, $Column, $Color)
            }
        }
    }

    Static [TrueColor[]]BuildFallbackBiomeColors(
        [BiomeType]$Biome
    ) {
        [Int]$CellCount       = [SceneImage]::Width * [SceneImage]::Height
        [TrueColor[]]$Palette = New-Object 'TrueColor[]' ([Int32]$CellCount)

        [TrueColor]$SkyColor     = [SceneImageCatalog]::NewRgb(88, 212, 255)
        [TrueColor]$HorizonColor = [SceneImageCatalog]::NewRgb(145, 232, 255)
        [TrueColor]$GroundColor  = [SceneImageCatalog]::NewRgb(0, 165, 0)
        [TrueColor]$AccentColor  = [SceneImageCatalog]::NewRgb(0, 209, 66)

        Switch($Biome) {
            ([BiomeType]::Ocean) {
                $SkyColor     = [SceneImageCatalog]::NewRgb(78, 190, 250)
                $HorizonColor = [SceneImageCatalog]::NewRgb(152, 224, 255)
                $GroundColor  = [SceneImageCatalog]::NewRgb(20, 96, 198)
                $AccentColor  = [SceneImageCatalog]::NewRgb(230, 248, 255)
            }
            ([BiomeType]::Plains) {
                $SkyColor     = [SceneImageCatalog]::NewRgb(78, 226, 255)
                $HorizonColor = [SceneImageCatalog]::NewRgb(156, 244, 255)
                $GroundColor  = [SceneImageCatalog]::NewRgb(0, 165, 0)
                $AccentColor  = [SceneImageCatalog]::NewRgb(0, 209, 66)
            }
            ([BiomeType]::Highlands) {
                $SkyColor     = [SceneImageCatalog]::NewRgb(112, 178, 236)
                $HorizonColor = [SceneImageCatalog]::NewRgb(138, 144, 156)
                $GroundColor  = [SceneImageCatalog]::NewRgb(118, 132, 58)
                $AccentColor  = [SceneImageCatalog]::NewRgb(176, 162, 68)
            }
            ([BiomeType]::Forest) {
                $SkyColor     = [SceneImageCatalog]::NewRgb(34, 132, 40)
                $HorizonColor = [SceneImageCatalog]::NewRgb(24, 96, 36)
                $GroundColor  = [SceneImageCatalog]::NewRgb(38, 108, 36)
                $AccentColor  = [SceneImageCatalog]::NewRgb(102, 62, 30)
            }
            ([BiomeType]::DarkForest) {
                $SkyColor     = [SceneImageCatalog]::NewRgb(22, 20, 48)
                $HorizonColor = [SceneImageCatalog]::NewRgb(14, 34, 28)
                $GroundColor  = [SceneImageCatalog]::NewRgb(18, 42, 32)
                $AccentColor  = [SceneImageCatalog]::NewRgb(62, 198, 168)
            }
            ([BiomeType]::Tundra) {
                $SkyColor     = [SceneImageCatalog]::NewRgb(174, 210, 238)
                $HorizonColor = [SceneImageCatalog]::NewRgb(206, 226, 244)
                $GroundColor  = [SceneImageCatalog]::NewRgb(222, 236, 248)
                $AccentColor  = [SceneImageCatalog]::NewRgb(122, 142, 134)
            }
            ([BiomeType]::HighTundra) {
                $SkyColor     = [SceneImageCatalog]::NewRgb(96, 138, 192)
                $HorizonColor = [SceneImageCatalog]::NewRgb(178, 216, 244)
                $GroundColor  = [SceneImageCatalog]::NewRgb(234, 246, 255)
                $AccentColor  = [SceneImageCatalog]::NewRgb(78, 158, 216)
            }
            ([BiomeType]::Desert) {
                $SkyColor     = [SceneImageCatalog]::NewRgb(72, 172, 244)
                $HorizonColor = [SceneImageCatalog]::NewRgb(244, 218, 164)
                $GroundColor  = [SceneImageCatalog]::NewRgb(224, 176, 94)
                $AccentColor  = [SceneImageCatalog]::NewRgb(42, 134, 52)
            }
            ([BiomeType]::Badlands) {
                $SkyColor     = [SceneImageCatalog]::NewRgb(184, 136, 114)
                $HorizonColor = [SceneImageCatalog]::NewRgb(218, 162, 114)
                $GroundColor  = [SceneImageCatalog]::NewRgb(174, 84, 46)
                $AccentColor  = [SceneImageCatalog]::NewRgb(212, 132, 74)
            }
            ([BiomeType]::Swamp) {
                $SkyColor     = [SceneImageCatalog]::NewRgb(108, 132, 120)
                $HorizonColor = [SceneImageCatalog]::NewRgb(148, 166, 154)
                $GroundColor  = [SceneImageCatalog]::NewRgb(58, 84, 44)
                $AccentColor  = [SceneImageCatalog]::NewRgb(36, 78, 68)
            }
            ([BiomeType]::CaveInterior) {
                $SkyColor     = [SceneImageCatalog]::NewRgb(22, 18, 28)
                $HorizonColor = [SceneImageCatalog]::NewRgb(36, 32, 44)
                $GroundColor  = [SceneImageCatalog]::NewRgb(66, 60, 72)
                $AccentColor  = [SceneImageCatalog]::NewRgb(72, 182, 202)
            }
            ([BiomeType]::DungeonInterior) {
                $SkyColor     = [SceneImageCatalog]::NewRgb(26, 26, 36)
                $HorizonColor = [SceneImageCatalog]::NewRgb(48, 48, 60)
                $GroundColor  = [SceneImageCatalog]::NewRgb(72, 72, 86)
                $AccentColor  = [SceneImageCatalog]::NewRgb(255, 148, 38)
            }
        }

        For([Int]$Row = 0; $Row -LT [SceneImage]::Height; $Row++) {
            For([Int]$Column = 0; $Column -LT [SceneImage]::Width; $Column++) {
                [Int]$Index = ($Row * [SceneImage]::Width) + $Column

                If($Row -LE 2) {
                    $Palette[$Index] = $SkyColor
                } Elseif($Row -EQ 3) {
                    $Palette[$Index] = $HorizonColor
                } Elseif((($Row + $Column) % 11) -EQ 0) {
                    $Palette[$Index] = $AccentColor
                } Else {
                    $Palette[$Index] = $GroundColor
                }
            }
        }

        Return $Palette
    }

    Static [TrueColor[]]GetBaseBiomeColors(
        [BiomeType]$Biome
    ) {
        If([SceneImageCatalog]::RawColorCache.ContainsKey($Biome) -EQ $true) {
            Return ([TrueColor[]][SceneImageCatalog]::RawColorCache[$Biome])
        }

        [Int]$CellCount       = [SceneImage]::Width * [SceneImage]::Height
        [TrueColor[]]$Palette = $null
        [String]$SceneDir     = [SceneImageCatalog]::ResolveSceneImageDirectory()
        [String]$JsonFileName = "SI$($Biome).json"
        [String]$FullPath     = ([String]::IsNullOrEmpty($SceneDir) -EQ $false) ? (Join-Path -Path $SceneDir -ChildPath $JsonFileName) : ''

        If(([String]::IsNullOrEmpty($FullPath) -EQ $false) -AND ((Test-Path -Path $FullPath) -EQ $true)) {
            [Hashtable]$JsonData = Get-Content -Raw -Path $FullPath | ConvertFrom-Json -AsHashtable

            If(($null -NE $JsonData) -AND ($JsonData.ContainsKey('ColorData') -EQ $true) -AND ($null -NE $JsonData['ColorData'])) {
                [TrueColor[]]$Loaded = New-Object 'TrueColor[]' ([Int32]$CellCount)
                [Int]$Index          = 0

                Foreach($Entry in $JsonData['ColorData']) {
                    If($Index -GE $CellCount) {
                        Break
                    }

                    If($Entry -IS [String]) {
                        [String]$ColorName = $Entry
                        $Loaded[$Index]    = [ColorLibrary]::$ColorName
                    } Elseif((($Entry -IS [Array]) -OR ($Entry -IS [IList])) -AND ($Entry.Count -GE 3)) {
                        $Loaded[$Index] = [SceneImageCatalog]::NewRgb([Int]$Entry[0], [Int]$Entry[1], [Int]$Entry[2])
                    } Else {
                        $Loaded[$Index] = [SceneImageCatalog]::NewRgb(0, 0, 0)
                    }

                    $Index++
                }

                If($Index -EQ $CellCount) {
                    $Palette = $Loaded
                }
            }
        }

        If($null -EQ $Palette) {
            $Palette = [SceneImageCatalog]::BuildFallbackBiomeColors($Biome)
        }

        [SceneImageCatalog]::RawColorCache[$Biome] = $Palette

        Return $Palette
    }

    Static [Void]CompositeRoad(
        [TrueColor[]]$Buffer,
        [Int]$RoadMask
    ) {
        [Int]$MaskedRoad = $RoadMask -BAND 15

        If($MaskedRoad -EQ 0) {
            Return
        }

        [Boolean]$HasNorth   = (($MaskedRoad -BAND 1) -NE 0)
        [Boolean]$HasSouth   = (($MaskedRoad -BAND 2) -NE 0)
        [Boolean]$HasEast    = (($MaskedRoad -BAND 4) -NE 0)
        [Boolean]$HasWest    = (($MaskedRoad -BAND 8) -NE 0)
        [TrueColor]$DirtMain = [SceneImageCatalog]::NewRgb(122, 67, 0)
        [TrueColor]$DirtEdge = [SceneImageCatalog]::NewRgb(100, 54, 0)

        # PASS 1: SHADED ROAD EMBANKMENT EDGES
        [SceneImageCatalog]::FillPixelRect($Buffer, 9, 22, 9, 26, $DirtEdge)
        [SceneImageCatalog]::FillPixelRect($Buffer, 10, 21, 12, 27, $DirtEdge)

        If($HasNorth -EQ $true) {
            [SceneImageCatalog]::FillPixelRect($Buffer, 4, 25, 4, 26, $DirtEdge)
            [SceneImageCatalog]::FillPixelRect($Buffer, 5, 24, 5, 26, $DirtEdge)
            [SceneImageCatalog]::FillPixelRect($Buffer, 6, 24, 6, 27, $DirtEdge)
            [SceneImageCatalog]::FillPixelRect($Buffer, 7, 23, 8, 27, $DirtEdge)
            [SceneImageCatalog]::FillPixelRect($Buffer, 9, 22, 9, 27, $DirtEdge)
        }

        If($HasSouth -EQ $true) {
            [SceneImageCatalog]::FillPixelRect($Buffer, 12, 21, 12, 27, $DirtEdge)
            [SceneImageCatalog]::FillPixelRect($Buffer, 13, 20, 13, 27, $DirtEdge)
            [SceneImageCatalog]::FillPixelRect($Buffer, 14, 20, 14, 28, $DirtEdge)
            [SceneImageCatalog]::FillPixelRect($Buffer, 15, 19, 15, 28, $DirtEdge)
            [SceneImageCatalog]::FillPixelRect($Buffer, 16, 19, 16, 29, $DirtEdge)
            [SceneImageCatalog]::FillPixelRect($Buffer, 17, 18, 17, 29, $DirtEdge)
        }

        If($HasEast -EQ $true) {
            [SceneImageCatalog]::FillPixelRect($Buffer, 9, 27, 11, 30, $DirtEdge)
            [SceneImageCatalog]::FillPixelRect($Buffer, 8, 31, 10, 34, $DirtEdge)
            [SceneImageCatalog]::FillPixelRect($Buffer, 7, 35, 9, 38, $DirtEdge)
            [SceneImageCatalog]::FillPixelRect($Buffer, 6, 39, 8, 43, $DirtEdge)
            [SceneImageCatalog]::FillPixelRect($Buffer, 5, 44, 7, 47, $DirtEdge)
        }

        If($HasWest -EQ $true) {
            [SceneImageCatalog]::FillPixelRect($Buffer, 9, 15, 11, 21, $DirtEdge)
            [SceneImageCatalog]::FillPixelRect($Buffer, 8, 7, 10, 14, $DirtEdge)
            [SceneImageCatalog]::FillPixelRect($Buffer, 7, 0, 9, 6, $DirtEdge)
        }

        # PASS 2: CORE PERSPECTIVE DIRT SURFACE
        [SceneImageCatalog]::FillPixelRect($Buffer, 9, 23, 9, 26, $DirtMain)
        [SceneImageCatalog]::FillPixelRect($Buffer, 10, 22, 12, 26, $DirtMain)

        If($HasNorth -EQ $true) {
            [SceneImageCatalog]::FillPixelRect($Buffer, 4, 25, 6, 26, $DirtMain)
            [SceneImageCatalog]::FillPixelRect($Buffer, 7, 24, 8, 26, $DirtMain)
            [SceneImageCatalog]::FillPixelRect($Buffer, 9, 23, 9, 26, $DirtMain)
        }

        If($HasSouth -EQ $true) {
            [SceneImageCatalog]::FillPixelRect($Buffer, 12, 22, 12, 26, $DirtMain)
            [SceneImageCatalog]::FillPixelRect($Buffer, 13, 21, 13, 26, $DirtMain)
            [SceneImageCatalog]::FillPixelRect($Buffer, 14, 21, 14, 27, $DirtMain)
            [SceneImageCatalog]::FillPixelRect($Buffer, 15, 20, 15, 27, $DirtMain)
            [SceneImageCatalog]::FillPixelRect($Buffer, 16, 20, 16, 28, $DirtMain)
            [SceneImageCatalog]::FillPixelRect($Buffer, 17, 19, 17, 28, $DirtMain)
        }

        If($HasEast -EQ $true) {
            [SceneImageCatalog]::FillPixelRect($Buffer, 9, 27, 10, 30, $DirtMain)
            [SceneImageCatalog]::FillPixelRect($Buffer, 8, 31, 9, 34, $DirtMain)
            [SceneImageCatalog]::FillPixelRect($Buffer, 7, 35, 8, 38, $DirtMain)
            [SceneImageCatalog]::FillPixelRect($Buffer, 6, 39, 7, 43, $DirtMain)
            [SceneImageCatalog]::FillPixelRect($Buffer, 5, 44, 6, 47, $DirtMain)
        }

        If($HasWest -EQ $true) {
            [SceneImageCatalog]::FillPixelRect($Buffer, 9, 15, 10, 21, $DirtMain)
            [SceneImageCatalog]::FillPixelRect($Buffer, 8, 7, 9, 14, $DirtMain)
            [SceneImageCatalog]::FillPixelRect($Buffer, 7, 0, 8, 6, $DirtMain)
        }
    }

    Static [Void]CompositePoiHint(
        [TrueColor[]]$Buffer,
        [MapPoiType]$PoiType
    ) {
        If($PoiType -EQ [MapPoiType]::None) {
            Return
        }

        Switch($PoiType) {
            ([MapPoiType]::Town) {
                [TrueColor]$StoneLight = [SceneImageCatalog]::NewRgb(136, 140, 150)
                [TrueColor]$StoneMid   = [SceneImageCatalog]::NewRgb(118, 122, 132)
                [TrueColor]$StoneDark  = [SceneImageCatalog]::NewRgb(92, 96, 108)
                [TrueColor]$RoofBright = [SceneImageCatalog]::NewRgb(206, 76, 48)
                [TrueColor]$RoofEave   = [SceneImageCatalog]::NewRgb(180, 58, 38)
                [TrueColor]$RoofShadow = [SceneImageCatalog]::NewRgb(144, 44, 28)
                [TrueColor]$WallCream  = [SceneImageCatalog]::NewRgb(222, 202, 166)
                [TrueColor]$Timber     = [SceneImageCatalog]::NewRgb(104, 68, 36)
                [TrueColor]$GlowWindow = [SceneImageCatalog]::NewRgb(255, 222, 86)
                [TrueColor]$Smoke      = [SceneImageCatalog]::NewRgb(224, 230, 236)

                # CENTRAL STONE WATCHTOWER (COLS 22..26, ROWS 2..10)
                [SceneImageCatalog]::FillPixelRect($Buffer, 2, 22, 10, 25, $StoneMid)
                [SceneImageCatalog]::FillPixelRect($Buffer, 2, 26, 10, 26, $StoneDark)
                [SceneImageCatalog]::SetPixel($Buffer, 2, 22, $StoneLight)
                [SceneImageCatalog]::SetPixel($Buffer, 2, 23, $RoofBright)
                [SceneImageCatalog]::SetPixel($Buffer, 2, 24, $StoneLight)
                [SceneImageCatalog]::SetPixel($Buffer, 2, 25, $RoofBright)
                [SceneImageCatalog]::SetPixel($Buffer, 2, 26, $StoneLight)
                [SceneImageCatalog]::FillPixelRect($Buffer, 3, 22, 3, 25, $StoneLight)
                [SceneImageCatalog]::SetPixel($Buffer, 4, 24, $GlowWindow)
                [SceneImageCatalog]::SetPixel($Buffer, 6, 24, $RoofEave)
                [SceneImageCatalog]::FillPixelRect($Buffer, 8, 24, 10, 24, $Timber)
                [SceneImageCatalog]::SetPixel($Buffer, 10, 23, $StoneLight)
                [SceneImageCatalog]::SetPixel($Buffer, 10, 25, $StoneLight)

                # LEFT COTTAGE (COLS 15..21, ROWS 5..11)
                [SceneImageCatalog]::SetPixel($Buffer, 4, 19, $Smoke)
                [SceneImageCatalog]::SetPixel($Buffer, 5, 19, $StoneDark)
                [SceneImageCatalog]::FillPixelRect($Buffer, 6, 17, 6, 19, $RoofBright)
                [SceneImageCatalog]::FillPixelRect($Buffer, 7, 15, 7, 21, $RoofEave)
                [SceneImageCatalog]::SetPixel($Buffer, 7, 15, $RoofShadow)
                [SceneImageCatalog]::SetPixel($Buffer, 7, 21, $RoofShadow)
                [SceneImageCatalog]::FillPixelRect($Buffer, 8, 16, 10, 20, $WallCream)
                [SceneImageCatalog]::FillPixelRect($Buffer, 8, 16, 10, 16, $Timber)
                [SceneImageCatalog]::FillPixelRect($Buffer, 8, 20, 10, 20, $Timber)
                [SceneImageCatalog]::SetPixel($Buffer, 9, 17, $GlowWindow)
                [SceneImageCatalog]::SetPixel($Buffer, 9, 19, $GlowWindow)
                [SceneImageCatalog]::SetPixel($Buffer, 10, 18, $Timber)
                [SceneImageCatalog]::FillPixelRect($Buffer, 11, 16, 11, 20, $StoneDark)

                # RIGHT COTTAGE (COLS 27..33, ROWS 5..11)
                [SceneImageCatalog]::SetPixel($Buffer, 5, 28, $StoneDark)
                [SceneImageCatalog]::FillPixelRect($Buffer, 6, 29, 6, 31, $RoofBright)
                [SceneImageCatalog]::FillPixelRect($Buffer, 7, 27, 7, 33, $RoofEave)
                [SceneImageCatalog]::SetPixel($Buffer, 7, 27, $RoofShadow)
                [SceneImageCatalog]::SetPixel($Buffer, 7, 33, $RoofShadow)
                [SceneImageCatalog]::FillPixelRect($Buffer, 8, 28, 10, 32, $WallCream)
                [SceneImageCatalog]::FillPixelRect($Buffer, 8, 28, 10, 28, $Timber)
                [SceneImageCatalog]::FillPixelRect($Buffer, 8, 32, 10, 32, $Timber)
                [SceneImageCatalog]::SetPixel($Buffer, 9, 29, $GlowWindow)
                [SceneImageCatalog]::SetPixel($Buffer, 9, 31, $GlowWindow)
                [SceneImageCatalog]::SetPixel($Buffer, 10, 30, $Timber)
                [SceneImageCatalog]::FillPixelRect($Buffer, 11, 28, 11, 32, $StoneDark)

                # LANTERN ACCENTS FLANKING GATE
                [SceneImageCatalog]::SetPixel($Buffer, 11, 21, $GlowWindow)
                [SceneImageCatalog]::SetPixel($Buffer, 11, 27, $GlowWindow)
            }
            ([MapPoiType]::Cave) {
                [TrueColor]$RockHi   = [SceneImageCatalog]::NewRgb(136, 124, 112)
                [TrueColor]$RockMid  = [SceneImageCatalog]::NewRgb(110, 100, 90)
                [TrueColor]$RockDark = [SceneImageCatalog]::NewRgb(82, 74, 66)
                [TrueColor]$CaveVoid = [SceneImageCatalog]::NewRgb(12, 12, 18)

                # CRAGGY ROCK MOUND (ROWS 3..12, COLS 16..32)
                [SceneImageCatalog]::FillPixelRect($Buffer, 3, 21, 3, 26, $RockHi)
                [SceneImageCatalog]::FillPixelRect($Buffer, 4, 19, 4, 25, $RockMid)
                [SceneImageCatalog]::FillPixelRect($Buffer, 4, 26, 4, 28, $RockDark)
                [SceneImageCatalog]::FillPixelRect($Buffer, 5, 18, 5, 25, $RockMid)
                [SceneImageCatalog]::FillPixelRect($Buffer, 5, 26, 5, 30, $RockDark)
                [SceneImageCatalog]::FillPixelRect($Buffer, 6, 17, 9, 26, $RockMid)
                [SceneImageCatalog]::FillPixelRect($Buffer, 6, 27, 9, 31, $RockDark)
                [SceneImageCatalog]::FillPixelRect($Buffer, 10, 16, 12, 26, $RockMid)
                [SceneImageCatalog]::FillPixelRect($Buffer, 10, 27, 12, 32, $RockDark)
                [SceneImageCatalog]::SetPixel($Buffer, 4, 21, $RockHi)
                [SceneImageCatalog]::SetPixel($Buffer, 5, 20, $RockHi)
                [SceneImageCatalog]::SetPixel($Buffer, 7, 18, $RockHi)
                [SceneImageCatalog]::SetPixel($Buffer, 9, 17, $RockHi)
                [SceneImageCatalog]::SetPixel($Buffer, 10, 18, $RockDark)
                [SceneImageCatalog]::SetPixel($Buffer, 11, 29, $RockMid)

                # DARK ARCHED CAVERN ENTRANCE (ROWS 6..12, COLS 20..27)
                [SceneImageCatalog]::FillPixelRect($Buffer, 6, 22, 6, 25, $CaveVoid)
                [SceneImageCatalog]::SetPixel($Buffer, 6, 21, $RockDark)
                [SceneImageCatalog]::SetPixel($Buffer, 6, 26, $RockDark)
                [SceneImageCatalog]::FillPixelRect($Buffer, 7, 21, 7, 26, $CaveVoid)
                [SceneImageCatalog]::FillPixelRect($Buffer, 8, 20, 12, 27, $CaveVoid)
            }
            ([MapPoiType]::Dungeon) {
                [TrueColor]$FortMain   = [SceneImageCatalog]::NewRgb(60, 60, 75)
                [TrueColor]$FortDark   = [SceneImageCatalog]::NewRgb(44, 44, 58)
                [TrueColor]$FortLight  = [SceneImageCatalog]::NewRgb(84, 84, 102)
                [TrueColor]$PortalVoid = [SceneImageCatalog]::NewRgb(10, 8, 16)
                [TrueColor]$PortalRim  = [SceneImageCatalog]::NewRgb(78, 42, 108)
                [TrueColor]$FlameCore  = [SceneImageCatalog]::NewRgb(255, 212, 64)
                [TrueColor]$FlameEdge  = [SceneImageCatalog]::NewRgb(255, 88, 24)
                [TrueColor]$TorchGlow  = [SceneImageCatalog]::NewRgb(108, 66, 52)

                # CRENELLATED FORTRESS RUINS (ROWS 2..12, COLS 16..32)
                [SceneImageCatalog]::FillPixelRect($Buffer, 3, 17, 5, 31, $FortMain)
                [SceneImageCatalog]::FillPixelRect($Buffer, 6, 16, 12, 32, $FortMain)
                [SceneImageCatalog]::FillPixelRect($Buffer, 2, 17, 2, 18, $FortMain)
                [SceneImageCatalog]::FillPixelRect($Buffer, 2, 21, 2, 22, $FortMain)
                [SceneImageCatalog]::FillPixelRect($Buffer, 2, 25, 2, 26, $FortMain)
                [SceneImageCatalog]::FillPixelRect($Buffer, 2, 29, 2, 30, $FortDark)
                [SceneImageCatalog]::SetPixel($Buffer, 2, 17, $FortLight)
                [SceneImageCatalog]::SetPixel($Buffer, 2, 21, $FortLight)
                [SceneImageCatalog]::SetPixel($Buffer, 2, 25, $FortLight)
                [SceneImageCatalog]::FillPixelRect($Buffer, 4, 17, 4, 31, $FortDark)
                [SceneImageCatalog]::FillPixelRect($Buffer, 12, 16, 12, 32, $FortDark)

                # SUNKEN DARK PORTAL (ROWS 5..12, COLS 21..26)
                [SceneImageCatalog]::SetPixel($Buffer, 5, 21, $PortalRim)
                [SceneImageCatalog]::SetPixel($Buffer, 5, 26, $PortalRim)
                [SceneImageCatalog]::FillPixelRect($Buffer, 5, 22, 5, 25, $PortalVoid)
                [SceneImageCatalog]::FillPixelRect($Buffer, 6, 21, 12, 26, $PortalVoid)

                # TORCHLIT FLANKING PILLARS (COLS 19..20 AND 27..28)
                [SceneImageCatalog]::FillPixelRect($Buffer, 8, 19, 12, 20, $FortLight)
                [SceneImageCatalog]::FillPixelRect($Buffer, 8, 27, 12, 28, $FortLight)
                [SceneImageCatalog]::SetPixel($Buffer, 5, 18, $TorchGlow)
                [SceneImageCatalog]::SetPixel($Buffer, 6, 18, $TorchGlow)
                [SceneImageCatalog]::SetPixel($Buffer, 5, 29, $TorchGlow)
                [SceneImageCatalog]::SetPixel($Buffer, 6, 29, $TorchGlow)
                [SceneImageCatalog]::SetPixel($Buffer, 6, 19, $FlameCore)
                [SceneImageCatalog]::SetPixel($Buffer, 6, 20, $FlameEdge)
                [SceneImageCatalog]::SetPixel($Buffer, 7, 19, $FlameEdge)
                [SceneImageCatalog]::SetPixel($Buffer, 7, 20, $FlameCore)
                [SceneImageCatalog]::SetPixel($Buffer, 6, 28, $FlameCore)
                [SceneImageCatalog]::SetPixel($Buffer, 6, 27, $FlameEdge)
                [SceneImageCatalog]::SetPixel($Buffer, 7, 28, $FlameEdge)
                [SceneImageCatalog]::SetPixel($Buffer, 7, 27, $FlameCore)
            }
            ([MapPoiType]::Landmark) {
                [TrueColor]$PlinthTop  = [SceneImageCatalog]::NewRgb(168, 172, 184)
                [TrueColor]$PlinthMid  = [SceneImageCatalog]::NewRgb(138, 142, 154)
                [TrueColor]$PlinthBase = [SceneImageCatalog]::NewRgb(108, 112, 124)
                [TrueColor]$GoldBright = [SceneImageCatalog]::NewRgb(255, 215, 0)
                [TrueColor]$GoldMid    = [SceneImageCatalog]::NewRgb(228, 182, 34)
                [TrueColor]$GoldShade  = [SceneImageCatalog]::NewRgb(182, 142, 28)
                [TrueColor]$CyanCore   = [SceneImageCatalog]::NewRgb(0, 216, 252)
                [TrueColor]$CyanGlow   = [SceneImageCatalog]::NewRgb(128, 248, 255)

                # STEPPED STONE PLINTH (ROWS 10..12, COLS 19..28)
                [SceneImageCatalog]::FillPixelRect($Buffer, 10, 21, 10, 26, $PlinthTop)
                [SceneImageCatalog]::FillPixelRect($Buffer, 11, 20, 11, 27, $PlinthMid)
                [SceneImageCatalog]::FillPixelRect($Buffer, 12, 19, 12, 28, $PlinthBase)

                # RADIANT CYAN-AND-GOLD OBELISK / SHRINE (ROWS 2..10, COLS 22..25)
                [SceneImageCatalog]::FillPixelRect($Buffer, 2, 23, 2, 24, $GoldBright)
                [SceneImageCatalog]::SetPixel($Buffer, 3, 22, $GoldMid)
                [SceneImageCatalog]::SetPixel($Buffer, 3, 23, $CyanGlow)
                [SceneImageCatalog]::SetPixel($Buffer, 3, 24, $CyanGlow)
                [SceneImageCatalog]::SetPixel($Buffer, 3, 25, $GoldShade)

                For([Int]$Row = 4; $Row -LE 9; $Row++) {
                    [TrueColor]$RuneColor = (($Row % 2) -EQ 1) ? $CyanGlow : $CyanCore

                    [SceneImageCatalog]::SetPixel($Buffer, $Row, 22, $GoldMid)
                    [SceneImageCatalog]::SetPixel($Buffer, $Row, 23, $RuneColor)
                    [SceneImageCatalog]::SetPixel($Buffer, $Row, 24, $RuneColor)
                    [SceneImageCatalog]::SetPixel($Buffer, $Row, 25, $GoldShade)
                }

                [SceneImageCatalog]::SetPixel($Buffer, 3, 21, $CyanGlow)
                [SceneImageCatalog]::SetPixel($Buffer, 3, 26, $CyanGlow)
            }
            ([MapPoiType]::StairsUp) {
                [TrueColor]$LightCore = [SceneImageCatalog]::NewRgb(255, 252, 224)
                [TrueColor]$LightBeam = [SceneImageCatalog]::NewRgb(242, 238, 192)
                [TrueColor]$LightSoft = [SceneImageCatalog]::NewRgb(186, 194, 166)

                # BRIGHT SHAFT OF LIGHT (ROWS 0..3, COLS 20..27)
                [SceneImageCatalog]::FillPixelRect($Buffer, 0, 20, 3, 27, $LightSoft)
                [SceneImageCatalog]::FillPixelRect($Buffer, 0, 21, 3, 26, $LightBeam)
                [SceneImageCatalog]::FillPixelRect($Buffer, 0, 21, 0, 26, $LightCore)

                # ASCENDING STONE STAIRCASE (ROWS 4..13)
                [SceneImageCatalog]::FillPixelRect($Buffer, 4, 21, 4, 26, [SceneImageCatalog]::NewRgb(204, 200, 184))
                [SceneImageCatalog]::FillPixelRect($Buffer, 5, 21, 5, 26, [SceneImageCatalog]::NewRgb(144, 142, 132))
                [SceneImageCatalog]::FillPixelRect($Buffer, 6, 20, 6, 27, [SceneImageCatalog]::NewRgb(176, 174, 164))
                [SceneImageCatalog]::FillPixelRect($Buffer, 7, 20, 7, 27, [SceneImageCatalog]::NewRgb(118, 118, 114))
                [SceneImageCatalog]::FillPixelRect($Buffer, 8, 19, 8, 28, [SceneImageCatalog]::NewRgb(148, 146, 144))
                [SceneImageCatalog]::FillPixelRect($Buffer, 9, 19, 9, 28, [SceneImageCatalog]::NewRgb(96, 96, 100))
                [SceneImageCatalog]::FillPixelRect($Buffer, 10, 18, 10, 29, [SceneImageCatalog]::NewRgb(124, 124, 128))
                [SceneImageCatalog]::FillPixelRect($Buffer, 11, 18, 11, 29, [SceneImageCatalog]::NewRgb(80, 80, 88))
                [SceneImageCatalog]::FillPixelRect($Buffer, 12, 17, 12, 30, [SceneImageCatalog]::NewRgb(106, 106, 114))
                [SceneImageCatalog]::FillPixelRect($Buffer, 13, 17, 13, 30, [SceneImageCatalog]::NewRgb(68, 68, 78))
            }
            ([MapPoiType]::StairsDown) {
                [TrueColor]$CurbTop  = [SceneImageCatalog]::NewRgb(148, 148, 162)
                [TrueColor]$CurbSide = [SceneImageCatalog]::NewRgb(114, 114, 128)
                [TrueColor]$CurbBase = [SceneImageCatalog]::NewRgb(92, 92, 106)

                # STONE STAIRWELL RIM (ROWS 8..15, COLS 18..29)
                [SceneImageCatalog]::FillPixelRect($Buffer, 8, 18, 8, 29, $CurbTop)
                [SceneImageCatalog]::FillPixelRect($Buffer, 9, 18, 14, 19, $CurbSide)
                [SceneImageCatalog]::FillPixelRect($Buffer, 9, 28, 14, 29, $CurbSide)
                [SceneImageCatalog]::FillPixelRect($Buffer, 15, 18, 15, 29, $CurbBase)

                # DESCENDING STEPS INTO DARK OPENING (ROWS 9..14, COLS 20..27)
                [SceneImageCatalog]::FillPixelRect($Buffer, 9, 20, 9, 27, [SceneImageCatalog]::NewRgb(128, 128, 142))
                [SceneImageCatalog]::FillPixelRect($Buffer, 10, 20, 10, 27, [SceneImageCatalog]::NewRgb(94, 94, 108))
                [SceneImageCatalog]::FillPixelRect($Buffer, 11, 20, 11, 27, [SceneImageCatalog]::NewRgb(66, 66, 78))
                [SceneImageCatalog]::FillPixelRect($Buffer, 12, 20, 12, 27, [SceneImageCatalog]::NewRgb(40, 40, 50))
                [SceneImageCatalog]::FillPixelRect($Buffer, 13, 20, 13, 27, [SceneImageCatalog]::NewRgb(20, 20, 28))
                [SceneImageCatalog]::FillPixelRect($Buffer, 14, 20, 14, 27, [SceneImageCatalog]::NewRgb(10, 10, 16))
            }
            ([MapPoiType]::EscapeRope) {
                [TrueColor]$ShaftSky   = [SceneImageCatalog]::NewRgb(255, 250, 210)
                [TrueColor]$BeamInner  = [SceneImageCatalog]::NewRgb(216, 222, 192)
                [TrueColor]$BeamOuter  = [SceneImageCatalog]::NewRgb(178, 186, 158)
                [TrueColor]$RopeGold   = [SceneImageCatalog]::NewRgb(214, 170, 86)
                [TrueColor]$RopeShadow = [SceneImageCatalog]::NewRgb(162, 118, 48)
                [TrueColor]$RopeKnot   = [SceneImageCatalog]::NewRgb(192, 142, 62)

                # SOFT VERTICAL BEAM OF LIGHT (ROWS 0..14, COLS 21..26)
                [SceneImageCatalog]::FillPixelRect($Buffer, 0, 21, 14, 21, $BeamOuter)
                [SceneImageCatalog]::FillPixelRect($Buffer, 0, 26, 14, 26, $BeamOuter)
                [SceneImageCatalog]::FillPixelRect($Buffer, 0, 22, 14, 25, $BeamInner)
                [SceneImageCatalog]::FillPixelRect($Buffer, 0, 21, 0, 26, $ShaftSky)

                # BRAIDED GOLDEN-TAN ROPE (COLS 23..24, ROWS 0..11)
                For([Int]$Row = 0; $Row -LE 11; $Row++) {
                    If(($Row % 2) -EQ 0) {
                        [SceneImageCatalog]::SetPixel($Buffer, $Row, 23, $RopeGold)
                        [SceneImageCatalog]::SetPixel($Buffer, $Row, 24, $RopeShadow)
                    } Else {
                        [SceneImageCatalog]::SetPixel($Buffer, $Row, 23, $RopeShadow)
                        [SceneImageCatalog]::SetPixel($Buffer, $Row, 24, $RopeGold)
                    }
                }

                # KNOTTED LOOP AT BOTTOM (ROWS 12..14, COLS 22..25)
                [SceneImageCatalog]::SetPixel($Buffer, 12, 23, $RopeKnot)
                [SceneImageCatalog]::SetPixel($Buffer, 12, 24, $RopeKnot)
                [SceneImageCatalog]::SetPixel($Buffer, 13, 22, $RopeGold)
                [SceneImageCatalog]::SetPixel($Buffer, 13, 25, $RopeShadow)
                [SceneImageCatalog]::SetPixel($Buffer, 14, 23, $RopeKnot)
                [SceneImageCatalog]::SetPixel($Buffer, 14, 24, $RopeKnot)
            }
        }
    }

    Static [SceneImage]GetSceneImage(
        [BiomeType]$Biome,
        [Int]$RoadMask,
        [MapPoiType]$PoiType,
        [ATCoordinates]$Origin
    ) {
        [ATCoordinates]$SafeOrigin = ($null -EQ $Origin) ? [ATCoordinates]::new(5, 17) : [ATCoordinates]::new($Origin)
        [Int]$SafeRoadMask         = $RoadMask -BAND 15
        [String]$CacheKey          = "$($Biome)_R$($SafeRoadMask)_P$($PoiType)@$($SafeOrigin.Row.Value),$($SafeOrigin.Column.Value)"

        If([SceneImageCatalog]::CompiledImageCache.ContainsKey($CacheKey) -EQ $true) {
            Return ([SceneImage][SceneImageCatalog]::CompiledImageCache[$CacheKey])
        }

        [TrueColor[]]$BaseColors   = [SceneImageCatalog]::GetBaseBiomeColors($Biome)
        [Int]$CellCount            = [SceneImage]::Width * [SceneImage]::Height
        [TrueColor[]]$Working      = New-Object 'TrueColor[]' ([Int32]$CellCount)

        [Array]::Copy($BaseColors, $Working, $CellCount)

        [SceneImageCatalog]::CompositeRoad($Working, $SafeRoadMask)
        [SceneImageCatalog]::CompositePoiHint($Working, $PoiType)

        [ATBackgroundColor24[]]$BgArray = New-Object 'ATBackgroundColor24[]' ([Int32]$CellCount)

        For([Int]$Index = 0; $Index -LT $CellCount; $Index++) {
            [TrueColor]$Pixel = $Working[$Index]

            If($null -EQ $Pixel) {
                $BgArray[$Index] = [ATBackgroundColor24None]::new()
            } Else {
                $BgArray[$Index] = [ATBackgroundColor24]::new($Pixel)
            }
        }

        [SceneImage]$Result = [SIInternalBase]::new($BgArray, $SafeOrigin)

        [SceneImageCatalog]::CompiledImageCache[$CacheKey] = $Result

        Return $Result
    }
}
