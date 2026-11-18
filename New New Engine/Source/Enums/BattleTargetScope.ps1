using namespace System

Set-StrictMode -Version Latest





###############################################################################
#
# BATTLE TARGET SCOPE
#
# DEFINES WHICH COMBATANTS A BATTLE ACTION CAN TARGET.
#
# ENEMY SINGLE
#    TARGETS A SINGLE LIVING OPPONENT.
#
# ALLY SINGLE
#    TARGETS A SINGLE LIVING ALLY (INCLUDING SELF).
#
# SELF
#    TARGETS ONLY THE ACTING ENTITY.
#
###############################################################################

Enum BattleTargetScope {
    EnemySingle
    AllySingle
    Self
}
