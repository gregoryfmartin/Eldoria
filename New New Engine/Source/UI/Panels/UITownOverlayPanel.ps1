using namespace System
using namespace System.Collections.Generic

Set-StrictMode -Version Latest





###############################################################################
#
# UI TOWN OVERLAY PANEL
#
# MODAL OVERLAY PANEL ACTIVATED WHEN ENTERING A TOWN POI, PROVIDING RING-SCALED
# ITEM SHOP, ARMORY, SKILL SHOP, PUB RUMORS, INN REST, AND LEAVE TOWN.
#
###############################################################################

Class UITownOverlayPanel : UIPanel {
    Static [Int]$WindowLTRow    = 5
    Static [Int]$WindowLTColumn = 10
    Static [Int]$WindowRBRow    = 22
    Static [Int]$WindowRBColumn = 71
    Static [Int]$MaxContentCols = 58
    Static [Int]$MaxRumorLines  = 5

    [WorldMap]$BoundWorldMap
    [MapTile]$BoundTile
    [List[PlayerEntity]]$BoundParty
    [Int]$ConcentricRing
    [Int]$SelectedHeroIndex
    [ActionSlot]$SelectedActionSlot
    [Int]$RumorIndex
    [String]$CurrentView
    [Boolean]$CloseRequested
    [Boolean]$InteriorDirty

    [UILabel]$HeaderLabel
    [UILabel]$SubHeaderLabel
    [UILabel]$DetailLabel1
    [UILabel]$DetailLabel2
    [UILabel]$FeedbackLabel
    [UILabel]$HintLabel
    [UILabel[]]$RumorLineLabels

    [UIButton]$ItemShopButton
    [UIButton]$ArmoryButton
    [UIButton]$SkillShopButton
    [UIButton]$PubButton
    [UIButton]$InnButton
    [UIButton]$LeaveTownButton

    [UIList]$ServiceList
    [UIButton]$PrimaryActionButton
    [UIButton]$SecondaryActionButton
    [UIButton]$CycleHeroButton
    [UIButton]$CycleSlotButton
    [UIButton]$BackButton

    [List[Hashtable]]$ItemShopEntries
    [List[BattleEquipment]]$ArmoryEntries
    [List[BattleAction]]$SkillShopEntries
    [List[Int]]$SkillShopPrices

    UITownOverlayPanel() : base() {
        $this.LeftTop = [ATCoordinates]::new(
            [UITownOverlayPanel]::WindowLTRow,
            [UITownOverlayPanel]::WindowLTColumn
        )
        $this.RightBottom = [ATCoordinates]::new(
            [UITownOverlayPanel]::WindowRBRow,
            [UITownOverlayPanel]::WindowRBColumn
        )

        $this.UpdateDimensions()
        $this.SetupTitle('Town', [ColorLibrary]::PoiTownAccent)

        $this.BoundWorldMap      = $null
        $this.BoundTile          = $null
        $this.BoundParty         = [List[PlayerEntity]]::new()
        $this.ConcentricRing     = 0
        $this.SelectedHeroIndex  = 0
        $this.SelectedActionSlot = [ActionSlot]::A
        $this.RumorIndex         = 0
        $this.CurrentView        = 'Main'
        $this.CloseRequested     = $false
        $this.InteriorDirty      = $true
        $this.ItemShopEntries    = [List[Hashtable]]::new()
        $this.ArmoryEntries      = [List[BattleEquipment]]::new()
        $this.SkillShopEntries   = [List[BattleAction]]::new()
        $this.SkillShopPrices    = [List[Int]]::new()

        $this.InitializeControls()

        $this.Subscribe(@{
            'SMUiElementActive_OnEnter' = {
                Param(
                    [Context]$Context
                )

                [UITownOverlayPanel]$SelfPanel = $Context.References[[SMUiElementStateMachine]::ContextSelfElement]
                $SelfPanel.TitleColor          = [ColorLibrary]::PoiTownAccent
                $SelfPanel.InteriorDirty       = $true

                $SelfPanel.SetBorderColor([ColorLibrary]::PoiTownAccent)
            }
        })
    }

    [Void]InitializeControls() {
        [UITownOverlayPanel]$SelfPanel = $this

        $this.HeaderLabel    = [UILabel]::new('', [ATCoordinates]::new(6, 12), [ColorLibrary]::AppleYellowLight)
        $this.SubHeaderLabel = [UILabel]::new('', [ATCoordinates]::new(7, 12), [ColorLibrary]::AppleCyanLight)
        $this.DetailLabel1   = [UILabel]::new('', [ATCoordinates]::new(16, 12), [ColorLibrary]::UILabelActive)
        $this.DetailLabel2   = [UILabel]::new('', [ATCoordinates]::new(17, 12), [ColorLibrary]::AppleMintLight)
        $this.FeedbackLabel  = [UILabel]::new('', [ATCoordinates]::new(19, 12), [ColorLibrary]::AppleMintLight)
        $this.HintLabel      = [UILabel]::new('', [ATCoordinates]::new(21, 12), [ColorLibrary]::AppleCyanLight)

        $this.RumorLineLabels = New-Object 'UILabel[]' ([Int32]([UITownOverlayPanel]::MaxRumorLines))

        For([Int]$Idx = 0; $Idx -LT [UITownOverlayPanel]::MaxRumorLines; $Idx++) {
            $this.RumorLineLabels[$Idx] = [UILabel]::new('', [ATCoordinates]::new((11 + $Idx), 12), [ColorLibrary]::UILabelActive)
        }

        $this.ItemShopButton = [UIButton]::new(
            'Item Shop - Supplies & Tonics',
            [ATCoordinates]::new(9, 14),
            {
                Param(
                    [Context]$ActionContext
                )

                $SelfPanel.OpenSubView('ItemShop', $ActionContext)
            }.GetNewClosure()
        )
        $this.ArmoryButton = [UIButton]::new(
            'Armory - Ring-Tier Equipment',
            [ATCoordinates]::new(10, 14),
            {
                Param(
                    [Context]$ActionContext
                )

                $SelfPanel.OpenSubView('Armory', $ActionContext)
            }.GetNewClosure()
        )
        $this.SkillShopButton = [UIButton]::new(
            'Skill Shop - Combat Arts',
            [ATCoordinates]::new(11, 14),
            {
                Param(
                    [Context]$ActionContext
                )

                $SelfPanel.OpenSubView('SkillShop', $ActionContext)
            }.GetNewClosure()
        )
        $this.PubButton = [UIButton]::new(
            'Pub - Gather Local Rumors',
            [ATCoordinates]::new(12, 14),
            {
                Param(
                    [Context]$ActionContext
                )

                $SelfPanel.OpenSubView('Pub', $ActionContext)
            }.GetNewClosure()
        )
        $this.InnButton = [UIButton]::new(
            'Inn - Rest Party (25G)',
            [ATCoordinates]::new(13, 14),
            {
                Param(
                    [Context]$ActionContext
                )

                $SelfPanel.UseInnService() | Out-Null
            }.GetNewClosure()
        )
        $this.LeaveTownButton = [UIButton]::new(
            'Leave Town',
            [ATCoordinates]::new(15, 14),
            {
                Param(
                    [Context]$ActionContext
                )

                $SelfPanel.CloseRequested = $true
            }.GetNewClosure()
        )

        $this.ServiceList                    = [UIList]::new([ATCoordinates]::new(9, 12), @('(Empty)'), 6)
        $this.ServiceList.OnSelectionChanged = {
            Param(
                [UIList]$ChangedList
            )

            $SelfPanel.RefreshSelectionDetails()
        }.GetNewClosure()

        $this.PrimaryActionButton = [UIButton]::new(
            'Buy',
            [ATCoordinates]::new(18, 12),
            {
                Param(
                    [Context]$ActionContext
                )

                $SelfPanel.InvokePrimaryViewAction()
            }.GetNewClosure()
        )
        $this.SecondaryActionButton = [UIButton]::new(
            'Use Held',
            [ATCoordinates]::new(18, 25),
            {
                Param(
                    [Context]$ActionContext
                )

                $SelfPanel.InvokeSecondaryViewAction()
            }.GetNewClosure()
        )
        $this.CycleHeroButton = [UIButton]::new(
            'Hero',
            [ATCoordinates]::new(18, 39),
            {
                Param(
                    [Context]$ActionContext
                )

                $SelfPanel.CycleSelectedHero()
            }.GetNewClosure()
        )
        $this.CycleSlotButton = [UIButton]::new(
            'Slot A',
            [ATCoordinates]::new(18, 49),
            {
                Param(
                    [Context]$ActionContext
                )

                $SelfPanel.CycleTargetActionSlot()
            }.GetNewClosure()
        )
        $this.BackButton = [UIButton]::new(
            'Back',
            [ATCoordinates]::new(18, 60),
            {
                Param(
                    [Context]$ActionContext
                )

                $SelfPanel.OpenSubView('Main', $ActionContext)
            }.GetNewClosure()
        )

        $this.RebuildListingForView('Main')
    }

    [String]FitText(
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

    [Int]GetInnCost() {
        Return (($this.ConcentricRing + 1) * 25)
    }

    [Int]GetPartyGold() {
        [Int]$Total = 0

        If($null -NE $this.BoundParty) {
            Foreach($Member in $this.BoundParty) {
                If($null -NE $Member) {
                    $Total += $Member.CurrentGold
                }
            }
        }

        Return $Total
    }

    [Boolean]TrySpendGold(
        [Int]$Cost
    ) {
        If($Cost -LE 0) {
            Return $true
        }

        If($this.GetPartyGold() -LT $Cost) {
            Return $false
        }

        [Int]$Remaining = $Cost

        Foreach($Member in $this.BoundParty) {
            If(($null -EQ $Member) -OR ($Remaining -LE 0)) {
                Continue
            }

            [Int]$Take = [Math]::Min($Member.CurrentGold, $Remaining)
            $Member.CurrentGold -= $Take
            $Remaining          -= $Take
        }

        Return $true
    }

    [PlayerEntity]GetSelectedHero() {
        If(($null -EQ $this.BoundParty) -OR ($this.BoundParty.Count -EQ 0)) {
            Return $null
        }

        [Int]$SafeIdx = [Math]::Clamp($this.SelectedHeroIndex, 0, ($this.BoundParty.Count - 1))

        Return $this.BoundParty[$SafeIdx]
    }

    [Void]BindTown(
        [WorldMap]$WorldMap,
        [MapTile]$Tile,
        [List[PlayerEntity]]$Party
    ) {
        $this.BoundWorldMap      = $WorldMap
        $this.BoundTile          = $Tile
        $this.BoundParty         = ($null -NE $Party) ? $Party : [List[PlayerEntity]]::new()
        $this.ConcentricRing     = ($null -NE $Tile) ? [Math]::Max(0, $Tile.ConcentricRing) : 0
        $this.SelectedHeroIndex  = 0
        $this.SelectedActionSlot = [ActionSlot]::A
        $this.RumorIndex         = 0
        $this.CloseRequested     = $false
        $this.InteriorDirty      = $true

        [String]$TownName = (($null -NE $Tile) -AND ([String]::IsNullOrEmpty($Tile.PoiName) -EQ $false)) ? $Tile.PoiName : 'Frontier Town'

        $this.SetupTitle($this.FitText("$($TownName) (Ring $($this.ConcentricRing))", 54), [ColorLibrary]::PoiTownAccent)
        $this.BorderDrawDirty[[WindowBorderPartDirty]::Top] = $true

        $this.BuildRingScaledCatalogs()
        $this.OpenSubView('Main', $null)
        $this.SetFeedback("Welcome to $($TownName)!", [ColorLibrary]::PoiTownAccent)
    }

    [Void]BuildRingScaledCatalogs() {
        [Int]$Ring = $this.ConcentricRing

        $this.ItemShopEntries.Clear()
        $this.ItemShopEntries.Add(@{
            Name        = 'Healing Herb'
            Description = 'Restores 60 HP to selected hero.'
            HpHeal      = 60
            MpHeal      = 0
            FullRestore = $false
            PartyWide   = $false
            Price       = 20 + ($Ring * 10)
        })
        $this.ItemShopEntries.Add(@{
            Name        = 'Elixir Tonic'
            Description = 'Restores 140 HP to selected hero.'
            HpHeal      = 140
            MpHeal      = 0
            FullRestore = $false
            PartyWide   = $false
            Price       = 45 + ($Ring * 15)
        })
        $this.ItemShopEntries.Add(@{
            Name        = 'Mana Vial'
            Description = 'Restores 30 MP and +3 Action Uses to hero.'
            HpHeal      = 0
            MpHeal      = 30
            FullRestore = $false
            PartyWide   = $false
            Price       = 35 + ($Ring * 15)
        })
        $this.ItemShopEntries.Add(@{
            Name        = 'Aether Draught'
            Description = 'Fully restores hero HP, MP, Uses, and ailments.'
            HpHeal      = 9999
            MpHeal      = 9999
            FullRestore = $true
            PartyWide   = $false
            Price       = 80 + ($Ring * 25)
        })
        $this.ItemShopEntries.Add(@{
            Name        = 'Camp Ration'
            Description = 'Restores 55 HP and 20 MP to entire party.'
            HpHeal      = 55
            MpHeal      = 20
            FullRestore = $false
            PartyWide   = $true
            Price       = 90 + ($Ring * 30)
        })

        $this.ArmoryEntries.Clear()
        [Dictionary[String, BattleEquipment]]$EquipCatalog = [BattleCatalog]::GetEquipmentCatalog()
        [Hashtable]$EquipMinRing                           = @{
            'leather_jerkin'   = 0
            'hawks_eye'        = 0
            'ruby_ring'        = 0
            'wind_charm'       = 0
            'clover_talisman'  = 1
            'aegis_brooch'     = 1
            'obsidian_band'    = 2
            'iron_breastplate' = 2
            'arcane_vestments' = 3
        }

        Foreach($Item in $EquipCatalog.Values) {
            [Int]$MinRing = ($EquipMinRing.ContainsKey($Item.Id) -EQ $true) ? [Int]$EquipMinRing[$Item.Id] : 0

            If($Ring -GE $MinRing) {
                [BattleEquipment]$ScaledItem = $Item.Clone()
                $ScaledItem.PurchasePrice    = $Item.PurchasePrice + ($Ring * 20)
                $ScaledItem.SellPrice        = [Int][Math]::Floor($ScaledItem.PurchasePrice / 2)

                $this.ArmoryEntries.Add($ScaledItem)
            }
        }

        $this.SkillShopEntries.Clear()
        $this.SkillShopPrices.Clear()
        [Dictionary[String, BattleAction]]$ActionCatalog = [BattleCatalog]::GetActionCatalog()

        Foreach($Action in $ActionCatalog.Values) {
            [Int]$MinRing   = 0
            [Int]$BasePrice = 80 + $Action.EffectValue

            If($Action.EffectValue -GE 75) {
                $MinRing   = 2
                $BasePrice = 200 + $Action.EffectValue
            } Elseif(($Action.InflictedAilment -NE [StatusAilment]::None) -OR ($Action.EffectValue -GE 55)) {
                $MinRing   = 1
                $BasePrice = 130 + $Action.EffectValue
            }

            If($Ring -GE $MinRing) {
                $this.SkillShopEntries.Add($Action.Clone())
                $this.SkillShopPrices.Add(($BasePrice + ($Ring * 15)))
            }
        }
    }

    [Void]DeactivateAllDynamicControls(
        [Context]$Context
    ) {
        [UIBase[]]$AllControls = @(
            $this.ItemShopButton,
            $this.ArmoryButton,
            $this.SkillShopButton,
            $this.PubButton,
            $this.InnButton,
            $this.LeaveTownButton,
            $this.ServiceList,
            $this.PrimaryActionButton,
            $this.SecondaryActionButton,
            $this.CycleHeroButton,
            $this.CycleSlotButton,
            $this.BackButton
        )

        Foreach($Ctrl in $AllControls) {
            If($Ctrl.IsFocused() -EQ $true) {
                $Ctrl.Unfocus($Context)
            }

            If($Ctrl.IsActive() -EQ $true) {
                $Ctrl.Deactivate($Context)
            }
        }
    }

    [Void]RebuildListingForView(
        [String]$ViewName
    ) {
        $this.UiElementListing.Clear()

        $this.UiElementListing[0] = $this.HeaderLabel
        $this.UiElementListing[1] = $this.SubHeaderLabel
        $this.UiElementListing[2] = $this.FeedbackLabel
        $this.UiElementListing[3] = $this.HintLabel

        If($ViewName -EQ 'Main') {
            $this.UiElementListing[10] = $this.ItemShopButton
            $this.UiElementListing[11] = $this.ArmoryButton
            $this.UiElementListing[12] = $this.SkillShopButton
            $this.UiElementListing[13] = $this.PubButton
            $this.UiElementListing[14] = $this.InnButton
            $this.UiElementListing[15] = $this.LeaveTownButton
            $this.UiElementListing[16] = $this.DetailLabel1
        } Elseif($ViewName -EQ 'Pub') {
            $this.UiElementListing[30] = $this.DetailLabel1

            For([Int]$Idx = 0; $Idx -LT [UITownOverlayPanel]::MaxRumorLines; $Idx++) {
                $this.UiElementListing[(31 + $Idx)] = $this.RumorLineLabels[$Idx]
            }

            $this.UiElementListing[36] = $this.PrimaryActionButton
            $this.UiElementListing[37] = $this.SecondaryActionButton
            $this.UiElementListing[38] = $this.BackButton
        } Else {
            $this.UiElementListing[20] = $this.ServiceList
            $this.UiElementListing[21] = $this.DetailLabel1
            $this.UiElementListing[22] = $this.DetailLabel2
            $this.UiElementListing[23] = $this.PrimaryActionButton
            $this.UiElementListing[24] = $this.SecondaryActionButton
            $this.UiElementListing[25] = $this.CycleHeroButton

            If($ViewName -EQ 'SkillShop') {
                $this.UiElementListing[26] = $this.CycleSlotButton
            }

            $this.UiElementListing[27] = $this.BackButton
        }
    }

    [Void]OpenSubView(
        [String]$ViewName,
        [Context]$Context
    ) {
        $this.DeactivateAllDynamicControls($Context)

        $this.CurrentView   = $ViewName
        $this.InteriorDirty = $true

        $this.RebuildListingForView($ViewName)

        If($ViewName -EQ 'Main') {
            $this.InnButton.SetLabel("Inn - Rest Party ($($this.GetInnCost())G)")
            $this.SubHeaderLabel.SetText('Select a Town service:')
            $this.DetailLabel1.SetText($this.FitText("Town Tier: Ring $($this.ConcentricRing) | Inn Cost: $($this.GetInnCost())G", 58))
            $this.HintLabel.SetText('[Up/Dn/Tab] Select  [Enter] Open  [Esc] Leave Town')
        } Elseif($ViewName -EQ 'ItemShop') {
            $this.SubHeaderLabel.SetText("Item Shop [Ring $($this.ConcentricRing)] - Field Supplies & Tonics")
            $this.PrimaryActionButton.SetLabel('Buy')
            $this.SecondaryActionButton.SetLabel('Use Held')
            $this.PrimaryActionButton.DrawCoordinates   = [ATCoordinates]::new(18, 12)
            $this.SecondaryActionButton.DrawCoordinates = [ATCoordinates]::new(18, 22)
            $this.CycleHeroButton.DrawCoordinates       = [ATCoordinates]::new(18, 37)
            $this.BackButton.DrawCoordinates            = [ATCoordinates]::new(18, 60)
            $this.HintLabel.SetText('[Up/Dn] Item  [Enter] Buy  [H] Hero  [Esc] Back')

            $this.RefreshServiceList()
        } Elseif($ViewName -EQ 'Armory') {
            $this.SubHeaderLabel.SetText("Armory [Ring $($this.ConcentricRing)] - Gear & Accessories")
            $this.PrimaryActionButton.SetLabel('Buy/Equip')
            $this.SecondaryActionButton.SetLabel('Equip Only')
            $this.PrimaryActionButton.DrawCoordinates   = [ATCoordinates]::new(18, 12)
            $this.SecondaryActionButton.DrawCoordinates = [ATCoordinates]::new(18, 27)
            $this.CycleHeroButton.DrawCoordinates       = [ATCoordinates]::new(18, 43)
            $this.BackButton.DrawCoordinates            = [ATCoordinates]::new(18, 60)
            $this.HintLabel.SetText('[Up/Dn] Gear  [Enter] Buy/Equip  [H] Hero  [Esc] Back')

            $this.RefreshServiceList()
        } Elseif($ViewName -EQ 'SkillShop') {
            $this.SubHeaderLabel.SetText("Skill Shop [Ring $($this.ConcentricRing)] - Combat Arts")
            $this.PrimaryActionButton.SetLabel('Learn/Eqp')
            $this.SecondaryActionButton.SetLabel('Equip Only')
            $this.PrimaryActionButton.DrawCoordinates   = [ATCoordinates]::new(18, 12)
            $this.SecondaryActionButton.DrawCoordinates = [ATCoordinates]::new(18, 26)
            $this.CycleHeroButton.DrawCoordinates       = [ATCoordinates]::new(18, 41)
            $this.CycleSlotButton.DrawCoordinates       = [ATCoordinates]::new(18, 50)
            $this.BackButton.DrawCoordinates            = [ATCoordinates]::new(18, 61)
            $this.CycleSlotButton.SetLabel("Slot $($this.SelectedActionSlot)")
            $this.HintLabel.SetText('[Enter] Learn/Eqp [H] Hero [S] Slot [Esc] Back')

            $this.RefreshServiceList()
        } Elseif($ViewName -EQ 'Pub') {
            $this.SubHeaderLabel.SetText('The Wanderer Pub - Whispers & Frontier Rumors')
            $this.PrimaryActionButton.SetLabel('Next Rumor')
            $this.SecondaryActionButton.SetLabel('Prev Rumor')
            $this.PrimaryActionButton.DrawCoordinates   = [ATCoordinates]::new(18, 12)
            $this.SecondaryActionButton.DrawCoordinates = [ATCoordinates]::new(18, 29)
            $this.BackButton.DrawCoordinates            = [ATCoordinates]::new(18, 60)
            $this.HintLabel.SetText('[Left/Right] Cycle Rumors  [Tab] Button  [Esc] Back')

            $this.RefreshPubRumorDisplay()
        }

        $this.RefreshHeader()

        If($this.IsActive() -EQ $true) {
            Foreach($Key in $this.GetSortedElementKeys()) {
                [UIBase]$Ctrl = $this.UiElementListing[$Key] -AS [UIBase]

                If(($null -NE $Ctrl) -AND ($Ctrl.IsActive() -EQ $false)) {
                    $Ctrl.Activate($Context)
                }
            }

            $this.FocusFirst($Context)
        }

        $this.SetAllElementsDirty()
    }

    [Void]RefreshHeader() {
        [Int]$Gold           = $this.GetPartyGold()
        [PlayerEntity]$Hero  = $this.GetSelectedHero()
        [String]$HeroSummary = 'No Party'

        If($null -NE $Hero) {
            [Int]$CurHp  = $Hero.GetCurrentHp()
            [Int]$MaxHp  = $Hero.GetMaxHp()
            [Int]$CurMp  = ($Hero.Stats.ContainsKey([StatId]::MagicPoints) -EQ $true) ? $Hero.Stats[[StatId]::MagicPoints].Counter.Value : 0
            [Int]$MaxMp  = ($Hero.Stats.ContainsKey([StatId]::MagicPoints) -EQ $true) ? $Hero.Stats[[StatId]::MagicPoints].Counter.Ceiling : 0
            $HeroSummary = "$($Hero.Name) ($($this.SelectedHeroIndex + 1)/$($this.BoundParty.Count)) HP:$($CurHp)/$($MaxHp) MP:$($CurMp)/$($MaxMp)"
        }

        $this.HeaderLabel.SetText($this.FitText("Gold: $($Gold)G | $($HeroSummary)", 58))
    }

    [Void]SetFeedback(
        [String]$Text,
        [TrueColor]$Color
    ) {
        $this.FeedbackLabel.SetText($this.FitText($Text, 58))

        If($null -NE $Color) {
            $this.FeedbackLabel.SetActiveColor($Color)
        }
    }

    [Void]RefreshServiceList() {
        [List[String]]$Labels = [List[String]]::new()
        [PlayerEntity]$Hero   = $this.GetSelectedHero()
        [Int]$PrevSelected    = [Math]::Max(0, $this.ServiceList.SelectedIndex)

        If($this.CurrentView -EQ 'ItemShop') {
            Foreach($Entry in $this.ItemShopEntries) {
                [String]$ItemName = [String]$Entry['Name']
                [Int]$Price       = [Int]$Entry['Price']
                [Int]$Held        = ($this.BoundParty.Count -GT 0) ? $this.BoundParty[0].ItemInventory.GetConsumableCount($ItemName) : 0

                $Labels.Add($this.FitText("$($ItemName.PadRight(16)) $($Price.ToString().PadLeft(4))G  (Held: $($Held))", 54))
            }
        } Elseif($this.CurrentView -EQ 'Armory') {
            Foreach($Item in $this.ArmoryEntries) {
                [String]$Tag = ''

                If($null -NE $Hero) {
                    [BattleEquipment]$Equipped = $Hero.EquipmentListing[$Item.Slot] -AS [BattleEquipment]

                    If(($null -NE $Equipped) -AND ($Equipped.Id -EQ $Item.Id)) {
                        $Tag = '[EQP]'
                    } Elseif($null -NE $Hero.ItemInventory.GetEquipmentById($Item.Id)) {
                        $Tag = '[OWN]'
                    }
                }

                [String]$SlotTag = ($Item.Slot -EQ [EquipmentSlot]::Armor) ? 'ARM' : (($Item.Slot -EQ [EquipmentSlot]::Accessory1) ? 'AC1' : 'AC2')
                $Labels.Add($this.FitText("[$($SlotTag)] $($Item.Name.PadRight(16)) $($Item.PurchasePrice.ToString().PadLeft(4))G $($Tag)", 54))
            }
        } Elseif($this.CurrentView -EQ 'SkillShop') {
            For([Int]$Idx = 0; $Idx -LT $this.SkillShopEntries.Count; $Idx++) {
                [BattleAction]$Action = $this.SkillShopEntries[$Idx]
                [Int]$Price           = $this.SkillShopPrices[$Idx]
                [String]$Glyph        = [BattleAction]::GetTypeGlyph($Action.Type)
                [String]$CompatTag    = '[OK]'
                [String]$OwnTag       = ''

                If($null -NE $Hero) {
                    If($Hero.CanEquipAction($Action) -EQ $false) {
                        $CompatTag = '[X ]'
                    }

                    If($Hero.ActionInventory.IsActionInInventory($Action.Name) -EQ $true) {
                        $OwnTag = '[LRN]'
                    }
                }

                $Labels.Add($this.FitText("$($Glyph) $($Action.Name.PadRight(15)) $($Price.ToString().PadLeft(4))G $($CompatTag) $($OwnTag)", 54))
            }
        }

        If($Labels.Count -EQ 0) {
            $Labels.Add('(Nothing Available)')
        }

        $this.ServiceList.SetItems($Labels.ToArray())

        If(($PrevSelected -GE 0) -AND ($PrevSelected -LT $Labels.Count)) {
            $this.ServiceList.SelectIndex($PrevSelected)
        }

        $this.RefreshSelectionDetails()
    }

    [Void]RefreshSelectionDetails() {
        [Int]$Idx           = $this.ServiceList.SelectedIndex
        [PlayerEntity]$Hero = $this.GetSelectedHero()

        If($this.CurrentView -EQ 'ItemShop') {
            If(($Idx -GE 0) -AND ($Idx -LT $this.ItemShopEntries.Count)) {
                [Hashtable]$Entry = $this.ItemShopEntries[$Idx]

                $this.DetailLabel1.SetText($this.FitText([String]$Entry['Description'], 58))
            } Else {
                $this.DetailLabel1.SetText('')
            }

            If($null -NE $Hero) {
                [Int]$MpVal = ($Hero.Stats.ContainsKey([StatId]::MagicPoints) -EQ $true) ? $Hero.Stats[[StatId]::MagicPoints].Counter.Value : 0
                [Int]$MpMax = ($Hero.Stats.ContainsKey([StatId]::MagicPoints) -EQ $true) ? $Hero.Stats[[StatId]::MagicPoints].Counter.Ceiling : 0

                $this.DetailLabel2.SetText($this.FitText("Target: $($Hero.Name) HP $($Hero.GetCurrentHp())/$($Hero.GetMaxHp()) MP $($MpVal)/$($MpMax)", 58))
            } Else {
                $this.DetailLabel2.SetText('')
            }
        } Elseif($this.CurrentView -EQ 'Armory') {
            If(($Idx -GE 0) -AND ($Idx -LT $this.ArmoryEntries.Count)) {
                [BattleEquipment]$Item = $this.ArmoryEntries[$Idx]

                $this.DetailLabel1.SetText($this.FitText("Stats: $($Item.GetSummaryText())", 58))
            } Else {
                $this.DetailLabel1.SetText('')
            }

            If($null -NE $Hero) {
                [BattleEquipment]$A = $Hero.EquipmentListing[[EquipmentSlot]::Armor] -AS [BattleEquipment]
                [BattleEquipment]$B = $Hero.EquipmentListing[[EquipmentSlot]::Accessory1] -AS [BattleEquipment]
                [BattleEquipment]$C = $Hero.EquipmentListing[[EquipmentSlot]::Accessory2] -AS [BattleEquipment]
                [String]$AName      = ($null -NE $A) ? $A.Name : 'None'
                [String]$BName      = ($null -NE $B) ? $B.Name : 'None'
                [String]$CName      = ($null -NE $C) ? $C.Name : 'None'

                $this.DetailLabel2.SetText($this.FitText("Eqp: $($AName) / $($BName) / $($CName)", 58))
            } Else {
                $this.DetailLabel2.SetText('')
            }
        } Elseif($this.CurrentView -EQ 'SkillShop') {
            If(($Idx -GE 0) -AND ($Idx -LT $this.SkillShopEntries.Count)) {
                [BattleAction]$Act = $this.SkillShopEntries[$Idx]
                [String]$School    = [BattleAction]::IsNeutralSchool($Act.Type) ? 'Neutral' : "$($Act.Type)".Replace('Elemental', '')

                $this.DetailLabel1.SetText($this.FitText("[$($School)] Pow:$($Act.EffectValue) Uses:$($Act.Uses.Ceiling) - $($Act.Description)", 58))
            } Else {
                $this.DetailLabel1.SetText('')
            }

            If($null -NE $Hero) {
                [BattleAction]$EquippedAct = $Hero.ActionListing[$this.SelectedActionSlot] -AS [BattleAction]
                [String]$CurSlotName       = ($null -NE $EquippedAct) ? $EquippedAct.Name : '(Empty)'
                [String]$HeroSchool        = "$($Hero.Affinity)".Replace('Elemental', '')

                $this.DetailLabel2.SetText($this.FitText("$($Hero.Name) [$($HeroSchool)] | Slot $($this.SelectedActionSlot): $($CurSlotName)", 58))
            } Else {
                $this.DetailLabel2.SetText('')
            }
        }
    }

    [Void]CycleSelectedHero() {
        If(($null -EQ $this.BoundParty) -OR ($this.BoundParty.Count -EQ 0)) {
            Return
        }

        $this.SelectedHeroIndex = ($this.SelectedHeroIndex + 1) % $this.BoundParty.Count

        $this.RefreshHeader()
        $this.RefreshServiceList()
        $this.SetFeedback("Selected hero: $($this.GetSelectedHero().Name).", [ColorLibrary]::AppleCyanLight)
    }

    [Void]CycleTargetActionSlot() {
        [ActionSlot[]]$Slots = @([ActionSlot]::A, [ActionSlot]::B, [ActionSlot]::C, [ActionSlot]::D)
        [Int]$CurIdx         = [Array]::IndexOf($Slots, $this.SelectedActionSlot)
        [Int]$NextIdx        = ($CurIdx -LT 0) ? 0 : (($CurIdx + 1) % $Slots.Length)

        $this.SelectedActionSlot = $Slots[$NextIdx]

        $this.CycleSlotButton.SetLabel("Slot $($this.SelectedActionSlot)")
        $this.RefreshSelectionDetails()
        $this.SetFeedback("Target action slot: $($this.SelectedActionSlot).", [ColorLibrary]::AppleCyanLight)
    }

    [Boolean]UseInnService() {
        [Int]$InnCost = $this.GetInnCost()

        If($this.TrySpendGold($InnCost) -EQ $false) {
            $this.SetFeedback("Need $($InnCost)G for the Inn! (Have $($this.GetPartyGold())G)", [ColorLibrary]::BattleHpDanger)

            Return $false
        }

        Foreach($Member in $this.BoundParty) {
            If($null -NE $Member) {
                $Member.ResetForBattle()
            }
        }

        $this.RefreshHeader()
        $this.SetFeedback("Rested at the Inn (-$($InnCost)G). Party fully restored!", [ColorLibrary]::BattleHpSafe)

        Return $true
    }

    [Boolean]ApplySupplyEffects(
        [Hashtable]$Entry
    ) {
        [Boolean]$PartyWide   = [Boolean]$Entry['PartyWide']
        [Boolean]$FullRestore = [Boolean]$Entry['FullRestore']
        [Int]$HpHeal          = [Int]$Entry['HpHeal']
        [Int]$MpHeal          = [Int]$Entry['MpHeal']
        [String]$ItemName     = [String]$Entry['Name']

        [List[PlayerEntity]]$Targets = [List[PlayerEntity]]::new()

        If($PartyWide -EQ $true) {
            Foreach($Member in $this.BoundParty) {
                If($null -NE $Member) {
                    $Targets.Add($Member)
                }
            }
        } Else {
            [PlayerEntity]$Selected = $this.GetSelectedHero()

            If($null -NE $Selected) {
                $Targets.Add($Selected)
            }
        }

        If($Targets.Count -EQ 0) {
            Return $false
        }

        Foreach($Target in $Targets) {
            If($FullRestore -EQ $true) {
                $Target.ResetForBattle()
            } Else {
                If($HpHeal -GT 0) {
                    [EntityStat]$HpStat = $Target.Stats[[StatId]::HitPoints] -AS [EntityStat]

                    $HpStat.Counter.SetValue($HpStat.Counter.Value + $HpHeal)
                }

                If($MpHeal -GT 0) {
                    If($Target.Stats.ContainsKey([StatId]::MagicPoints) -EQ $true) {
                        [EntityStat]$MpStat = $Target.Stats[[StatId]::MagicPoints] -AS [EntityStat]

                        $MpStat.Counter.SetValue($MpStat.Counter.Value + $MpHeal)
                    }

                    If($ItemName -EQ 'Mana Vial') {
                        Foreach($SlotKey in $Target.ActionListing.Keys) {
                            [BattleAction]$Act = $Target.ActionListing[$SlotKey] -AS [BattleAction]

                            If($null -NE $Act) {
                                $Act.Uses.SetValue($Act.Uses.Value + 3)
                            }
                        }
                    }
                }
            }
        }

        Return $true
    }

    [Boolean]BuyOrUseItem(
        [Int]$ItemIdx,
        [Boolean]$UseImmediately
    ) {
        If(($ItemIdx -LT 0) -OR ($ItemIdx -GE $this.ItemShopEntries.Count) -OR ($this.BoundParty.Count -EQ 0)) {
            Return $false
        }

        [Hashtable]$Entry  = $this.ItemShopEntries[$ItemIdx]
        [String]$ItemName  = [String]$Entry['Name']
        [Int]$Price        = [Int]$Entry['Price']
        [PlayerEntity]$Bag = $this.BoundParty[0]

        If($UseImmediately -EQ $false) {
            If($this.TrySpendGold($Price) -EQ $false) {
                $this.SetFeedback("Not enough Gold for $($ItemName) ($($Price)G).", [ColorLibrary]::BattleHpDanger)

                Return $false
            }

            $Bag.ItemInventory.AddConsumable($ItemName, 1)
            $this.RefreshHeader()
            $this.RefreshServiceList()
            $this.SetFeedback("Bought $($ItemName) (-$($Price)G). Held: $($Bag.ItemInventory.GetConsumableCount($ItemName)).", [ColorLibrary]::BattleHpSafe)

            Return $true
        }

        [Int]$HeldCount = $Bag.ItemInventory.GetConsumableCount($ItemName)

        If($HeldCount -GT 0) {
            $Bag.ItemInventory.ConsumeItem($ItemName) | Out-Null
            $this.ApplySupplyEffects($Entry) | Out-Null
            $this.RefreshHeader()
            $this.RefreshServiceList()
            $this.SetFeedback("Used held $($ItemName)! Remaining: $($Bag.ItemInventory.GetConsumableCount($ItemName)).", [ColorLibrary]::BattleHpSafe)

            Return $true
        }

        If($this.TrySpendGold($Price) -EQ $false) {
            $this.SetFeedback("None held and need $($Price)G for $($ItemName).", [ColorLibrary]::BattleHpDanger)

            Return $false
        }

        $this.ApplySupplyEffects($Entry) | Out-Null
        $this.RefreshHeader()
        $this.RefreshServiceList()
        $this.SetFeedback("Bought and used $($ItemName) (-$($Price)G)!", [ColorLibrary]::BattleHpSafe)

        Return $true
    }

    [Boolean]BuyOrEquipEquipment(
        [Int]$EquipIdx,
        [Boolean]$AllowBuy
    ) {
        [PlayerEntity]$Hero = $this.GetSelectedHero()

        If(($null -EQ $Hero) -OR ($EquipIdx -LT 0) -OR ($EquipIdx -GE $this.ArmoryEntries.Count)) {
            Return $false
        }

        [BattleEquipment]$Item   = $this.ArmoryEntries[$EquipIdx]
        [BattleEquipment]$Owned  = $Hero.ItemInventory.GetEquipmentById($Item.Id)

        If($null -EQ $Owned) {
            If($AllowBuy -EQ $false) {
                $this.SetFeedback("$($Hero.Name) does not own $($Item.Name) yet.", [ColorLibrary]::AppleYellowLight)

                Return $false
            }

            If($this.TrySpendGold($Item.PurchasePrice) -EQ $false) {
                $this.SetFeedback("Need $($Item.PurchasePrice)G to buy $($Item.Name).", [ColorLibrary]::BattleHpDanger)

                Return $false
            }

            $Hero.ItemInventory.AddEquipment($Item)
            $Hero.EquipItem($Item.Slot, $Item) | Out-Null
            $this.RefreshHeader()
            $this.RefreshServiceList()
            $this.SetFeedback("Bought & equipped $($Item.Name) (-$($Item.PurchasePrice)G)!", [ColorLibrary]::BattleHpSafe)

            Return $true
        }

        $Hero.EquipItem($Owned.Slot, $Owned) | Out-Null
        $this.RefreshServiceList()
        $this.SetFeedback("$($Hero.Name) equipped $($Owned.Name).", [ColorLibrary]::AppleCyanLight)

        Return $true
    }

    [Boolean]BuyOrEquipSkill(
        [Int]$SkillIdx,
        [Boolean]$AllowBuy
    ) {
        [PlayerEntity]$Hero = $this.GetSelectedHero()

        If(($null -EQ $Hero) -OR ($SkillIdx -LT 0) -OR ($SkillIdx -GE $this.SkillShopEntries.Count)) {
            Return $false
        }

        [BattleAction]$Action = $this.SkillShopEntries[$SkillIdx]
        [Int]$Price           = $this.SkillShopPrices[$SkillIdx]
        [Boolean]$AlreadyKnow = $Hero.ActionInventory.IsActionInInventory($Action.Name)

        If($AlreadyKnow -EQ $false) {
            If($AllowBuy -EQ $false) {
                $this.SetFeedback("$($Hero.Name) has not learned $($Action.Name) yet.", [ColorLibrary]::AppleYellowLight)

                Return $false
            }

            If($this.TrySpendGold($Price) -EQ $false) {
                $this.SetFeedback("Need $($Price)G to learn $($Action.Name).", [ColorLibrary]::BattleHpDanger)

                Return $false
            }

            $Hero.ActionInventory.Add($Action) | Out-Null
        }

        If($Hero.EquipAction($this.SelectedActionSlot, $Action) -EQ $true) {
            $this.RefreshHeader()
            $this.RefreshServiceList()

            [String]$CostNote = ($AlreadyKnow -EQ $false) ? " (-$($Price)G)" : ''
            $this.SetFeedback("$($Hero.Name) equipped $($Action.Name) in Slot $($this.SelectedActionSlot)$($CostNote)!", [ColorLibrary]::BattleHpSafe)

            Return $true
        }

        $this.RefreshHeader()
        $this.RefreshServiceList()

        If($AlreadyKnow -EQ $false) {
            $this.SetFeedback("Learned $($Action.Name) (-$($Price)G), but affinity disjoint for equip.", [ColorLibrary]::AppleYellowLight)

            Return $true
        }

        $this.SetFeedback("Cannot equip $($Action.Name): affinity mismatch with $($Hero.Name).", [ColorLibrary]::BattleHpDanger)

        Return $false
    }

    [String]GetCurrentRumor() {
        If(($null -EQ $this.BoundWorldMap) -OR ($null -EQ $this.BoundWorldMap.PubRumors) -OR ($this.BoundWorldMap.PubRumors.Count -EQ 0)) {
            Return 'The tavern is quiet tonight. No rumors on the frontier yet.'
        }

        [Int]$SafeIdx = [Math]::Clamp($this.RumorIndex, 0, ($this.BoundWorldMap.PubRumors.Count - 1))

        Return $this.BoundWorldMap.PubRumors[$SafeIdx]
    }

    [Void]CycleRumor(
        [Int]$Delta
    ) {
        If(($null -EQ $this.BoundWorldMap) -OR ($null -EQ $this.BoundWorldMap.PubRumors) -OR ($this.BoundWorldMap.PubRumors.Count -EQ 0)) {
            $this.RumorIndex = 0
            $this.RefreshPubRumorDisplay()

            Return
        }

        [Int]$Count      = $this.BoundWorldMap.PubRumors.Count
        $this.RumorIndex = (($this.RumorIndex + $Delta) % $Count + $Count) % $Count

        $this.RefreshPubRumorDisplay()
    }

    [List[String]]WrapTextLines(
        [String]$Text,
        [Int]$MaxLen
    ) {
        [List[String]]$Result = [List[String]]::new()

        If([String]::IsNullOrEmpty($Text) -EQ $true) {
            Return $Result
        }

        [String]$Remain = $Text.Trim()

        While($Remain.Length -GT $MaxLen) {
            [Int]$SplitIdx = $Remain.LastIndexOf(' ', $MaxLen)

            If($SplitIdx -LE 0) {
                $SplitIdx = $MaxLen
            }

            $Result.Add($Remain.Substring(0, $SplitIdx).TrimEnd())

            $Remain = $Remain.Substring($SplitIdx).TrimStart()
        }

        If($Remain.Length -GT 0) {
            $Result.Add($Remain)
        }

        Return $Result
    }

    [Void]RefreshPubRumorDisplay() {
        [Int]$TotalRumors = (($null -NE $this.BoundWorldMap) -AND ($null -NE $this.BoundWorldMap.PubRumors)) ? $this.BoundWorldMap.PubRumors.Count : 0
        [String]$Counter  = ($TotalRumors -GT 0) ? "Rumor $($this.RumorIndex + 1) of $($TotalRumors):" : 'No Rumors Available:'

        $this.DetailLabel1.SetText($Counter)

        [List[String]]$Wrapped = $this.WrapTextLines($this.GetCurrentRumor(), [UITownOverlayPanel]::MaxContentCols)

        For([Int]$Idx = 0; $Idx -LT [UITownOverlayPanel]::MaxRumorLines; $Idx++) {
            [String]$LineText = ($Idx -LT $Wrapped.Count) ? $Wrapped[$Idx] : ''

            $this.RumorLineLabels[$Idx].SetText($LineText)
        }
    }

    [Void]InvokePrimaryViewAction() {
        [Int]$SelectedIdx = $this.ServiceList.SelectedIndex

        If($this.CurrentView -EQ 'ItemShop') {
            $this.BuyOrUseItem($SelectedIdx, $false) | Out-Null
        } Elseif($this.CurrentView -EQ 'Armory') {
            $this.BuyOrEquipEquipment($SelectedIdx, $true) | Out-Null
        } Elseif($this.CurrentView -EQ 'SkillShop') {
            $this.BuyOrEquipSkill($SelectedIdx, $true) | Out-Null
        } Elseif($this.CurrentView -EQ 'Pub') {
            $this.CycleRumor(1)
        }
    }

    [Void]InvokeSecondaryViewAction() {
        [Int]$SelectedIdx = $this.ServiceList.SelectedIndex

        If($this.CurrentView -EQ 'ItemShop') {
            $this.BuyOrUseItem($SelectedIdx, $true) | Out-Null
        } Elseif($this.CurrentView -EQ 'Armory') {
            $this.BuyOrEquipEquipment($SelectedIdx, $false) | Out-Null
        } Elseif($this.CurrentView -EQ 'SkillShop') {
            $this.BuyOrEquipSkill($SelectedIdx, $false) | Out-Null
        } Elseif($this.CurrentView -EQ 'Pub') {
            $this.CycleRumor(-1)
        }
    }

    [Void]Update(
        [Context]$Context
    ) {
        [List[ConsoleKeyInfo]]$OriginalKeys = $null

        If(($null -NE $Context) -AND ($Context.References.ContainsKey([SMState]::ContextKeysPressed) -EQ $true)) {
            $OriginalKeys = $Context.References[[SMState]::ContextKeysPressed]
        }

        [List[ConsoleKeyInfo]]$PassThroughKeys = [List[ConsoleKeyInfo]]::new()

        If($null -NE $OriginalKeys) {
            Foreach($KeyInfo in $OriginalKeys) {
                If($KeyInfo.Key -EQ [ConsoleKey]::Tab) {
                    If(($KeyInfo.Modifiers -BAND [ConsoleModifiers]::Shift) -EQ [ConsoleModifiers]::Shift) {
                        $this.FocusPrevious($Context)
                    } Else {
                        $this.FocusNext($Context)
                    }
                } Elseif(($KeyInfo.Key -EQ [ConsoleKey]::Escape) -OR ($KeyInfo.Key -EQ [ConsoleKey]::Backspace)) {
                    If($this.CurrentView -NE 'Main') {
                        $this.OpenSubView('Main', $Context)
                    } Else {
                        $this.CloseRequested = $true
                    }
                } Elseif($this.CurrentView -EQ 'Main') {
                    If($KeyInfo.Key -EQ [ConsoleKey]::UpArrow) {
                        $this.FocusPrevious($Context)
                    } Elseif($KeyInfo.Key -EQ [ConsoleKey]::DownArrow) {
                        $this.FocusNext($Context)
                    } Else {
                        $PassThroughKeys.Add($KeyInfo)
                    }
                } Elseif($this.CurrentView -EQ 'Pub') {
                    If($KeyInfo.Key -EQ [ConsoleKey]::LeftArrow) {
                        $this.CycleRumor(-1)
                    } Elseif($KeyInfo.Key -EQ [ConsoleKey]::RightArrow) {
                        $this.CycleRumor(1)
                    } Else {
                        $PassThroughKeys.Add($KeyInfo)
                    }
                } Else {
                    If($KeyInfo.Key -EQ [ConsoleKey]::H) {
                        $this.CycleSelectedHero()
                    } Elseif(($KeyInfo.Key -EQ [ConsoleKey]::S) -AND ($this.CurrentView -EQ 'SkillShop')) {
                        $this.CycleTargetActionSlot()
                    } Elseif(($this.ServiceList.IsFocused() -EQ $true) -AND ($KeyInfo.Key -EQ [ConsoleKey]::Enter)) {
                        $this.InvokePrimaryViewAction()
                    } Else {
                        $PassThroughKeys.Add($KeyInfo)
                    }
                }
            }

            $Context.References[[SMState]::ContextKeysPressed] = $PassThroughKeys
        }

        ([UIPanel]$this).Update($Context)

        If(($null -NE $Context) -AND ($null -NE $OriginalKeys)) {
            $Context.References[[SMState]::ContextKeysPressed] = $OriginalKeys
        }
    }

    [Void]Draw() {
        If(($this.InteriorDirty -EQ $true) -AND ($this.Width -GT 1) -AND ($this.Height -GT 1)) {
            [String]$ClearPayload = ''
            [String]$BlankRow     = ' ' * ($this.Width - 1)
            [Int]$StartRow        = $this.LeftTop.Row.Value + 1
            [Int]$EndRow          = $this.RightBottom.Row.Value - 1
            [Int]$StartColumn     = $this.LeftTop.Column.Value + 1

            For([Int]$RowIdx = $StartRow; $RowIdx -LE $EndRow; $RowIdx++) {
                [ATCoordinates]$RowCoord = [ATCoordinates]::new($RowIdx, $StartColumn)
                $ClearPayload           += "$($RowCoord.ToAnsiControlSequenceString())$($BlankRow)"
            }

            If($ClearPayload.Length -GT 0) {
                Write-Host "$($ClearPayload)" -NoNewline
            }

            $this.InteriorDirty = $false
        }

        ([UIPanel]$this).Draw()
    }
}
