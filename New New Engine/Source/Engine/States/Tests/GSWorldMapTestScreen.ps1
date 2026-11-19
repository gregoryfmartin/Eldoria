using namespace System
using namespace System.Collections.Generic

Set-StrictMode -Version Latest





###############################################################################
#
# GS WORLD MAP TEST SCREEN
#
# FOUR-MODE EXPLORATION STATE INTEGRATING PROCEDURAL WORLD GENERATION, 2.5D
# BIOME/POI SCENE NAVIGATION, MODAL RING-SCALED TOWN SERVICES, MULTI-FLOOR
# CAVE/DUNGEON WARPING, AND TURN-BASED NVN RANDOM ENCOUNTER COMBAT.
#
###############################################################################

Class GSWorldMapTestScreen : SMState {
    [String]$CurrentMode
    [Boolean]$IsTownOpen
    [WorldMapSizePreset]$SelectedSizePreset
    [ClampableInt]$SeedValue
    [ClampableInt]$GenerationProgress
    [WorldGenerator]$WorldGenerator
    [WorldMap]$World
    [WorldMap]$CurrentMap
    [Int]$CurrentRow
    [Int]$CurrentColumn
    [List[PlayerEntity]]$Party
    [BattleManager]$BattleManager

    # SETUP MODE CONTROLS
    [UIPanel]$SetupPanel
    [UIRadioButton]$SmallSizeRadio
    [UIRadioButton]$NormalSizeRadio
    [UIRadioButton]$LargeSizeRadio
    [UIRadioButton]$ColossalSizeRadio
    [UINumberSpinner]$SeedSpinner
    [UIButton]$RandomSeedButton
    [UIButton]$StartGenerateButton
    [UILabel]$SetupPreviewLabel
    [UILabel]$SetupPartyLabel
    [UILabel]$SetupStatusLabel

    # GENERATING MODE CONTROLS
    [UIPanel]$GeneratingPanel
    [UILabel]$GeneratingHeaderLabel
    [UIProgressBar]$GeneratingProgressBar
    [UILabel]$GeneratingPhaseLabel
    [UILabel]$GeneratingStatusLabel

    # NAVIGATION & TOWN MODE PANELS
    [UIWorldStatusBarPanel]$StatusBarPanel
    [UIScenePanel]$ScenePanel
    [UIWorldMessagePanel]$MessagePanel
    [UITownOverlayPanel]$TownOverlayPanel

    # BATTLE MODE PANELS
    [UIBattleEnemySquadPanel]$EnemySquadPanel
    [UIBattleEnemyImagePanel]$EnemyImagePanel
    [UIBattlePartyMemberPanel[]]$PartyMemberPanels
    [UIBattleCommandPanel]$CommandPanel
    [UIBattleLogPanel]$LogPanel
    [Int]$ActivePartyPanelCount

    GSWorldMapTestScreen() : base('GSWorldMapTestScreen') {
        $this.CurrentMode           = 'Setup'
        $this.IsTownOpen            = $false
        $this.SelectedSizePreset    = [WorldMapSizePreset]::Normal
        $this.SeedValue             = [ClampableInt]::new(1337, 1, 99999)
        $this.GenerationProgress    = [ClampableInt]::new(0, 0, 100)
        $this.WorldGenerator        = [WorldGenerator]::new()
        $this.World                 = $null
        $this.CurrentMap            = $null
        $this.CurrentRow            = 0
        $this.CurrentColumn         = 0
        $this.Party                 = $this.CreateAdventureParty()
        $this.BattleManager         = [BattleManager]::new()
        $this.ActivePartyPanelCount = 0

        $this.InitializeSetupUi()
        $this.InitializeGeneratingUi()
        $this.InitializeNavigationUi()
        $this.InitializeBattleUi()
        $this.InitializeStateHooks()
        $this.RefreshSetupReadouts('Ready to generate world')
    }

    [List[PlayerEntity]]CreateAdventureParty() {
        [List[PlayerEntity]]$NewParty = [BattleCatalog]::CreatePartyPreset(4)

        Foreach($Hero in $NewParty) {
            $Hero.ItemInventory.EquipmentItems.Clear()

            Foreach($SlotKey in $Hero.EquipmentListing.Keys) {
                [BattleEquipment]$Gear = $Hero.EquipmentListing[$SlotKey] -AS [BattleEquipment]

                If($null -NE $Gear) {
                    $Hero.ItemInventory.AddEquipment($Gear)
                }
            }

            $Hero.ActionInventory.Listing.Clear()

            Foreach($SlotKey in $Hero.ActionListing.Keys) {
                [BattleAction]$Act = $Hero.ActionListing[$SlotKey] -AS [BattleAction]

                If($null -NE $Act) {
                    $Hero.ActionInventory.Add($Act) | Out-Null
                }
            }
        }

        If($NewParty.Count -GT 0) {
            $NewParty[0].CurrentGold = 250
        }

        Return $NewParty
    }

    [Void]InitializeSetupUi() {
        [GSWorldMapTestScreen]$Screen = $this

        $this.SetupPanel             = [UIPanel]::new()
        $this.SetupPanel.LeftTop     = [ATCoordinates]::new(3, 5)
        $this.SetupPanel.RightBottom = [ATCoordinates]::new(34, 75)
        $this.SetupPanel.UpdateDimensions()
        $this.SetupPanel.SetupTitle('World Map Setup', [ColorLibrary]::TextColor)

        $this.SmallSizeRadio    = [UIRadioButton]::new('Small    (40x40   - 3 Towns, 4 Caves, 3 Dungeons)', [ATCoordinates]::new(7, 10), 'WorldSizePreset', $false)
        $this.NormalSizeRadio   = [UIRadioButton]::new('Normal   (60x60   - 5 Towns, 7 Caves, 5 Dungeons)', [ATCoordinates]::new(9, 10), 'WorldSizePreset', $true)
        $this.LargeSizeRadio    = [UIRadioButton]::new('Large    (100x100 - 9 Towns, 14 Caves, 10 Dungeons)', [ATCoordinates]::new(11, 10), 'WorldSizePreset', $false)
        $this.ColossalSizeRadio = [UIRadioButton]::new('Colossal (250x250 - 22 Towns, 35 Caves, 25 Dungeons)', [ATCoordinates]::new(13, 10), 'WorldSizePreset', $false)

        $this.SmallSizeRadio.OnSelect = {
            Param(
                [UIRadioButton]$Radio
            )

            $Screen.SelectedSizePreset = [WorldMapSizePreset]::Small
            $Screen.RefreshSetupReadouts('Selected Small (40x40)')
        }.GetNewClosure()

        $this.NormalSizeRadio.OnSelect = {
            Param(
                [UIRadioButton]$Radio
            )

            $Screen.SelectedSizePreset = [WorldMapSizePreset]::Normal
            $Screen.RefreshSetupReadouts('Selected Normal (60x60)')
        }.GetNewClosure()

        $this.LargeSizeRadio.OnSelect = {
            Param(
                [UIRadioButton]$Radio
            )

            $Screen.SelectedSizePreset = [WorldMapSizePreset]::Large
            $Screen.RefreshSetupReadouts('Selected Large (100x100)')
        }.GetNewClosure()

        $this.ColossalSizeRadio.OnSelect = {
            Param(
                [UIRadioButton]$Radio
            )

            $Screen.SelectedSizePreset = [WorldMapSizePreset]::Colossal
            $Screen.RefreshSetupReadouts('Selected Colossal (250x250)')
        }.GetNewClosure()

        $this.SeedSpinner                = [UINumberSpinner]::new([ATCoordinates]::new(16, 28), $this.SeedValue, 1)
        $this.SeedSpinner.OnValueChanged = {
            Param(
                [UINumberSpinner]$ChangedSpinner
            )

            $Screen.RefreshSetupReadouts("Seed set to $($ChangedSpinner.CurrentValue)")
        }.GetNewClosure()

        $this.RandomSeedButton = [UIButton]::new(
            'Random Seed',
            [ATCoordinates]::new(16, 42),
            {
                Param(
                    [Context]$ActionContext
                )

                [Int]$RandSeed = Get-Random -Minimum 1 -Maximum 99999

                $Screen.SeedSpinner.SetValue($RandSeed)
                $Screen.RefreshSetupReadouts("Randomized seed: $($RandSeed)")
            }.GetNewClosure()
        )

        $this.StartGenerateButton = [UIButton]::new(
            'Start World Generation',
            [ATCoordinates]::new(19, 10),
            {
                Param(
                    [Context]$ActionContext
                )

                $Screen.StartWorldGeneration($ActionContext)
            }.GetNewClosure()
        )

        $this.SetupPreviewLabel = [UILabel]::new('', [ATCoordinates]::new(22, 8), [ColorLibrary]::AppleCyanLight)
        $this.SetupPartyLabel   = [UILabel]::new('', [ATCoordinates]::new(24, 8), [ColorLibrary]::AppleYellowLight)
        $this.SetupStatusLabel  = [UILabel]::new('', [ATCoordinates]::new(31, 8), [ColorLibrary]::AppleMintLight)

        $this.SetupPanel.UiElementListing[0]  = [UILabel]::new('Choose World Size Preset:', [ATCoordinates]::new(5, 8), [ColorLibrary]::AppleYellowLight)
        $this.SetupPanel.UiElementListing[1]  = $this.SmallSizeRadio
        $this.SetupPanel.UiElementListing[2]  = $this.NormalSizeRadio
        $this.SetupPanel.UiElementListing[3]  = $this.LargeSizeRadio
        $this.SetupPanel.UiElementListing[4]  = $this.ColossalSizeRadio
        $this.SetupPanel.UiElementListing[5]  = [UILabel]::new('World Seed (1-99999):', [ATCoordinates]::new(16, 8), [ColorLibrary]::TextColor)
        $this.SetupPanel.UiElementListing[6]  = $this.SeedSpinner
        $this.SetupPanel.UiElementListing[7]  = $this.RandomSeedButton
        $this.SetupPanel.UiElementListing[8]  = $this.StartGenerateButton
        $this.SetupPanel.UiElementListing[9]  = $this.SetupPreviewLabel
        $this.SetupPanel.UiElementListing[10] = $this.SetupPartyLabel
        $this.SetupPanel.UiElementListing[11] = [UILabel]::new('Legend: Green Border = Open Exit | Red Border = Blocked Exit', [ATCoordinates]::new(26, 8), [ColorLibrary]::TextColor)
        $this.SetupPanel.UiElementListing[12] = [UILabel]::new('[Tab/Shift+Tab] Focus | [Left/Right] Seed | [Enter/Space] Act | [F1] Quick Start', [ATCoordinates]::new(28, 8), [ColorLibrary]::AppleCyanLight)
        $this.SetupPanel.UiElementListing[13] = $this.SetupStatusLabel
    }

    [Void]InitializeGeneratingUi() {
        $this.GeneratingPanel             = [UIPanel]::new()
        $this.GeneratingPanel.LeftTop     = [ATCoordinates]::new(10, 10)
        $this.GeneratingPanel.RightBottom = [ATCoordinates]::new(21, 70)
        $this.GeneratingPanel.UpdateDimensions()
        $this.GeneratingPanel.SetupTitle('Generating World', [ColorLibrary]::AppleCyanLight)

        $this.GeneratingHeaderLabel = [UILabel]::new('', [ATCoordinates]::new(12, 13), [ColorLibrary]::AppleYellowLight)
        $this.GeneratingProgressBar = [UIProgressBar]::new([ATCoordinates]::new(14, 13), $this.GenerationProgress, 44, $true, [ColorLibrary]::UIProgressBarFilled)
        $this.GeneratingPhaseLabel  = [UILabel]::new('Phase: Idle', [ATCoordinates]::new(16, 13), [ColorLibrary]::AppleCyanLight)
        $this.GeneratingStatusLabel = [UILabel]::new('Preparing world generator...', [ATCoordinates]::new(18, 13), [ColorLibrary]::UILabelActive)

        $this.GeneratingPanel.UiElementListing[0] = $this.GeneratingHeaderLabel
        $this.GeneratingPanel.UiElementListing[1] = $this.GeneratingProgressBar
        $this.GeneratingPanel.UiElementListing[2] = $this.GeneratingPhaseLabel
        $this.GeneratingPanel.UiElementListing[3] = $this.GeneratingStatusLabel
    }

    [Void]InitializeNavigationUi() {
        $this.StatusBarPanel   = [UIWorldStatusBarPanel]::new()
        $this.ScenePanel       = [UIScenePanel]::new()
        $this.MessagePanel     = [UIWorldMessagePanel]::new()
        $this.TownOverlayPanel = [UITownOverlayPanel]::new()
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

            [GSWorldMapTestScreen]$SelfState = $Context.References[[SMState]::ContextSelfState]

            Write-Host "$([ATControlSequences]::CursorHide)" -NoNewline

            $SelfState.ClearScreenSafely()
            $SelfState.EnterSetupMode($Context)

            $Context.References[[SMState]::ContextSelfState] = $SelfState
        }

        $this.OnExit = {
            Param(
                [Context]$Context
            )

            Confirm-Context $Context

            [GSWorldMapTestScreen]$SelfState = $Context.References[[SMState]::ContextSelfState]

            $SelfState.ClearScreenSafely()
        }

        $this.OnUpdate = {
            Param(
                [Context]$Context
            )

            Confirm-Context $Context

            [GSWorldMapTestScreen]$SelfState   = $Context.References[[SMState]::ContextSelfState]
            [List[ConsoleKeyInfo]]$KeysPressed = $Context.References[[SMState]::ContextKeysPressed]

            If($SelfState.CurrentMode -EQ 'Setup') {
                $SelfState.UpdateSetupMode($Context, $KeysPressed)
            } Elseif($SelfState.CurrentMode -EQ 'Generating') {
                $SelfState.UpdateGeneratingMode($Context)
            } Elseif($SelfState.CurrentMode -EQ 'Navigation') {
                $SelfState.UpdateNavigationMode($Context, $KeysPressed)
            } Elseif($SelfState.CurrentMode -EQ 'Battle') {
                $SelfState.UpdateBattleMode($Context, $KeysPressed)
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

    [Void]RefreshSetupReadouts(
        [String]$StatusText
    ) {
        [Int]$SizeVal        = [Int]$this.SelectedSizePreset
        [Int]$SeedVal        = $this.SeedValue.Value
        [Int]$PartyGold      = ($this.Party.Count -GT 0) ? $this.Party[0].CurrentGold : 0
        [List[String]]$Names = [List[String]]::new()

        Foreach($Hero in $this.Party) {
            $Names.Add($Hero.Name)
        }

        $this.SetupPreviewLabel.SetText($this.FitWidth("Selection: $($this.SelectedSizePreset) ($($SizeVal)x$($SizeVal)) | Seed: $($SeedVal)", 64))
        $this.SetupPartyLabel.SetText($this.FitWidth("Party: $($Names -JOIN ', ') | Starting Gold: $($PartyGold)G", 64))
        $this.SetupStatusLabel.SetText($this.FitWidth("Status: $($StatusText)", 64))
    }

    [Void]DeactivateAllModes(
        [Context]$Context
    ) {
        If($this.SetupPanel.IsActive() -EQ $true) {
            $this.SetupPanel.Deactivate($Context)
        }

        If($this.GeneratingPanel.IsActive() -EQ $true) {
            $this.GeneratingPanel.Deactivate($Context)
        }

        If($this.TownOverlayPanel.IsActive() -EQ $true) {
            $this.TownOverlayPanel.Deactivate($Context)
        }

        If($this.StatusBarPanel.IsActive() -EQ $true) {
            $this.StatusBarPanel.Deactivate($Context)
        }

        If($this.ScenePanel.IsActive() -EQ $true) {
            $this.ScenePanel.Deactivate($Context)
        }

        If($this.MessagePanel.IsActive() -EQ $true) {
            $this.MessagePanel.Deactivate($Context)
        }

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
    }

    [Void]EnterSetupMode(
        [Context]$Context
    ) {
        $this.DeactivateAllModes($Context)
        $this.ClearScreenSafely()

        $this.CurrentMode = 'Setup'
        $this.IsTownOpen  = $false

        $this.SetupPanel.Activate($Context)
        $this.SetupPanel.FocusFirst($Context)
        $this.SetupPanel.SetAllElementsDirty()
        $this.RefreshSetupReadouts('Configure world size and seed')
    }

    [Void]StartWorldGeneration(
        [Context]$Context
    ) {
        $this.DeactivateAllModes($Context)
        $this.ClearScreenSafely()

        $this.Party              = $this.CreateAdventureParty()
        $this.WorldGenerator     = [WorldGenerator]::new()
        $this.GenerationProgress = [ClampableInt]::new(0, 0, 100)
        $this.CurrentMode        = 'Generating'
        $this.IsTownOpen         = $false

        $this.GeneratingProgressBar.BindValue($this.GenerationProgress)
        $this.WorldGenerator.StartGeneration($this.SelectedSizePreset, $this.SeedValue.Value, $this.GenerationProgress)

        [Int]$Dim = [Int]$this.SelectedSizePreset
        $this.GeneratingHeaderLabel.SetText($this.FitWidth("Preset: $($this.SelectedSizePreset) ($($Dim)x$($Dim)) | Seed: $($this.SeedValue.Value)", 54))
        $this.GeneratingPhaseLabel.SetText("Phase: $($this.WorldGenerator.Phase)")
        $this.GeneratingStatusLabel.SetText($this.FitWidth($this.WorldGenerator.StatusText, 54))

        $this.GeneratingPanel.Activate($Context)
        $this.GeneratingPanel.SetAllElementsDirty()
    }

    [Void]EnterNavigationMode(
        [Context]$Context
    ) {
        $this.DeactivateAllModes($Context)
        $this.ClearScreenSafely()

        $this.World       = $this.WorldGenerator.World
        $this.CurrentMap  = $this.World
        $this.CurrentMode = 'Navigation'
        $this.IsTownOpen  = $false

        If($null -NE $this.World) {
            $this.CurrentRow    = $this.World.SpawnRow
            $this.CurrentColumn = $this.World.SpawnColumn
        } Else {
            $this.CurrentRow    = 0
            $this.CurrentColumn = 0
        }

        $this.StatusBarPanel.Activate($Context)
        $this.ScenePanel.Activate($Context)
        $this.MessagePanel.Activate($Context)
        $this.MessagePanel.ClearMessages()

        $this.SyncNavigationPanels()
        $this.StatusBarPanel.SetAllElementsDirty()
        $this.ScenePanel.SetAllElementsDirty()
        $this.MessagePanel.SetAllElementsDirty()

        [MapTile]$SpawnTile = $this.GetCurrentTile()
        [String]$TownTitle  = (($null -NE $SpawnTile) -AND ([String]::IsNullOrEmpty($SpawnTile.PoiName) -EQ $false)) ? $SpawnTile.PoiName : 'Starter Town'

        $this.MessagePanel.PushMessage("World ready ($($this.SelectedSizePreset), Seed $($this.SeedValue.Value)). Spawned at $($TownTitle).", [ColorLibrary]::PoiTownAccent)
        $this.MessagePanel.PushMessage('Press Enter to enter Town, or Arrows to explore the world.', [ColorLibrary]::UILabelActive)
    }

    [MapTile]GetCurrentTile() {
        If($null -EQ $this.CurrentMap) {
            Return $null
        }

        Return $this.CurrentMap.GetTile($this.CurrentRow, $this.CurrentColumn)
    }

    [Void]SyncNavigationPanels() {
        [MapTile]$Tile = $this.GetCurrentTile()

        $this.StatusBarPanel.SyncWithState($this.CurrentMap, $this.CurrentRow, $this.CurrentColumn, $Tile, $this.Party)

        If($null -EQ $Tile) {
            Return
        }

        [String]$SceneTitle = ''

        If(($Tile.PoiType -NE [MapPoiType]::None) -AND ([String]::IsNullOrEmpty($Tile.PoiName) -EQ $false)) {
            $SceneTitle = "$($Tile.PoiName) [$($Tile.PoiType)]"
        } Elseif(($null -NE $this.CurrentMap) -AND ($this.CurrentMap.IsSubMap -EQ $true)) {
            $SceneTitle = "$($this.CurrentMap.Name) F$($this.CurrentMap.FloorIndex) ($($this.CurrentRow),$($this.CurrentColumn))"
        } Else {
            $SceneTitle = "$($Tile.Biome) ($($this.CurrentRow),$($this.CurrentColumn))"
        }

        $this.ScenePanel.SyncWithTile($Tile, $SceneTitle)

        Switch($Tile.PoiType) {
            ([MapPoiType]::Town) {
                $this.MessagePanel.SetContextHint("Town: $($Tile.PoiName) - Press [Enter] to visit shops, pub, and inn.", [ColorLibrary]::PoiTownAccent)

                Break
            }
            ([MapPoiType]::Cave) {
                $this.MessagePanel.SetContextHint("Cave Entrance: $($Tile.PoiName) - Press [Enter] to descend.", [ColorLibrary]::PoiCaveAccent)

                Break
            }
            ([MapPoiType]::Dungeon) {
                $this.MessagePanel.SetContextHint("Dungeon Gate: $($Tile.PoiName) - Press [Enter] to enter.", [ColorLibrary]::PoiDungeonAccent)

                Break
            }
            ([MapPoiType]::Landmark) {
                [String]$StatusNote = ($Tile.PoiInteracted -EQ $true) ? 'Already claimed.' : 'Press [Enter] for shrine blessing!'
                $this.MessagePanel.SetContextHint("Landmark: $($Tile.PoiName) - $($StatusNote)", [ColorLibrary]::PoiLandmarkAccent)

                Break
            }
            ([MapPoiType]::StairsUp) {
                $this.MessagePanel.SetContextHint('Stairs Up - Press [Enter] to ascend.', [ColorLibrary]::AppleYellowLight)

                Break
            }
            ([MapPoiType]::StairsDown) {
                $this.MessagePanel.SetContextHint('Stairs Down - Press [Enter] to descend deeper.', [ColorLibrary]::AppleOrangeLight)

                Break
            }
            ([MapPoiType]::EscapeRope) {
                $this.MessagePanel.SetContextHint('Escape Rope - Press [Enter] to return directly to the overworld.', [ColorLibrary]::AppleCyanLight)

                Break
            }
            Default {
                [String]$RoadNote = ($Tile.RoadMask -NE 0) ? 'Road (reduced encounters)' : 'Wilderness'
                $this.MessagePanel.SetContextHint("$($Tile.Biome) ($($RoadNote)) - Arrows to move, L to examine.", [ColorLibrary]::UILabelActive)

                Break
            }
        }
    }

    [Void]OpenTownOverlay(
        [Context]$Context
    ) {
        [MapTile]$Tile = $this.GetCurrentTile()

        If(($null -EQ $Tile) -OR ($Tile.PoiType -NE [MapPoiType]::Town)) {
            Return
        }

        $this.IsTownOpen = $true

        $this.TownOverlayPanel.BindTown($this.World, $Tile, $this.Party)

        If($this.TownOverlayPanel.IsActive() -EQ $false) {
            $this.TownOverlayPanel.Activate($Context)
        }

        $this.TownOverlayPanel.FocusFirst($Context)
        $this.TownOverlayPanel.SetAllElementsDirty()
        $this.MessagePanel.PushMessage("Entered $($Tile.PoiName).", [ColorLibrary]::PoiTownAccent)
    }

    [Void]CloseTownOverlay(
        [Context]$Context
    ) {
        If($this.TownOverlayPanel.IsActive() -EQ $true) {
            $this.TownOverlayPanel.Deactivate($Context)
        }

        $this.IsTownOpen = $false

        $this.ClearScreenSafely()
        $this.SyncNavigationPanels()
        $this.StatusBarPanel.SetAllElementsDirty()
        $this.ScenePanel.SetAllElementsDirty()
        $this.MessagePanel.SetAllElementsDirty()
        $this.MessagePanel.PushMessage('Returned to world navigation.', [ColorLibrary]::UILabelActive)
    }

    [Boolean]TryMove(
        [Int]$ExitIndex,
        [Int]$RowDelta,
        [Int]$ColDelta,
        [String]$DirectionName,
        [Context]$Context
    ) {
        [MapTile]$CurrentTile = $this.GetCurrentTile()

        If(($null -EQ $CurrentTile) -OR ($null -EQ $this.CurrentMap)) {
            Return $false
        }

        If(($null -EQ $CurrentTile.Exits) -OR ($CurrentTile.Exits.Length -LE $ExitIndex) -OR ($CurrentTile.Exits[$ExitIndex] -EQ $false)) {
            $this.MessagePanel.PushMessage("Blocked: cannot move $($DirectionName).", [ColorLibrary]::NavBorderExitBlocked)

            Return $false
        }

        [Int]$TargetRow = $this.CurrentRow + $RowDelta
        [Int]$TargetCol = $this.CurrentColumn + $ColDelta

        If($this.CurrentMap.InBounds($TargetRow, $TargetCol) -EQ $false) {
            $this.MessagePanel.PushMessage("Blocked: edge of map to the $($DirectionName).", [ColorLibrary]::NavBorderExitBlocked)

            Return $false
        }

        [MapTile]$NextTile = $this.CurrentMap.GetTile($TargetRow, $TargetCol)

        If($null -EQ $NextTile) {
            $this.MessagePanel.PushMessage("Blocked: impassable terrain $($DirectionName).", [ColorLibrary]::NavBorderExitBlocked)

            Return $false
        }

        If(($this.CurrentMap.IsSubMap -EQ $false) -AND ($NextTile.Biome -EQ [BiomeType]::Ocean)) {
            $this.MessagePanel.PushMessage("Blocked: deep Ocean to the $($DirectionName).", [ColorLibrary]::NavBorderExitBlocked)

            Return $false
        }

        $this.CurrentRow    = $TargetRow
        $this.CurrentColumn = $TargetCol

        $this.SyncNavigationPanels()

        If($NextTile.PoiType -NE [MapPoiType]::None) {
            [String]$PoiLabel = ([String]::IsNullOrEmpty($NextTile.PoiName) -EQ $false) ? $NextTile.PoiName : "$($NextTile.PoiType)"

            $this.MessagePanel.PushMessage("Arrived at $($PoiLabel) [$($NextTile.PoiType)]. Press Enter to interact.", $this.ScenePanel.ResolveTitleColor($NextTile.PoiType))
        } Elseif($NextTile.Biome -NE $CurrentTile.Biome) {
            $this.MessagePanel.PushMessage("Moved $($DirectionName) into $($NextTile.Biome) (Ring $($NextTile.ConcentricRing) | Reg $($NextTile.RegionCode)).", [ColorLibrary]::UILabelActive)
        } Elseif($NextTile.RoadMask -NE 0) {
            $this.MessagePanel.PushMessage("Followed road $($DirectionName) to ($($TargetRow),$($TargetCol)).", [ColorLibrary]::UILabelActive)
        }

        If($NextTile.CheckBattleStep() -EQ $true) {
            [List[EnemyEntity]]$Squad = $NextTile.GenerateEncounterSquad($this.EnemyImagePanel.GetImageOrigin())

            If(($null -NE $Squad) -AND ($Squad.Count -GT 0)) {
                $this.MessagePanel.PushMessage("Ambush! $($Squad.Count)x $($Squad[0].SpeciesName) blocks the path!", [ColorLibrary]::AppleRedLight)
                $this.EnterBattleMode($Squad, $Context)
            }
        }

        Return $true
    }

    [Void]InteractWithCurrentPoi(
        [Context]$Context
    ) {
        [MapTile]$Tile = $this.GetCurrentTile()

        If(($null -EQ $Tile) -OR ($null -EQ $this.World)) {
            Return
        }

        Switch($Tile.PoiType) {
            ([MapPoiType]::Town) {
                $this.OpenTownOverlay($Context)

                Break
            }

            ([MapPoiType]::Cave) {
                $this.WarpToTargetTile($Tile)

                Break
            }

            ([MapPoiType]::Dungeon) {
                $this.WarpToTargetTile($Tile)

                Break
            }

            ([MapPoiType]::StairsUp) {
                $this.WarpToTargetTile($Tile)

                Break
            }

            ([MapPoiType]::StairsDown) {
                $this.WarpToTargetTile($Tile)

                Break
            }

            ([MapPoiType]::EscapeRope) {
                [String]$DestId    = ([String]::IsNullOrEmpty($Tile.WarpTargetMapId) -EQ $false) ? $Tile.WarpTargetMapId : 'world'
                [WorldMap]$DestMap = $this.World.GetMapById($DestId)

                If($null -EQ $DestMap) {
                    $DestMap = $this.World
                }

                $this.CurrentMap    = $DestMap
                $this.CurrentRow    = $Tile.WarpTargetRow
                $this.CurrentColumn = $Tile.WarpTargetColumn

                $this.SyncNavigationPanels()
                $this.MessagePanel.PushMessage("Used Escape Rope! Returned to $($DestMap.Name) ($($this.CurrentRow),$($this.CurrentColumn)).", [ColorLibrary]::AppleCyanLight)

                Break
            }

            ([MapPoiType]::Landmark) {
                If($Tile.PoiInteracted -EQ $true) {
                    $this.MessagePanel.PushMessage("$($Tile.PoiName) has already granted its blessing.", [ColorLibrary]::UILabelInactive)
                } Else {
                    $Tile.PoiInteracted = $true
                    [Int]$GoldReward    = ($Tile.ConcentricRing + 1) * 50
                    [Int]$StatGain      = $Tile.ConcentricRing + 1

                    If($this.Party.Count -GT 0) {
                        $this.Party[0].CurrentGold += $GoldReward

                        Foreach($Hero in $this.Party) {
                            If($Hero.IsAlive() -EQ $true) {
                                [EntityStat]$HpStat     = $Hero.Stats[[StatId]::HitPoints] -AS [EntityStat]
                                $HpStat.Counter.Ceiling = $HpStat.Counter.Ceiling + ($StatGain * 4)
                                $HpStat.Counter.SetValue($HpStat.Counter.Ceiling)

                                If($Hero.Stats.ContainsKey([StatId]::MagicPoints) -EQ $true) {
                                    [EntityStat]$MpStat = $Hero.Stats[[StatId]::MagicPoints] -AS [EntityStat]
                                    $MpStat.Counter.SetValue($MpStat.Counter.Ceiling)
                                }

                                [EntityStat]$AtkStat     = $Hero.Stats[[StatId]::Attack] -AS [EntityStat]
                                $AtkStat.Counter.Ceiling = $AtkStat.Counter.Ceiling + $StatGain
                                $AtkStat.Counter.SetValue($AtkStat.Counter.Value + $StatGain)
                            }
                        }
                    }

                    $this.SyncNavigationPanels()
                    $this.MessagePanel.PushMessage("Shrine Blessing at $($Tile.PoiName)! +$($GoldReward)G, HP healed & +$($StatGain) ATK!", [ColorLibrary]::PoiLandmarkAccent)
                }

                Break
            }

            Default {
                $this.MessagePanel.PushMessage('Nothing to enter here. Explore or press L to examine.', [ColorLibrary]::UILabelInactive)

                Break
            }
        }
    }

    [Void]WarpToTargetTile(
        [MapTile]$SourceTile
    ) {
        If(($null -EQ $SourceTile) -OR ([String]::IsNullOrEmpty($SourceTile.WarpTargetMapId) -EQ $true)) {
            $this.MessagePanel.PushMessage('The passage appears sealed.', [ColorLibrary]::AppleRedLight)

            Return
        }

        [WorldMap]$TargetMap = $this.World.GetMapById($SourceTile.WarpTargetMapId)

        If($null -EQ $TargetMap) {
            $this.MessagePanel.PushMessage('Destination map could not be reached.', [ColorLibrary]::AppleRedLight)

            Return
        }

        $this.CurrentMap    = $TargetMap
        $this.CurrentRow    = $SourceTile.WarpTargetRow
        $this.CurrentColumn = $SourceTile.WarpTargetColumn

        $this.SyncNavigationPanels()

        If($TargetMap.IsSubMap -EQ $true) {
            $this.MessagePanel.PushMessage("Warped to $($TargetMap.Name) [Floor $($TargetMap.FloorIndex)/$($TargetMap.TotalFloors)].", [ColorLibrary]::AppleYellowLight)
        } Else {
            $this.MessagePanel.PushMessage("Returned to $($TargetMap.Name) at ($($this.CurrentRow),$($this.CurrentColumn)).", [ColorLibrary]::AppleGreenLight)
        }
    }

    [Void]ExamineCurrentTile() {
        [MapTile]$Tile = $this.GetCurrentTile()

        If($null -EQ $Tile) {
            Return
        }

        [String]$ExitsN = (($null -NE $Tile.Exits) -AND ($Tile.Exits.Length -GE 4) -AND ($Tile.Exits[0] -EQ $true)) ? 'Open' : 'Wall'
        [String]$ExitsS = (($null -NE $Tile.Exits) -AND ($Tile.Exits.Length -GE 4) -AND ($Tile.Exits[1] -EQ $true)) ? 'Open' : 'Wall'
        [String]$ExitsE = (($null -NE $Tile.Exits) -AND ($Tile.Exits.Length -GE 4) -AND ($Tile.Exits[2] -EQ $true)) ? 'Open' : 'Wall'
        [String]$ExitsW = (($null -NE $Tile.Exits) -AND ($Tile.Exits.Length -GE 4) -AND ($Tile.Exits[3] -EQ $true)) ? 'Open' : 'Wall'

        $this.MessagePanel.PushMessage("Examine ($($this.CurrentRow),$($this.CurrentColumn)) $($Tile.Biome) | Ring $($Tile.ConcentricRing) Reg $($Tile.RegionCode) | Exits N:$($ExitsN) S:$($ExitsS) E:$($ExitsE) W:$($ExitsW)", [ColorLibrary]::AppleCyanLight)

        If($Tile.PoiType -NE [MapPoiType]::None) {
            [String]$Desc = ([String]::IsNullOrEmpty($Tile.PoiDescription) -EQ $false) ? " - $($Tile.PoiDescription)" : ''

            $this.MessagePanel.PushMessage("POI: $($Tile.PoiName) [$($Tile.PoiType)]$($Desc)", $this.ScenePanel.ResolveTitleColor($Tile.PoiType))
        }
    }

    [Void]StartTileEncounter(
        [MapTile]$Tile,
        [Context]$Context
    ) {
        If($null -EQ $Tile) {
            Return
        }

        [List[EnemyEntity]]$Squad = $Tile.GenerateEncounterSquad($this.EnemyImagePanel.GetImageOrigin())

        If(($null -NE $Squad) -AND ($Squad.Count -GT 0)) {
            $this.EnterBattleMode($Squad, $Context)
        }
    }

    [Void]EnterBattleMode(
        [List[EnemyEntity]]$Squad,
        [Context]$Context
    ) {
        $this.DeactivateAllModes($Context)
        $this.ClearScreenSafely()

        $this.BattleManager.StartBattle($this.Party, $Squad)

        $this.CurrentMode           = 'Battle'
        $this.IsTownOpen            = $false
        $this.ActivePartyPanelCount = [Math]::Min(4, $this.Party.Count)

        $this.EnemySquadPanel.Activate($Context)
        $this.EnemyImagePanel.Activate($Context)
        $this.CommandPanel.BindManager($this.BattleManager)
        $this.CommandPanel.Activate($Context)
        $this.LogPanel.Activate($Context)

        For([Int]$Idx = 0; $Idx -LT 4; $Idx++) {
            [UIBattlePartyMemberPanel]$Card = $this.PartyMemberPanels[$Idx]

            If($Idx -LT $this.ActivePartyPanelCount) {
                $Card.BindMember($this.Party[$Idx])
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
        [String]$FinalState = $this.BattleManager.GetCurrentStateName()
        [Int]$SpoilsGold    = $this.BattleManager.TotalSpoilsGold

        Foreach($Hero in $this.Party) {
            If($null -EQ $Hero) {
                Continue
            }

            Foreach($StatKey in $Hero.Stats.Keys) {
                [EntityStat]$Stat = $Hero.Stats[$StatKey] -AS [EntityStat]

                If($null -NE $Stat) {
                    $Stat.ClearAugment()
                }
            }
        }

        $this.DeactivateAllModes($Context)
        $this.ClearScreenSafely()

        $this.CurrentMode = 'Navigation'
        $this.IsTownOpen  = $false

        If($FinalState -EQ [SMBattleStateMachine]::StateDefeat) {
            Foreach($Hero in $this.Party) {
                If($null -NE $Hero) {
                    $Hero.ResetForBattle()
                }
            }

            If($null -NE $this.World) {
                $this.CurrentMap    = $this.World
                $this.CurrentRow    = $this.World.SpawnRow
                $this.CurrentColumn = $this.World.SpawnColumn
            }
        }

        $this.StatusBarPanel.Activate($Context)
        $this.ScenePanel.Activate($Context)
        $this.MessagePanel.Activate($Context)
        $this.SyncNavigationPanels()
        $this.StatusBarPanel.SetAllElementsDirty()
        $this.ScenePanel.SetAllElementsDirty()
        $this.MessagePanel.SetAllElementsDirty()

        If($FinalState -EQ [SMBattleStateMachine]::StateVictory) {
            $this.MessagePanel.PushMessage("Battle won! Spoils awarded: $($SpoilsGold)G.", [ColorLibrary]::BattleHpSafe)
        } Elseif($FinalState -EQ [SMBattleStateMachine]::StateDefeat) {
            $this.MessagePanel.PushMessage('Party defeated! Revived back at the Starter Town.', [ColorLibrary]::BattleHpDanger)
        } Else {
            $this.MessagePanel.PushMessage('Returned from battle to exploration.', [ColorLibrary]::UILabelActive)
        }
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
                    $this.StartWorldGeneration($Context)

                    Return
                } Elseif($KeyInfo.Key -EQ [ConsoleKey]::Tab) {
                    If($this.SetupPanel.IsActive() -EQ $true) {
                        If(($KeyInfo.Modifiers -BAND [ConsoleModifiers]::Shift) -EQ [ConsoleModifiers]::Shift) {
                            $this.SetupPanel.FocusPrevious($Context)
                        } Else {
                            $this.SetupPanel.FocusNext($Context)
                        }
                    }
                } Else {
                    $PanelKeys.Add($KeyInfo)
                }
            }

            $Context.References[[SMState]::ContextKeysPressed] = $PanelKeys
        }

        $this.SetupPanel.Update($Context)

        If($null -NE $KeysPressed) {
            $Context.References[[SMState]::ContextKeysPressed] = $KeysPressed
        }

        If($this.CurrentMode -NE 'Setup') {
            Return
        }

        Write-Host "$([ATControlSequences]::DrawOptimizeOn)" -NoNewline
        $this.SetupPanel.Draw()
        Write-Host "$([ATControlSequences]::DrawOptimizeOff)" -NoNewline
    }

    [Void]UpdateGeneratingMode(
        [Context]$Context
    ) {
        [Boolean]$StillRunning = $this.WorldGenerator.Step()

        $this.GeneratingPhaseLabel.SetText("Phase: $($this.WorldGenerator.Phase)")
        $this.GeneratingStatusLabel.SetText($this.FitWidth($this.WorldGenerator.StatusText, 54))
        $this.GeneratingPanel.Update($Context)

        Write-Host "$([ATControlSequences]::DrawOptimizeOn)" -NoNewline
        $this.GeneratingPanel.Draw()
        Write-Host "$([ATControlSequences]::DrawOptimizeOff)" -NoNewline

        If($StillRunning -EQ $false) {
            $this.EnterNavigationMode($Context)
        }
    }

    [Void]UpdateNavigationMode(
        [Context]$Context,
        [List[ConsoleKeyInfo]]$KeysPressed
    ) {
        If($this.IsTownOpen -EQ $true) {
            $this.TownOverlayPanel.Update($Context)

            If($this.TownOverlayPanel.CloseRequested -EQ $true) {
                $this.CloseTownOverlay($Context)

                Return
            }

            [MapTile]$TownTile = $this.GetCurrentTile()
            $this.StatusBarPanel.SyncWithState($this.CurrentMap, $this.CurrentRow, $this.CurrentColumn, $TownTile, $this.Party)
            $this.StatusBarPanel.Update($Context)
            $this.MessagePanel.Update($Context)

            Write-Host "$([ATControlSequences]::DrawOptimizeOn)" -NoNewline
            $this.StatusBarPanel.Draw()
            $this.TownOverlayPanel.Draw()
            $this.MessagePanel.Draw()
            Write-Host "$([ATControlSequences]::DrawOptimizeOff)" -NoNewline

            Return
        }

        If($null -NE $KeysPressed) {
            Foreach($KeyInfo in $KeysPressed) {
                If(($this.CurrentMode -NE 'Navigation') -OR ($this.IsTownOpen -EQ $true)) {
                    Break
                }

                Switch($KeyInfo.Key) {
                    ([ConsoleKey]::UpArrow) {
                        $this.TryMove([MapTile]::TileExitNorth, -1, 0, 'North', $Context) | Out-Null

                        Break
                    }
                    ([ConsoleKey]::DownArrow) {
                        $this.TryMove([MapTile]::TileExitSouth, 1, 0, 'South', $Context) | Out-Null

                        Break
                    }
                    ([ConsoleKey]::RightArrow) {
                        $this.TryMove([MapTile]::TileExitEast, 0, 1, 'East', $Context) | Out-Null

                        Break
                    }
                    ([ConsoleKey]::LeftArrow) {
                        $this.TryMove([MapTile]::TileExitWest, 0, -1, 'West', $Context) | Out-Null

                        Break
                    }
                    ([ConsoleKey]::Enter) {
                        $this.InteractWithCurrentPoi($Context)

                        Break
                    }
                    ([ConsoleKey]::L) {
                        $this.ExamineCurrentTile()

                        Break
                    }
                    ([ConsoleKey]::M) {
                        $this.EnterSetupMode($Context)

                        Return
                    }
                    Default {
                        Break
                    }
                }
            }
        }

        If($this.CurrentMode -NE 'Navigation') {
            Return
        }

        If($this.IsTownOpen -EQ $true) {
            Write-Host "$([ATControlSequences]::DrawOptimizeOn)" -NoNewline
            $this.StatusBarPanel.Draw()
            $this.TownOverlayPanel.Draw()
            $this.MessagePanel.Draw()
            Write-Host "$([ATControlSequences]::DrawOptimizeOff)" -NoNewline

            Return
        }

        $this.StatusBarPanel.Update($Context)
        $this.ScenePanel.Update($Context)
        $this.MessagePanel.Update($Context)

        Write-Host "$([ATControlSequences]::DrawOptimizeOn)" -NoNewline
        $this.StatusBarPanel.Draw()
        $this.ScenePanel.Draw()
        $this.MessagePanel.Draw()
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
                If((($CurrentBattleState -EQ [SMBattleStateMachine]::StateVictory) -OR ($CurrentBattleState -EQ [SMBattleStateMachine]::StateDefeat)) -AND ($KeyInfo.Key -EQ [ConsoleKey]::Enter)) {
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
