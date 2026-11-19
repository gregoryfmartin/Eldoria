using namespace System

Set-StrictMode -Version Latest





###############################################################################
#
# BIOME TYPE
#
# CLASSIFIES OVERWORLD TERRAIN BIOMES AND SUBTERRANEAN INTERIOR MAP THEMES.
#
# OCEAN
#    IMPASSABLE DEEP WATER SURROUNDING AND DIVIDING LANDMASSES.
#
# PLAINS
#    OPEN TEMPERATE GRASSLAND SUITABLE FOR STARTER SETTLEMENTS.
#
# HIGHLANDS
#    ELEVATED ROCKY FOOTHILLS AND RIDGE TERRAIN.
#
# FOREST
#    DENSE TEMPERATE WOODLAND WITH MODERATE COVER.
#
# DARK FOREST
#    ANCIENT SHADOWED WOODLAND INHABITED BY STRONGER FOES.
#
# TUNDRA
#    COLD FROSTED STEPPE WITH SPARSE VEGETATION.
#
# HIGH TUNDRA
#    HIGH-ELEVATION GLACIAL AND SNOWBOUND PEAKS.
#
# DESERT
#    ARID SUN-BAKED SAND DUNES AND SCRUB.
#
# BADLANDS
#    RUGGED RED-ROCK CANYONS AND CRAGGY MESAS.
#
# SWAMP
#    MURKY WATERLOGGED MARSHLANDS AND BOGS.
#
# CAVE INTERIOR
#    SUBTERRANEAN NATURAL CAVERN FLOOR THEME.
#
# DUNGEON INTERIOR
#    SUBTERRANEAN RUINED FORTRESS FLOOR THEME.
#
###############################################################################

Enum BiomeType {
    Ocean           = 0
    Plains          = 1
    Highlands       = 2
    Forest          = 3
    DarkForest      = 4
    Tundra          = 5
    HighTundra      = 6
    Desert          = 7
    Badlands        = 8
    Swamp           = 9
    CaveInterior    = 10
    DungeonInterior = 11
}
