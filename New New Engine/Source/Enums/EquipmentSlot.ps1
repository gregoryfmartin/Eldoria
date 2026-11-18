using namespace System

Set-StrictMode -Version Latest





###############################################################################
#
# EQUIPMENT SLOT ENUMERATION
#
# DEFINES THE AVAILABLE EQUIPMENT SLOTS FOR AN ENTITY IN ELDORIA.
#
# SLOTS:
#   - ARMOR     : MAIN BODY ARMOR
#   - ACCESSORY1: FIRST ACCESSORY SLOT
#   - ACCESSORY2: SECOND ACCESSORY SLOT
#
###############################################################################

Enum EquipmentSlot {
    Armor
    Accessory1
    Accessory2
}
