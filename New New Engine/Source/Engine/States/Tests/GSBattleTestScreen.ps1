using namespace System
using namespace System.Collections.Generic

Set-StrictMode -Version Latest





###############################################################################
#
# GS BATTLE TEST SCREEN
#
# DEDICATED TWO-STAGE VISUAL TESTER FOR THE NVN COMBAT SUBSYSTEM:
#   - SETUP MODE : CONFIGURE PARTY SIZE, AFFINITIES, EQUIPPED ACTIONS,
#                  3-SLOT EQUIPMENT, ENEMY SPECIES, SQUAD COUNT, OR SIMULATE
#                  A MAPTILE RANDOM ENCOUNTER.
#   - BATTLE MODE: RUN FULL TURN-BASED NVN COMBAT ACROSS THE 5 BATTLE PANELS.
#
###############################################################################

Class GSBattleTestScreen : SMState {
    Static [BattleActionType[]]$AffinityCycleOrder = @(
        [BattleActionType]::ElementalFire,
        [BattleActionType]::ElementalWater,
        [BattleActionType]::ElementalEarth,
        [BattleActionType]::ElementalWind,
        [BattleActionType]::ElementalLight,
        [BattleActionType]::ElementalDark,
        [BattleActionType]::ElementalIce
    )

    [Boolean]$IsBattleMode
    [BattleManager]$BattleManager
    [MapTile]$TestMapTile
    [List[PlayerEntity]]$ConfiguredParty
    [Int]$SelectedLoadoutMemberIndex
    [List[BattleAction]]$InventoryActionRefList

    # SETUP MODE UI CONTROLS
    [UITabContainer]$TabContainer
    [UIPanel]$EncounterPagePanel
    [UIPanel]$LoadoutPagePanel
    [UIPanel]$FooterPanel
    [ClampableInt]$PartySizeValue
    [ClampableInt]$EnemyCountValue
    [UINumberSpinner]$PartySizeSpinner
    [UINumberSpinner]$EnemyCountSpinner
    [UIList]$EnemySpeciesList
    [UIButton]$StartBattleButton
    [UIButton]$SimulateMapTileButton
    [UILabel]$EncounterPreviewLabel
    [UILabel]$PartyPreviewLabel
    [UILabel]$EnemyPreviewLabel
    [UILabel]$MapTilePreviewLabel
    [UIButton]$CycleMemberButton
    [UIButton]$CycleAffinityButton
    [UIList]$ActionInventoryList
    [UIButton]$EquipSlotAButton
    [UIButton]$EquipSlotBButton
    [UIButton]$EquipSlotCButton
    [UIButton]$EquipSlotDButton
    [UIButton]$CycleArmorButton
    [UIButton]$CycleAcc1Button
    [UIButton]$CycleAcc2Button
    [UILabel]$LoadoutMemberLabel
    [UILabel]$LoadoutAffinityLabel
    [UILabel]$SlotALabel
    [UILabel]$SlotBLabel
    [UILabel]$SlotCLabel
    [UILabel]$SlotDLabel
    [UILabel]$ArmorLabel
    [UILabel]$Acc1Label
    [UILabel]$Acc2Label
    [UILabel]$EffectiveStatsLabel
    [UILabel]$LoadoutFeedbackLabel
    [UILabel]$FooterStatusLabel

    # BATTLE MODE UI PANELS
    [UIBattleEnemySquadPanel]$EnemySquadPanel
    [UIBattleEnemyImagePanel]$EnemyImagePanel
    [UIBattlePartyMemberPanel[]]$PartyMemberPanels
    [UIBattleCommandPanel]$CommandPanel
    [UIBattleLogPanel]$LogPanel
    [Int]$ActivePartyPanelCount

    GSBattleTestScreen() : base('GSBattleTestScreen') {
        $this.IsBattleMode               = $false
        $this.BattleManager              = [BattleManager]::new()
        $this.TestMapTile                = [MapTile]::new($true, 0.75, 0, 1, 6)
        $this.ConfiguredParty            = [BattleCatalog]::CreatePartyPreset(4)
        $this.SelectedLoadoutMemberIndex = 0
        $this.InventoryActionRefList   = [List[BattleAction]]::new()
        $this.ActivePartyPanelCount      = 0

        $this.InitializeSetupUi()
        $this.InitializeBattleUi()
        $this.InitializeStateHooks()
        $this.RefreshSetupReadouts('Ready')
    }

    [Void]InitializeSetupUi() {
        [GSBattleTestScreen]$Screen = $this

        $this.PartySizeValue  = [ClampableInt]::new(4, 1, 4)
        $this.EnemyCountValue = [ClampableInt]::new(3, 1, 6)

        $this.TabContainer = [UITabContainer]::new(
            [ATCoordinates]::new(2, 2),
            [ATCoordinates]::new(35, 79),
            [UITabAlignment]::Top
        )
        $this.TabContainer.SetupTitle('Battle Tester', [ColorLibrary]::TextColor)

        $this.EncounterPagePanel = [UIPanel]::new()
        $this.LoadoutPagePanel   = [UIPanel]::new()
        $this.FooterPanel        = [UIPanel]::new()

        # TAB 1: ENCOUNTER & SQUAD SETUP
        $this.PartySizeSpinner = [UINumberSpinner]::new(
            [ATCoordinates]::new(5, 25),
            $this.PartySizeValue,
            1
        )
        $this.PartySizeSpinner.OnValueChanged = {
            Param(
                [UINumberSpinner]$ChangedSpinner
            )

            $Screen.RefreshSetupReadouts('Party Size Updated')
        }.GetNewClosure()

        $this.EnemyCountSpinner = [UINumberSpinner]::new(
            [ATCoordinates]::new(7, 25),
            $this.EnemyCountValue,
            1
        )
        $this.EnemyCountSpinner.OnValueChanged = {
            Param(
                [UINumberSpinner]$ChangedSpinner
            )

            $Screen.RefreshSetupReadouts('Enemy Count Updated')
        }.GetNewClosure()

        [String[]]$SpeciesNames = [BattleCatalog]::GetEnemySpeciesNames()
        $this.EnemySpeciesList  = [UIList]::new(
            [ATCoordinates]::new(9, 25),
            $SpeciesNames,
            7
        )
        $this.EnemySpeciesList.OnSelectionChanged = {
            Param(
                [UIList]$ChangedList
            )

            $Screen.RefreshSetupReadouts('Enemy Species Updated')
        }.GetNewClosure()

        $this.StartBattleButton = [UIButton]::new(
            'Start Configured Battle',
            [ATCoordinates]::new(18, 5),
            {
                Param(
                    [Context]$ActionContext
                )

                $Screen.StartConfiguredBattle($ActionContext)
            }.GetNewClosure()
        )

        $this.SimulateMapTileButton = [UIButton]::new(
            'Simulate MapTile Encounter',
            [ATCoordinates]::new(20, 5),
            {
                Param(
                    [Context]$ActionContext
                )

                $Screen.StartSimulatedMapTileBattle($ActionContext)
            }.GetNewClosure()
        )

        $this.EncounterPreviewLabel = [UILabel]::new('', [ATCoordinates]::new(23, 5), [ColorLibrary]::AppleCyanLight)
        $this.PartyPreviewLabel     = [UILabel]::new('', [ATCoordinates]::new(25, 5), [ColorLibrary]::TextColor)
        $this.EnemyPreviewLabel     = [UILabel]::new('', [ATCoordinates]::new(27, 5), [ColorLibrary]::TextColor)
        $this.MapTilePreviewLabel   = [UILabel]::new('MapTile Ready (Rate: 75%, Squad 1-6)', [ATCoordinates]::new(29, 5), [ColorLibrary]::AppleYellowLight)

        $this.EncounterPagePanel.UiElementListing[0]  = [UILabel]::new('Party Size (1-4) :', [ATCoordinates]::new(5, 5), [ColorLibrary]::TextColor)
        $this.EncounterPagePanel.UiElementListing[1]  = $this.PartySizeSpinner
        $this.EncounterPagePanel.UiElementListing[2]  = [UILabel]::new('Enemy Count (1-6):', [ATCoordinates]::new(7, 5), [ColorLibrary]::TextColor)
        $this.EncounterPagePanel.UiElementListing[3]  = $this.EnemyCountSpinner
        $this.EncounterPagePanel.UiElementListing[4]  = [UILabel]::new('Enemy Species    :', [ATCoordinates]::new(9, 5), [ColorLibrary]::TextColor)
        $this.EncounterPagePanel.UiElementListing[5]  = $this.EnemySpeciesList
        $this.EncounterPagePanel.UiElementListing[6]  = $this.StartBattleButton
        $this.EncounterPagePanel.UiElementListing[7]  = $this.SimulateMapTileButton
        $this.EncounterPagePanel.UiElementListing[8]  = $this.EncounterPreviewLabel
        $this.EncounterPagePanel.UiElementListing[9]  = $this.PartyPreviewLabel
        $this.EncounterPagePanel.UiElementListing[10] = $this.EnemyPreviewLabel
        $this.EncounterPagePanel.UiElementListing[11] = $this.MapTilePreviewLabel

        # TAB 2: PARTY LOADOUT & AFFINITY RULES
        $this.CycleMemberButton = [UIButton]::new(
            'Cycle Hero',
            [ATCoordinates]::new(5, 5),
            {
                Param(
                    [Context]$ActionContext
                )

                $Screen.SelectedLoadoutMemberIndex = ($Screen.SelectedLoadoutMemberIndex + 1) % $Screen.ConfiguredParty.Count

                $Screen.RefreshLoadoutTab('Hero Selected', [ColorLibrary]::AppleCyanLight)
            }.GetNewClosure()
        )
        $this.LoadoutMemberLabel = [UILabel]::new('', [ATCoordinates]::new(5, 22), [ColorLibrary]::AppleYellowLight)

        $this.CycleAffinityButton = [UIButton]::new(
            'Cycle Affinity',
            [ATCoordinates]::new(7, 5),
            {
                Param(
                    [Context]$ActionContext
                )

                $Screen.CycleSelectedHeroAffinity()
            }.GetNewClosure()
        )
        $this.LoadoutAffinityLabel = [UILabel]::new('', [ATCoordinates]::new(7, 26), [ColorLibrary]::AppleMintLight)

        $this.ActionInventoryList = [UIList]::new(
            [ATCoordinates]::new(10, 5),
            @('Punch'),
            8
        )
        $this.PopulateActionInventoryList()

        $this.EquipSlotAButton = [UIButton]::new('Equip Slot A', [ATCoordinates]::new(10, 40), { Param([Context]$Ctx) $Screen.TryEquipSelectedActionToSlot([ActionSlot]::A) }.GetNewClosure())
        $this.EquipSlotBButton = [UIButton]::new('Equip Slot B', [ATCoordinates]::new(12, 40), { Param([Context]$Ctx) $Screen.TryEquipSelectedActionToSlot([ActionSlot]::B) }.GetNewClosure())
        $this.EquipSlotCButton = [UIButton]::new('Equip Slot C', [ATCoordinates]::new(14, 40), { Param([Context]$Ctx) $Screen.TryEquipSelectedActionToSlot([ActionSlot]::C) }.GetNewClosure())
        $this.EquipSlotDButton = [UIButton]::new('Equip Slot D', [ATCoordinates]::new(16, 40), { Param([Context]$Ctx) $Screen.TryEquipSelectedActionToSlot([ActionSlot]::D) }.GetNewClosure())

        $this.SlotALabel = [UILabel]::new('', [ATCoordinates]::new(10, 58), [ColorLibrary]::TextColor)
        $this.SlotBLabel = [UILabel]::new('', [ATCoordinates]::new(12, 58), [ColorLibrary]::TextColor)
        $this.SlotCLabel = [UILabel]::new('', [ATCoordinates]::new(14, 58), [ColorLibrary]::TextColor)
        $this.SlotDLabel = [UILabel]::new('', [ATCoordinates]::new(16, 58), [ColorLibrary]::TextColor)

        $this.CycleArmorButton = [UIButton]::new('Cycle Armor', [ATCoordinates]::new(19, 40), { Param([Context]$Ctx) $Screen.CycleHeroEquipment([EquipmentSlot]::Armor) }.GetNewClosure())
        $this.CycleAcc1Button  = [UIButton]::new('Cycle Acc 1', [ATCoordinates]::new(21, 40), { Param([Context]$Ctx) $Screen.CycleHeroEquipment([EquipmentSlot]::Accessory1) }.GetNewClosure())
        $this.CycleAcc2Button  = [UIButton]::new('Cycle Acc 2', [ATCoordinates]::new(23, 40), { Param([Context]$Ctx) $Screen.CycleHeroEquipment([EquipmentSlot]::Accessory2) }.GetNewClosure())

        $this.ArmorLabel = [UILabel]::new('', [ATCoordinates]::new(19, 58), [ColorLibrary]::TextColor)
        $this.Acc1Label  = [UILabel]::new('', [ATCoordinates]::new(21, 58), [ColorLibrary]::TextColor)
        $this.Acc2Label  = [UILabel]::new('', [ATCoordinates]::new(23, 58), [ColorLibrary]::TextColor)

        $this.EffectiveStatsLabel  = [UILabel]::new('', [ATCoordinates]::new(26, 5), [ColorLibrary]::AppleCyanLight)
        $this.LoadoutFeedbackLabel = [UILabel]::new('Select an action and equip to Slot A-D.', [ATCoordinates]::new(28, 5), [ColorLibrary]::AppleMintLight)

        $this.LoadoutPagePanel.UiElementListing[0]  = $this.CycleMemberButton
        $this.LoadoutPagePanel.UiElementListing[1]  = $this.LoadoutMemberLabel
        $this.LoadoutPagePanel.UiElementListing[2]  = $this.CycleAffinityButton
        $this.LoadoutPagePanel.UiElementListing[3]  = $this.LoadoutAffinityLabel
        $this.LoadoutPagePanel.UiElementListing[4]  = [UILabel]::new('Action Inventory (Aligned/Neutral only):', [ATCoordinates]::new(9, 5), [ColorLibrary]::TextColor)
        $this.LoadoutPagePanel.UiElementListing[5]  = $this.ActionInventoryList
        $this.LoadoutPagePanel.UiElementListing[6]  = $this.EquipSlotAButton
        $this.LoadoutPagePanel.UiElementListing[7]  = $this.SlotALabel
        $this.LoadoutPagePanel.UiElementListing[8]  = $this.EquipSlotBButton
        $this.LoadoutPagePanel.UiElementListing[9]  = $this.SlotBLabel
        $this.LoadoutPagePanel.UiElementListing[10] = $this.EquipSlotCButton
        $this.LoadoutPagePanel.UiElementListing[11] = $this.SlotCLabel
        $this.LoadoutPagePanel.UiElementListing[12] = $this.EquipSlotDButton
        $this.LoadoutPagePanel.UiElementListing[13] = $this.SlotDLabel
        $this.LoadoutPagePanel.UiElementListing[14] = $this.CycleArmorButton
        $this.LoadoutPagePanel.UiElementListing[15] = $this.ArmorLabel
        $this.LoadoutPagePanel.UiElementListing[16] = $this.CycleAcc1Button
        $this.LoadoutPagePanel.UiElementListing[17] = $this.Acc1Label
        $this.LoadoutPagePanel.UiElementListing[18] = $this.CycleAcc2Button
        $this.LoadoutPagePanel.UiElementListing[19] = $this.Acc2Label
        $this.LoadoutPagePanel.UiElementListing[20] = $this.EffectiveStatsLabel
        $this.LoadoutPagePanel.UiElementListing[21] = $this.LoadoutFeedbackLabel

        $this.TabContainer.AddTab('Encounter', $this.EncounterPagePanel)      | Out-Null
        $this.TabContainer.AddTab('Loadout & Affinity', $this.LoadoutPagePanel) | Out-Null

        # FOOTER PANEL
        $this.FooterStatusLabel = [UILabel]::new('', [ATCoordinates]::new(37, 3), [ColorLibrary]::AppleCyanLight)

        $this.FooterPanel.UiElementListing[0] = $this.FooterStatusLabel
        $this.FooterPanel.UiElementListing[1] = [UILabel]::new('[Tab/Shift+Tab] Focus  [Left/Right on Tabs] Switch Tab  [Enter/Space] Act', [ATCoordinates]::new(38, 3), [ColorLibrary]::TextColor)
        $this.FooterPanel.UiElementListing[2] = [UILabel]::new('[F1] Reset Defaults   [F2] Toggle Setup / Battle', [ATCoordinates]::new(39, 3), [ColorLibrary]::TextColor)
    }

    [Void]InitializeBattleUi() {
        $this.EnemySquadPanel   = [UIBattleEnemySquadPanel]::new()
        $this.EnemyImagePanel   = [UIBattleEnemyImagePanel]::new()
        $this.PartyMemberPanels = [UIBattlePartyMemberPanel[]]@(
            [UIBattlePartyMemberPanel]::new(0),
            [UIBattlePartyMemberPanel]::new(1),
            [UIBattlePartyMemberPanel]::new(2),
            [UIBattlePartyMemberPanel]::new(3)
        )
        $this.CommandPanel = [UIBattleCommandPanel]::new()
        $this.LogPanel     = [UIBattleLogPanel]::new()
    }

    [Void]InitializeStateHooks() {
        $this.OnEnter = {
            Param(
                [Context]$Context
            )

            Confirm-Context $Context

            [GSBattleTestScreen]$SelfState = $Context.References[[SMState]::ContextSelfState]

            Write-Host "$([ATControlSequences]::CursorHide)" -NoNewline

            $SelfState.ClearScreenSafely()
            $SelfState.IsBattleMode = $false

            $SelfState.TabContainer.Activate($Context)
            $SelfState.FooterPanel.Activate($Context)
            $SelfState.TabContainer.FocusFirst($Context)
            $SelfState.RefreshSetupReadouts('Setup Ready')

            $Context.References[[SMState]::ContextSelfState] = $SelfState
        }

        $this.OnExit = {
            Param(
                [Context]$Context
            )

            Confirm-Context $Context

            [GSBattleTestScreen]$SelfState = $Context.References[[SMState]::ContextSelfState]

            $SelfState.ClearScreenSafely()
        }

        $this.OnUpdate = {
            Param(
                [Context]$Context
            )

            Confirm-Context $Context

            [GSBattleTestScreen]$SelfState     = $Context.References[[SMState]::ContextSelfState]
            [List[ConsoleKeyInfo]]$KeysPressed = $Context.References[[SMState]::ContextKeysPressed]

            If($SelfState.IsBattleMode -EQ $true) {
                $SelfState.UpdateBattleMode($Context, $KeysPressed)
            } Else {
                $SelfState.UpdateSetupMode($Context, $KeysPressed)
            }

            $Context.References[[SMState]::ContextSelfState] = $SelfState
        }
    }

    [Void]ClearScreenSafely() {
        If([Console]::IsOutputRedirected -EQ $false) {
            Clear-Host
        }
    }

    [String]FitWidth(
        [String]$Text,
        [Int]$MaxLen
    ) {
        If([String]::IsNullOrEmpty($Text) -EQ $true) {
            Return ''
        }

        If($Text.Length -GT $MaxLen) {
            Return $Text.Substring(0, $MaxLen)
        }

        Return $Text
    }

    [Void]PopulateActionInventoryList() {
        [Dictionary[String, BattleAction]]$Catalog = [BattleCatalog]::GetActionCatalog()
        [List[String]]$Labels                     = [List[String]]::new()

        $this.InventoryActionRefList.Clear()

        Foreach($Action in $Catalog.Values) {
            $this.InventoryActionRefList.Add($Action)

            [String]$SchoolTag = [BattleAction]::IsNeutralSchool($Action.Type) ? 'Neutral' : "$($Action.Type)".Replace('Elemental', '')
            [String]$Glyph     = [BattleAction]::GetTypeGlyph($Action.Type)

            $Labels.Add($this.FitWidth("$($Glyph) $($Action.Name) [$($SchoolTag)]", 30))
        }

        $this.ActionInventoryList.SetItems($Labels.ToArray())
    }

    [Void]RefreshSetupReadouts(
        [String]$StatusNote
    ) {
        [Int]$PartyCount     = $this.PartySizeValue.Value
        [Int]$EnemyCount     = $this.EnemyCountValue.Value
        [String]$SpeciesName = $this.EnemySpeciesList.GetSelectedLabel()

        If([String]::IsNullOrEmpty($SpeciesName) -EQ $true) {
            $SpeciesName = 'Bat'
        }

        $this.EncounterPreviewLabel.SetText($this.FitWidth("Matchup: $($PartyCount) Heroes vs $($EnemyCount)x $($SpeciesName)", 70))

        [List[String]]$HeroTags = [List[String]]::new()

        For([Int]$Idx = 0; $Idx -LT $PartyCount; $Idx++) {
            [PlayerEntity]$Hero = $this.ConfiguredParty[$Idx]

            $HeroTags.Add("$($Hero.Name)($("$($Hero.Affinity)".Replace('Elemental', '')))")
        }

        $this.PartyPreviewLabel.SetText($this.FitWidth("Party  : $($HeroTags -JOIN ', ')", 70))

        [Hashtable]$SpeciesTable = [BattleCatalog]::GetEnemySpeciesTable()

        If($SpeciesTable.ContainsKey($SpeciesName) -EQ $true) {
            [Hashtable]$Spec   = $SpeciesTable[$SpeciesName]
            [Int[]]$Stats      = [Int[]]$Spec['Stats']
            [String]$Affinity  = "$($Spec['Affinity'])".Replace('Elemental', '')

            $this.EnemyPreviewLabel.SetText($this.FitWidth("Enemy  : $($SpeciesName) [$($Affinity)] HP:$($Stats[0]) ATK:$($Stats[2]) SPD:$($Stats[6])", 70))
        }

        $this.RefreshLoadoutTab('', $null)
        $this.FooterStatusLabel.SetText($this.FitWidth("Mode: Setup | $($StatusNote)", 74))
    }

    [Void]RefreshLoadoutTab(
        [String]$FeedbackMessage,
        [TrueColor]$FeedbackColor
    ) {
        [PlayerEntity]$Hero = $this.ConfiguredParty[$this.SelectedLoadoutMemberIndex]

        $this.LoadoutMemberLabel.SetText($this.FitWidth("$($Hero.Name) ($($this.SelectedLoadoutMemberIndex + 1)/$($this.ConfiguredParty.Count))", 30))
        $this.LoadoutAffinityLabel.SetText($this.FitWidth("Affinity: $("$($Hero.Affinity)".Replace('Elemental', ''))", 30))

        [BattleAction]$ActA = $Hero.ActionListing[[ActionSlot]::A] -AS [BattleAction]
        [BattleAction]$ActB = $Hero.ActionListing[[ActionSlot]::B] -AS [BattleAction]
        [BattleAction]$ActC = $Hero.ActionListing[[ActionSlot]::C] -AS [BattleAction]
        [BattleAction]$ActD = $Hero.ActionListing[[ActionSlot]::D] -AS [BattleAction]

        $this.SlotALabel.SetText($this.FitWidth((($null -NE $ActA) ? $ActA.Name : '(Empty)'), 19))
        $this.SlotBLabel.SetText($this.FitWidth((($null -NE $ActB) ? $ActB.Name : '(Empty)'), 19))
        $this.SlotCLabel.SetText($this.FitWidth((($null -NE $ActC) ? $ActC.Name : '(Empty)'), 19))
        $this.SlotDLabel.SetText($this.FitWidth((($null -NE $ActD) ? $ActD.Name : '(Empty)'), 19))

        [BattleEquipment]$Armor = $Hero.EquipmentListing[[EquipmentSlot]::Armor] -AS [BattleEquipment]
        [BattleEquipment]$Acc1  = $Hero.EquipmentListing[[EquipmentSlot]::Accessory1] -AS [BattleEquipment]
        [BattleEquipment]$Acc2  = $Hero.EquipmentListing[[EquipmentSlot]::Accessory2] -AS [BattleEquipment]

        $this.ArmorLabel.SetText($this.FitWidth((($null -NE $Armor) ? $Armor.Name : '(None)'), 19))
        $this.Acc1Label.SetText($this.FitWidth((($null -NE $Acc1) ? $Acc1.Name : '(None)'), 19))
        $this.Acc2Label.SetText($this.FitWidth((($null -NE $Acc2) ? $Acc2.Name : '(None)'), 19))

        [String]$StatsSummary = "ATK:$($Hero.GetEffectiveStat([StatId]::Attack)) DEF:$($Hero.GetEffectiveStat([StatId]::Defense)) MAT:$($Hero.GetEffectiveStat([StatId]::MagicAttack)) MDF:$($Hero.GetEffectiveStat([StatId]::MagicDefense)) SPD:$($Hero.GetEffectiveStat([StatId]::Speed)) LCK:$($Hero.GetEffectiveStat([StatId]::Luck)) ACC:$($Hero.GetEffectiveStat([StatId]::Accuracy))"

        $this.EffectiveStatsLabel.SetText($this.FitWidth($StatsSummary, 70))

        If([String]::IsNullOrEmpty($FeedbackMessage) -EQ $false) {
            $this.LoadoutFeedbackLabel.SetText($this.FitWidth($FeedbackMessage, 70))

            If($null -NE $FeedbackColor) {
                $this.LoadoutFeedbackLabel.SetActiveColor($FeedbackColor)
            }
        }
    }

    [Void]CycleSelectedHeroAffinity() {
        [PlayerEntity]$Hero             = $this.ConfiguredParty[$this.SelectedLoadoutMemberIndex]
        [BattleActionType[]]$Order      = [GSBattleTestScreen]::AffinityCycleOrder
        [Int]$CurrentIdx                = [Array]::IndexOf($Order, $Hero.Affinity)
        [Int]$NextIdx                   = ($CurrentIdx -LT 0) ? 0 : (($CurrentIdx + 1) % $Order.Length)
        [BattleActionType]$NewAffinity  = $Order[$NextIdx]

        $Hero.SetAffinity($NewAffinity)
        $this.RefreshLoadoutTab("Affinity -> $("$($NewAffinity)".Replace('Elemental', '')) (disjoint actions cleared)", [ColorLibrary]::AppleYellowLight)
        $this.RefreshSetupReadouts('Affinity Updated')
    }

    [Void]TryEquipSelectedActionToSlot(
        [ActionSlot]$Slot
    ) {
        [Int]$SelectedIdx = $this.ActionInventoryList.SelectedIndex

        If(($SelectedIdx -LT 0) -OR ($SelectedIdx -GE $this.InventoryActionRefList.Count)) {
            Return
        }

        [PlayerEntity]$Hero   = $this.ConfiguredParty[$this.SelectedLoadoutMemberIndex]
        [BattleAction]$Action = $this.InventoryActionRefList[$SelectedIdx]

        If($Hero.EquipAction($Slot, $Action) -EQ $true) {
            $this.RefreshLoadoutTab("Equipped $($Action.Name) to Slot $($Slot).", [ColorLibrary]::BattleHpSafe)
        } Else {
            [String]$ActSchool  = "$($Action.Type)".Replace('Elemental', '')
            [String]$HeroSchool = "$($Hero.Affinity)".Replace('Elemental', '')

            $this.RefreshLoadoutTab("Blocked: $($Action.Name) ($($ActSchool)) is disjoint from $($Hero.Name) ($($HeroSchool))!", [ColorLibrary]::BattleHpDanger)
        }
    }

    [Void]CycleHeroEquipment(
        [EquipmentSlot]$Slot
    ) {
        [PlayerEntity]$Hero                     = $this.ConfiguredParty[$this.SelectedLoadoutMemberIndex]
        [List[BattleEquipment]]$Candidates      = $Hero.ItemInventory.GetEquipmentForSlot($Slot)

        If($Candidates.Count -EQ 0) {
            Return
        }

        [BattleEquipment]$Current = $Hero.EquipmentListing[$Slot] -AS [BattleEquipment]
        [Int]$NextIdx             = 0

        If($null -NE $Current) {
            For([Int]$Idx = 0; $Idx -LT $Candidates.Count; $Idx++) {
                If($Candidates[$Idx].Id -EQ $Current.Id) {
                    $NextIdx = ($Idx + 1) % $Candidates.Count

                    Break
                }
            }
        }

        [BattleEquipment]$Chosen = $Candidates[$NextIdx]

        $Hero.EquipItem($Slot, $Chosen) | Out-Null
        $this.RefreshLoadoutTab("Equipped $($Chosen.Name) ($($Chosen.GetSummaryText()))", [ColorLibrary]::AppleCyanLight)
    }

    [Void]ResetSetupDefaults(
        [Context]$Context
    ) {
        $this.ConfiguredParty            = [BattleCatalog]::CreatePartyPreset(4)
        $this.SelectedLoadoutMemberIndex = 0

        $this.PartySizeSpinner.SetValue(4)
        $this.EnemyCountSpinner.SetValue(3)
        $this.EnemySpeciesList.SelectIndex(0)
        $this.RefreshSetupReadouts('Defaults Restored')
    }

    [List[PlayerEntity]]BuildBattleParty() {
        [Int]$PartyCount             = $this.PartySizeValue.Value
        [List[PlayerEntity]]$Party   = [List[PlayerEntity]]::new()

        For([Int]$Idx = 0; $Idx -LT $PartyCount; $Idx++) {
            [PlayerEntity]$Hero = $this.ConfiguredParty[$Idx]

            $Hero.ResetForBattle()
            $Party.Add($Hero)
        }

        Return $Party
    }

    [Void]StartConfiguredBattle(
        [Context]$Context
    ) {
        [String]$SpeciesName = $this.EnemySpeciesList.GetSelectedLabel()

        If([String]::IsNullOrEmpty($SpeciesName) -EQ $true) {
            $SpeciesName = 'Bat'
        }

        [List[PlayerEntity]]$Party = $this.BuildBattleParty()
        [List[EnemyEntity]]$Squad  = [BattleCatalog]::CreateEnemySquad(
            $SpeciesName,
            $this.EnemyCountValue.Value,
            $this.EnemyImagePanel.GetImageOrigin()
        )

        $this.EnterBattleMode($Party, $Squad, $Context)
    }

    [Void]StartSimulatedMapTileBattle(
        [Context]$Context
    ) {
        [Boolean]$Triggered = $this.TestMapTile.CheckBattleStep()
        [List[EnemyEntity]]$Squad = $this.TestMapTile.GenerateEncounterSquad($this.EnemyImagePanel.GetImageOrigin())
        [String]$SpeciesName      = ($Squad.Count -GT 0) ? $Squad[0].SpeciesName : 'Bat'
        [String]$RollText         = $Triggered ? 'HIT' : 'FORCED TEST'

        $this.MapTilePreviewLabel.SetText($this.FitWidth("Last MapTile Roll ($($RollText)): $($Squad.Count)x $($SpeciesName)", 70))

        [List[PlayerEntity]]$Party = $this.BuildBattleParty()

        $this.EnterBattleMode($Party, $Squad, $Context)
    }

    [Void]EnterBattleMode(
        [List[PlayerEntity]]$Party,
        [List[EnemyEntity]]$Squad,
        [Context]$Context
    ) {
        If($this.TabContainer.IsActive() -EQ $true) {
            $this.TabContainer.Deactivate($Context)
        }

        If($this.FooterPanel.IsActive() -EQ $true) {
            $this.FooterPanel.Deactivate($Context)
        }

        $this.ClearScreenSafely()
        $this.BattleManager.StartBattle($Party, $Squad)

        $this.IsBattleMode          = $true
        $this.ActivePartyPanelCount = [Math]::Min(4, $Party.Count)

        $this.EnemySquadPanel.Activate($Context)
        $this.EnemyImagePanel.Activate($Context)
        $this.CommandPanel.BindManager($this.BattleManager)
        $this.CommandPanel.Activate($Context)
        $this.LogPanel.Activate($Context)

        For([Int]$Idx = 0; $Idx -LT 4; $Idx++) {
            [UIBattlePartyMemberPanel]$Card = $this.PartyMemberPanels[$Idx]

            If($Idx -LT $this.ActivePartyPanelCount) {
                $Card.BindMember($Party[$Idx])
                $Card.Activate($Context)
                $Card.SetAllElementsDirty()
            } Else {
                $Card.BindMember($null)

                If($Card.IsActive() -EQ $true) {
                    $Card.Deactivate($Context)
                }
            }
        }

        $this.EnemySquadPanel.SetAllElementsDirty()
        $this.EnemyImagePanel.SetAllElementsDirty()
        $this.LogPanel.LastSyncedLogCount = -1
        $this.LogPanel.SetAllElementsDirty()
        $this.SyncBattlePanels($Context)
    }

    [Void]ExitBattleMode(
        [Context]$Context
    ) {
        If($this.EnemySquadPanel.IsActive() -EQ $true) {
            $this.EnemySquadPanel.Deactivate($Context)
        }

        If($this.EnemyImagePanel.IsActive() -EQ $true) {
            $this.EnemyImagePanel.Deactivate($Context)
        }

        If($this.CommandPanel.IsActive() -EQ $true) {
            $this.CommandPanel.Deactivate($Context)
        }

        If($this.LogPanel.IsActive() -EQ $true) {
            $this.LogPanel.Deactivate($Context)
        }

        For([Int]$Idx = 0; $Idx -LT 4; $Idx++) {
            If($this.PartyMemberPanels[$Idx].IsActive() -EQ $true) {
                $this.PartyMemberPanels[$Idx].Deactivate($Context)
            }
        }

        $this.IsBattleMode = $false

        $this.ClearScreenSafely()
        $this.TabContainer.Activate($Context)
        $this.FooterPanel.Activate($Context)
        $this.TabContainer.FocusFirst($Context)
        $this.RefreshSetupReadouts('Returned from Battle')
    }

    [Void]SyncBattlePanels(
        [Context]$Context
    ) {
        $this.EnemySquadPanel.SyncWithManager($this.BattleManager)
        $this.EnemyImagePanel.SyncWithManager($this.BattleManager)
        $this.LogPanel.SyncWithManager($this.BattleManager)

        For([Int]$Idx = 0; $Idx -LT $this.ActivePartyPanelCount; $Idx++) {
            $this.PartyMemberPanels[$Idx].SyncWithManager($this.BattleManager)
        }

        $this.CommandPanel.SyncWithManager($this.BattleManager, $Context)
    }

    [Void]UpdateSetupMode(
        [Context]$Context,
        [List[ConsoleKeyInfo]]$KeysPressed
    ) {
        [List[ConsoleKeyInfo]]$PanelKeys = [List[ConsoleKeyInfo]]::new()

        If($null -NE $KeysPressed) {
            Foreach($KeyInfo in $KeysPressed) {
                If($KeyInfo.Key -EQ [ConsoleKey]::F1) {
                    $this.ResetSetupDefaults($Context)
                } Elseif($KeyInfo.Key -EQ [ConsoleKey]::F2) {
                    $this.StartConfiguredBattle($Context)

                    Return
                } Elseif($KeyInfo.Key -EQ [ConsoleKey]::Tab) {
                    If($this.TabContainer.IsActive() -EQ $true) {
                        If(($KeyInfo.Modifiers -BAND [ConsoleModifiers]::Shift) -EQ [ConsoleModifiers]::Shift) {
                            $this.TabContainer.FocusPrevious($Context)
                        } Else {
                            $this.TabContainer.FocusNext($Context)
                        }
                    }
                } Else {
                    $PanelKeys.Add($KeyInfo)
                }
            }

            $Context.References[[SMState]::ContextKeysPressed] = $PanelKeys
        }

        $this.TabContainer.Update($Context)

        If($this.IsBattleMode -EQ $true) {
            If($null -NE $KeysPressed) {
                $Context.References[[SMState]::ContextKeysPressed] = $KeysPressed
            }

            Return
        }

        $this.FooterPanel.Update($Context)

        If($null -NE $KeysPressed) {
            $Context.References[[SMState]::ContextKeysPressed] = $KeysPressed
        }

        Write-Host "$([ATControlSequences]::DrawOptimizeOn)" -NoNewline
        $this.TabContainer.Draw()
        $this.FooterPanel.Draw()
        Write-Host "$([ATControlSequences]::DrawOptimizeOff)" -NoNewline
    }

    [Void]UpdateBattleMode(
        [Context]$Context,
        [List[ConsoleKeyInfo]]$KeysPressed
    ) {
        [List[ConsoleKeyInfo]]$BattleKeys = [List[ConsoleKeyInfo]]::new()
        [String]$CurrentBattleState       = $this.BattleManager.GetCurrentStateName()

        If($null -NE $KeysPressed) {
            Foreach($KeyInfo in $KeysPressed) {
                If($KeyInfo.Key -EQ [ConsoleKey]::F2) {
                    $this.ExitBattleMode($Context)

                    Return
                } Elseif((($CurrentBattleState -EQ [SMBattleStateMachine]::StateVictory) -OR ($CurrentBattleState -EQ [SMBattleStateMachine]::StateDefeat)) -AND ($KeyInfo.Key -EQ [ConsoleKey]::Enter)) {
                    $this.ExitBattleMode($Context)

                    Return
                } Elseif(($CurrentBattleState -EQ [SMBattleStateMachine]::StatePlayerInput) -AND (($KeyInfo.Key -EQ [ConsoleKey]::Backspace) -OR ($KeyInfo.Key -EQ [ConsoleKey]::Escape))) {
                    $this.BattleManager.CancelPreviousInput() | Out-Null
                } Else {
                    $BattleKeys.Add($KeyInfo)
                }
            }

            $Context.References[[SMState]::ContextKeysPressed] = $BattleKeys
        }

        $this.BattleManager.Update($Context)
        $this.CommandPanel.SyncWithManager($this.BattleManager, $Context)
        $this.CommandPanel.Update($Context)
        $this.SyncBattlePanels($Context)

        $this.EnemySquadPanel.Update($Context)
        $this.EnemyImagePanel.Update($Context)
        $this.LogPanel.Update($Context)

        For([Int]$Idx = 0; $Idx -LT $this.ActivePartyPanelCount; $Idx++) {
            $this.PartyMemberPanels[$Idx].Update($Context)
        }

        If($null -NE $KeysPressed) {
            $Context.References[[SMState]::ContextKeysPressed] = $KeysPressed
        }

        Write-Host "$([ATControlSequences]::DrawOptimizeOn)" -NoNewline
        $this.EnemySquadPanel.Draw()
        $this.EnemyImagePanel.Draw()

        For([Int]$Idx = 0; $Idx -LT $this.ActivePartyPanelCount; $Idx++) {
            $this.PartyMemberPanels[$Idx].Draw()
        }

        $this.CommandPanel.Draw()
        $this.LogPanel.Draw()
        Write-Host "$([ATControlSequences]::DrawOptimizeOff)" -NoNewline
    }
}
