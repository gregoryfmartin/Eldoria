using namespace System

Set-StrictMode -Version Latest





###############################################################################
#
# WORLD GEN PHASE
#
# TRACKS INCREMENTAL EXECUTION PHASES OF THE PROCEDURAL WORLD GENERATOR.
#
# IDLE
#    GENERATOR HAS NOT STARTED OR HAS BEEN RESET.
#
# NOISE SAMPLING
#    SAMPLING ELEVATION, TEMPERATURE, AND MOISTURE NOISE FIELDS.
#
# BIOME AND CONNECTIVITY
#    ASSIGNING BIOMES, SPAWN LOCATION, LANDMASS FLOOD-FILL, AND EXITS.
#
# RINGS AND DIFFICULTY
#    COMPUTING CONCENTRIC RINGS, REGION TIERS, AND ENCOUNTER PARAMETERS.
#
# POI PLACEMENT
#    PLACING TOWNS, CAVES, DUNGEONS, LANDMARKS, AND PUB RUMORS.
#
# ROAD NETWORK
#    CONNECTING TOWNS VIA A-STAR ROAD PATHING AND BITMASKS.
#
# SUB MAP GENERATION
#    GENERATING MULTI-FLOOR CAVES, DUNGEONS, STAIRS, AND ESCAPE ROPES.
#
# COMPLETE
#    WORLD AND ALL SUB-MAPS HAVE FINISHED GENERATING.
#
###############################################################################

Enum WorldGenPhase {
    Idle                 = 0
    NoiseSampling        = 1
    BiomeAndConnectivity = 2
    RingsAndDifficulty   = 3
    PoiPlacement         = 4
    RoadNetwork          = 5
    SubMapGeneration     = 6
    Complete             = 7
}
