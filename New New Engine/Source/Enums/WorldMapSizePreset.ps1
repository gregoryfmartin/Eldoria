using namespace System

Set-StrictMode -Version Latest





###############################################################################
#
# WORLD MAP SIZE PRESET
#
# DEFINES SUPPORTED SQUARE WORLD MAP DIMENSION PRESETS IN TILES.
#
# SMALL
#    40 X 40 TILE WORLD MAP.
#
# NORMAL
#    60 X 60 TILE WORLD MAP.
#
# LARGE
#    100 X 100 TILE WORLD MAP.
#
# COLOSSAL
#    250 X 250 TILE WORLD MAP.
#
###############################################################################

Enum WorldMapSizePreset {
    Small    = 40
    Normal   = 60
    Large    = 100
    Colossal = 250
}
