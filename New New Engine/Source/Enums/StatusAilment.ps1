using namespace System

Set-StrictMode -Version Latest





###############################################################################
#
# STATUS AILMENT
#
# DEFINES TEMPORARY STATUS AILMENTS THAT CAN AFFECT AN ENTITY IN COMBAT.
#
# NONE
#    NO STATUS AILMENT IS ACTIVE.
#
# POISON
#    INFLICTS DAMAGE AT THE END OF EACH ROUND.
#
# CONFUSE
#    ENTITY HAS A CHANCE TO STRIKE A RANDOM COMBATANT ON ITS TURN.
#
# SLEEP
#    ENTITY CANNOT ACT UNTIL WOKEN OR THE EFFECT EXPIRES.
#
# AGING
#    REDUCES EFFECTIVE ATTACK AND SPEED FOR THE DURATION OF THE EFFECT.
#
###############################################################################

Enum StatusAilment {
    None
    Poison
    Confuse
    Sleep
    Aging
}
