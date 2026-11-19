using namespace System

Set-StrictMode -Version Latest





###############################################################################
#
# MAP POI TYPE
#
# IDENTIFIES POINTS OF INTEREST AND WARP MARKERS ON OVERWORLD AND SUB-MAP TILES.
#
# NONE
#    NO POINT OF INTEREST PRESENT ON THIS TILE.
#
# TOWN
#    SAFE SETTLEMENT OFFERING SHOPS, PUB RUMORS, AND INN REST.
#
# CAVE
#    ENTRANCE TO AN ORGANIC MULTI-FLOOR SUBTERRANEAN CAVERN.
#
# DUNGEON
#    ENTRANCE TO A STRUCTURED MULTI-FLOOR SUBTERRANEAN FORTRESS.
#
# LANDMARK
#    NOTABLE SAFE OVERWORLD SHRINE OR MONUMENT.
#
# STAIRS UP
#    ASCENDING STAIRWAY LINKING TO THE PREVIOUS FLOOR OR OVERWORLD.
#
# STAIRS DOWN
#    DESCENDING STAIRWAY LINKING TO A DEEPER SUB-MAP FLOOR.
#
# ESCAPE ROPE
#    BOTTOM-FLOOR EXIT ROPE RETURNING DIRECTLY TO THE OVERWORLD.
#
###############################################################################

Enum MapPoiType {
    None       = 0
    Town       = 1
    Cave       = 2
    Dungeon    = 3
    Landmark   = 4
    StairsUp   = 5
    StairsDown = 6
    EscapeRope = 7
}
