###############################################################################
#
# ELDORIA
# WRITTEN BY GREGORY F MARTIN
#
###############################################################################





###############################################################################
#
# LOAD ENUMS
#
###############################################################################

Foreach($File in (Get-ChildItem "$($PSScriptRoot)/Source/Enums")) {
    . $File
}





###############################################################################
#
# LOAD UTILS
#
###############################################################################

[String]$DirEvents       = "$($PSScriptRoot)/Source/Events"
[String]$DirUtil         = "$($PSScriptRoot)/Source/Util"
[String]$DirStateMachine = "$($PSScriptRoot)/Source/StateMachine"

. "$($DirEvents)/CustomEvents.ps1"
. "$($DirUtil)/Context.ps1"
. "$($DirUtil)/ContextBroadcaster.ps1"
. "$($DirUtil)/ClampableInt.ps1"
. "$($DirUtil)/BufferSpecDefinition.ps1"
. "$($DirUtil)/Janitor.ps1"
. "$($DirUtil)/Functions.ps1"
. "$($DirStateMachine)/SMState.ps1"
. "$($DirStateMachine)/SMTransition.ps1"
. "$($DirStateMachine)/SMStateMachine.ps1"
. "$($DirStateMachine)/SMUiStateMachine.ps1"
. "$($DirStateMachine)/SMBattleStateMachine.ps1"





###############################################################################
#
# LOAD COLOR SUPPORT
#
###############################################################################

[String]$DirColor = "$($PSScriptRoot)/Source/Color"

. "$($DirColor)/ColorChannel.ps1"
. "$($DirColor)/TrueColor.ps1"





###############################################################################
#
# LOAD STRING SUPPORT
#
###############################################################################

[String]$DirString = "$($PSScriptRoot)/Source/String"

. "$($DirString)/ATControlSequences.ps1"
. "$($DirString)/ATDecoration.ps1"
. "$($DirString)/ATDecorationNone.ps1"
. "$($DirString)/ATCoordinates.ps1"
. "$($DirString)/ATCoordinatesDefault.ps1"
. "$($DirString)/ATCoordinatesNone.ps1"
. "$($DirString)/ATBackgroundColor24.ps1"
. "$($DirString)/ATBackgroundColor24None.ps1"
. "$($DirString)/ATForegroundColor24.ps1"
. "$($DirString)/ATForegroundColor24None.ps1"
. "$($DirString)/ATStringPrefix.ps1"
. "$($DirString)/ATStringPrefixNone.ps1"
. "$($DirString)/ATString.ps1"
. "$($DirString)/ATStringNone.ps1"
. "$($DirString)/ATStringComposite.ps1"
. "$($DirString)/ATSceneImageString.ps1"
. "$($DirString)/SceneImage.ps1"
. "$($DirString)/SIEmpty.ps1"
. "$($DirString)/SIInternalBase.ps1"
. "$($DirString)/SIRandomNoise.ps1"
. "$($DirString)/EnemyEntityImage.ps1"
. "$($DirString)/EEIEmpty.ps1"
. "$($DirString)/EEIInternalBase.ps1"
. "$($DirString)/TIString.ps1"
. "$($DirString)/TIStringAnimator.ps1"
. "$($DirString)/StringAnimator.ps1"





###############################################################################
#
# LOAD COMBAT & MAPPING SUPPORT
#
###############################################################################

[String]$DirCombat  = "$($PSScriptRoot)/Source/Combat"
[String]$DirMapping = "$($PSScriptRoot)/Source/Mapping"

. "$($DirCombat)/EntityStat.ps1"
. "$($DirCombat)/BattleAction.ps1"
. "$($DirCombat)/BattleEquipment.ps1"
. "$($DirCombat)/PlayerActionInventory.ps1"
. "$($DirCombat)/PlayerItemInventory.ps1"
. "$($DirCombat)/Entity.ps1"
. "$($DirCombat)/PlayerEntity.ps1"
. "$($DirCombat)/EnemyEntity.ps1"
. "$($DirCombat)/BattleQueuedAction.ps1"
. "$($DirCombat)/BattleActionResult.ps1"
. "$($DirCombat)/BattleCalculator.ps1"
. "$($DirCombat)/BattleCatalog.ps1"
. "$($DirCombat)/BattleManager.ps1"
. "$($DirMapping)/FastNoiseLite.ps1"
. "$($DirMapping)/MapTile.ps1"
. "$($DirMapping)/SceneImageCatalog.ps1"
. "$($DirMapping)/WorldMap.ps1"
. "$($DirMapping)/WorldGenerator.ps1"

[BattleCatalog]::EnemyImageDirectory     = "$($PSScriptRoot)/Resources/ImageData/Enemies"
[SceneImageCatalog]::SceneImageDirectory = "$($PSScriptRoot)/Resources/ImageData/Scenes"





###############################################################################
#
# LOAD UI SUPPORT
#
###############################################################################

[String]$DirUi = "$($PSScriptRoot)/Source/UI"

. "$($DirUi)/UIElementBehavior.ps1"
. "$($DirUi)/UIBase.ps1"
. "$($DirUi)/UIContainer.ps1"
. "$($DirUi)/Elements/UILabel.ps1"
. "$($DirUi)/Elements/UICheckbox.ps1"
. "$($DirUi)/Elements/UIRadioButton.ps1"
. "$($DirUi)/Elements/UIChevron.ps1"
. "$($DirUi)/Elements/UICellSpinner.ps1"
. "$($DirUi)/Elements/UIDialFaceplateDigit.ps1"
. "$($DirUi)/Elements/UIDialFaceplate.ps1"
. "$($DirUi)/Elements/UITextInput.ps1"
. "$($DirUi)/Elements/UIButton.ps1"
. "$($DirUi)/Elements/UIListItem.ps1"
. "$($DirUi)/Elements/UIList.ps1"
. "$($DirUi)/Elements/UIMenuItem.ps1"
. "$($DirUi)/Elements/UIMenu.ps1"
. "$($DirUi)/Elements/UINumberSpinner.ps1"
. "$($DirUi)/Elements/UIProgressBar.ps1"
. "$($DirUi)/UIPanel.ps1"
. "$($DirUi)/Elements/UITab.ps1"
. "$($DirUi)/Elements/UITabGroup.ps1"
. "$($DirUi)/UITabContainer.ps1"
. "$($DirUi)/Panels/UICharacterStatusSummaryPanel.ps1"
. "$($DirUi)/Panels/UIBattleEnemySquadPanel.ps1"
. "$($DirUi)/Panels/UIBattleEnemyImagePanel.ps1"
. "$($DirUi)/Panels/UIBattlePartyMemberPanel.ps1"
. "$($DirUi)/Panels/UIBattleCommandPanel.ps1"
. "$($DirUi)/Panels/UIBattleLogPanel.ps1"
. "$($DirUi)/Panels/UIScenePanel.ps1"
. "$($DirUi)/Panels/UIWorldStatusBarPanel.ps1"
. "$($DirUi)/Panels/UIWorldMessagePanel.ps1"
. "$($DirUi)/Panels/UITownOverlayPanel.ps1"





###############################################################################
#
# LOAD STATES
#
###############################################################################

[String]$DirStates = "$($PSScriptRoot)/Source/Engine/States"

# . "$($DirStates)/UIState.ps1"

Foreach($File in (Get-ChildItem -Path "$($DirStates)/Game")) {
    . $File
}

Foreach($File in (Get-ChildItem -Path "$($DirStates)/Tests")) {
    . $File
}





###############################################################################
#
# LOAD THE GAME CORE
#
###############################################################################

. "$($PSScriptRoot)/Source/Engine/GameCore.ps1"
. "$($PSScriptRoot)/Source/Engine/EldoriaCore.ps1"

[EldoriaCore]$EldCore = [EldoriaCore]::new()
$EldCore.Run()
