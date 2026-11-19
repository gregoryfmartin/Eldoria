using namespace System
using namespace System.Collections.Generic

Set-StrictMode -Version Latest





###############################################################################
#
# UI WORLD STATUS BAR PANEL
#
# TOP STATUS STRIP DISPLAYING ACTIVE MAP OR FLOOR NAME, CURRENT COORDINATES,
# BIOME, CONCENTRIC RING AND REGION DIFFICULTY TIER, POI BADGE, AND PARTY
# HP/MP/GOLD SUMMARY.
#
###############################################################################

Class UIWorldStatusBarPanel : UIPanel {
    Static [Int]$WindowLTRow    = 1
    Static [Int]$WindowLTColumn = 1
    Static [Int]$WindowRBRow    = 3
    Static [Int]$WindowRBColumn = 80
    Static [Int]$MaxTitleLength = 74

    [UILabel]$LocationLabel
    [UILabel]$RingRegLabel
    [UILabel]$PoiBadgeLabel
    [UILabel]$PartySummaryLabel
    [String]$CachedTitle
    [TrueColor]$CachedTitleColor
    [String]$CachedLocationText
    [TrueColor]$CachedLocationColor
    [String]$CachedRingRegText
    [String]$CachedPoiText
    [TrueColor]$CachedPoiColor
    [String]$CachedPartyText
    [TrueColor]$CachedPartyColor

    UIWorldStatusBarPanel() : base() {
        $this.LeftTop = [ATCoordinates]::new(
            [UIWorldStatusBarPanel]::WindowLTRow,
            [UIWorldStatusBarPanel]::WindowLTColumn
        )
        $this.RightBottom = [ATCoordinates]::new(
            [UIWorldStatusBarPanel]::WindowRBRow,
            [UIWorldStatusBarPanel]::WindowRBColumn
        )

        $this.UpdateDimensions()
        $this.SetupTitle('World Navigation', [ColorLibrary]::TextColor)

        $this.LocationLabel     = [UILabel]::new('', [ATCoordinates]::new(2, 3), [ColorLibrary]::UILabelActive)
        $this.RingRegLabel      = [UILabel]::new('', [ATCoordinates]::new(2, 29), [ColorLibrary]::AppleCyanLight)
        $this.PoiBadgeLabel     = [UILabel]::new('', [ATCoordinates]::new(2, 44), [ColorLibrary]::UILabelInactive)
        $this.PartySummaryLabel = [UILabel]::new('', [ATCoordinates]::new(2, 55), [ColorLibrary]::BattleHpSafe)

        $this.UiElementListing[0] = $this.LocationLabel
        $this.UiElementListing[1] = $this.RingRegLabel
        $this.UiElementListing[2] = $this.PoiBadgeLabel
        $this.UiElementListing[3] = $this.PartySummaryLabel

        $this.CachedTitle         = 'World Navigation'
        $this.CachedTitleColor    = [ColorLibrary]::TextColor
        $this.CachedLocationText  = ''
        $this.CachedLocationColor = [ColorLibrary]::UILabelActive
        $this.CachedRingRegText   = ''
        $this.CachedPoiText       = ''
        $this.CachedPoiColor      = [ColorLibrary]::UILabelInactive
        $this.CachedPartyText     = ''
        $this.CachedPartyColor    = [ColorLibrary]::BattleHpSafe

        $this.Subscribe(@{
            'SMUiElementActive_OnEnter' = {
                Param(
                    [Context]$Context
                )

                [UIWorldStatusBarPanel]$SelfPanel = $Context.References[[SMUiElementStateMachine]::ContextSelfElement]

                If($null -NE $SelfPanel.CachedTitleColor) {
                    $SelfPanel.TitleColor = $SelfPanel.CachedTitleColor
                }
            }
        })
    }

    [String]FitText(
        [String]$Text,
        [Int]$MaxLength
    ) {
        If([String]::IsNullOrEmpty($Text) -EQ $true) {
            Return ''
        }

        If($Text.Length -GT $MaxLength) {
            Return $Text.Substring(0, $MaxLength)
        }

        Return $Text
    }

    [TrueColor]ResolveBiomeColor(
        [BiomeType]$Biome
    ) {
        Switch($Biome) {
            ([BiomeType]::Ocean)           { Return [ColorLibrary]::BiomeOceanColor }
            ([BiomeType]::Plains)          { Return [ColorLibrary]::BiomePlainsColor }
            ([BiomeType]::Highlands)       { Return [ColorLibrary]::BiomeHighlandsColor }
            ([BiomeType]::Forest)          { Return [ColorLibrary]::BiomeForestColor }
            ([BiomeType]::DarkForest)      { Return [ColorLibrary]::BiomeDarkForestColor }
            ([BiomeType]::Tundra)          { Return [ColorLibrary]::BiomeTundraColor }
            ([BiomeType]::HighTundra)      { Return [ColorLibrary]::BiomeHighTundraColor }
            ([BiomeType]::Desert)          { Return [ColorLibrary]::BiomeDesertColor }
            ([BiomeType]::Badlands)        { Return [ColorLibrary]::BiomeBadlandsColor }
            ([BiomeType]::Swamp)           { Return [ColorLibrary]::BiomeSwampColor }
            ([BiomeType]::CaveInterior)    { Return [ColorLibrary]::PoiCaveAccent }
            ([BiomeType]::DungeonInterior) { Return [ColorLibrary]::PoiDungeonAccent }
            Default                        { Return [ColorLibrary]::UILabelActive }
        }

        Return [ColorLibrary]::UILabelActive
    }

    [String]ResolvePoiBadgeText(
        [MapPoiType]$PoiType
    ) {
        Switch($PoiType) {
            ([MapPoiType]::Town)       { Return '[TOWN]' }
            ([MapPoiType]::Cave)       { Return '[CAVE]' }
            ([MapPoiType]::Dungeon)    { Return '[DUNGEON]' }
            ([MapPoiType]::Landmark)   { Return '[LANDMARK]' }
            ([MapPoiType]::StairsUp)   { Return '[STAIRS-U]' }
            ([MapPoiType]::StairsDown) { Return '[STAIRS-D]' }
            ([MapPoiType]::EscapeRope) { Return '[ROPE]' }
            Default                    { Return '[OPEN]' }
        }

        Return '[OPEN]'
    }

    [TrueColor]ResolvePoiBadgeColor(
        [MapPoiType]$PoiType
    ) {
        Switch($PoiType) {
            ([MapPoiType]::Town)       { Return [ColorLibrary]::PoiTownAccent }
            ([MapPoiType]::Cave)       { Return [ColorLibrary]::PoiCaveAccent }
            ([MapPoiType]::Dungeon)    { Return [ColorLibrary]::PoiDungeonAccent }
            ([MapPoiType]::Landmark)   { Return [ColorLibrary]::PoiLandmarkAccent }
            ([MapPoiType]::StairsUp)   { Return [ColorLibrary]::AppleYellowLight }
            ([MapPoiType]::StairsDown) { Return [ColorLibrary]::AppleOrangeLight }
            ([MapPoiType]::EscapeRope) { Return [ColorLibrary]::AppleCyanLight }
            Default                    { Return [ColorLibrary]::UILabelInactive }
        }

        Return [ColorLibrary]::UILabelInactive
    }

    [Void]SyncWithState(
        [WorldMap]$WorldMap,
        [Int]$Row,
        [Int]$Column,
        [MapTile]$Tile,
        [List[PlayerEntity]]$Party
    ) {
        [String]$MapTitle      = 'World'
        [TrueColor]$TitleColor = [ColorLibrary]::TextColor

        If($null -NE $WorldMap) {
            If($WorldMap.IsSubMap -EQ $true) {
                $MapTitle   = "$($WorldMap.Name) [F$($WorldMap.FloorIndex)/$($WorldMap.TotalFloors)]"
                $TitleColor = ($WorldMap.ThemeBiome -EQ [BiomeType]::DungeonInterior) ? [ColorLibrary]::PoiDungeonAccent : [ColorLibrary]::PoiCaveAccent
            } Else {
                $MapTitle   = ([String]::IsNullOrEmpty($WorldMap.Name) -EQ $false) ? $WorldMap.Name : 'Eldoria Overworld'
                $TitleColor = [ColorLibrary]::TextColor
            }
        }

        $MapTitle = $this.FitText($MapTitle, [UIWorldStatusBarPanel]::MaxTitleLength)

        If(($MapTitle -NE $this.CachedTitle) -OR ([Object]::ReferenceEquals($TitleColor, $this.CachedTitleColor) -EQ $false)) {
            $this.CachedTitle      = $MapTitle
            $this.CachedTitleColor = $TitleColor

            $this.SetupTitle($MapTitle, $TitleColor)

            $this.BorderDrawDirty[[WindowBorderPartDirty]::Top] = $true
        }

        [BiomeType]$TileBiome    = ($null -NE $Tile) ? $Tile.Biome : [BiomeType]::Plains
        [Int]$RingVal            = ($null -NE $Tile) ? $Tile.ConcentricRing : 0
        [Int]$RegVal             = ($null -NE $Tile) ? $Tile.RegionCode : 0
        [MapPoiType]$PoiType     = ($null -NE $Tile) ? $Tile.PoiType : [MapPoiType]::None
        [String]$NextLocText     = $this.FitText("($($Row),$($Column)) $($TileBiome)", 25)
        [TrueColor]$NextLocColor = $this.ResolveBiomeColor($TileBiome)

        If($NextLocText -NE $this.CachedLocationText) {
            $this.CachedLocationText = $NextLocText

            $this.LocationLabel.SetText($NextLocText)
        }

        If([Object]::ReferenceEquals($NextLocColor, $this.CachedLocationColor) -EQ $false) {
            $this.CachedLocationColor = $NextLocColor

            $this.LocationLabel.SetActiveColor($NextLocColor)
        }

        [String]$NextRingRegText = $this.FitText("Ring $($RingVal) | Reg $($RegVal)", 14)

        If($NextRingRegText -NE $this.CachedRingRegText) {
            $this.CachedRingRegText = $NextRingRegText

            $this.RingRegLabel.SetText($NextRingRegText)
        }

        [String]$NextPoiText     = $this.FitText($this.ResolvePoiBadgeText($PoiType), 10)
        [TrueColor]$NextPoiColor = $this.ResolvePoiBadgeColor($PoiType)

        If($NextPoiText -NE $this.CachedPoiText) {
            $this.CachedPoiText = $NextPoiText

            $this.PoiBadgeLabel.SetText($NextPoiText)
        }

        If([Object]::ReferenceEquals($NextPoiColor, $this.CachedPoiColor) -EQ $false) {
            $this.CachedPoiColor = $NextPoiColor

            $this.PoiBadgeLabel.SetActiveColor($NextPoiColor)
        }

        [Int]$TotalHp    = 0
        [Int]$TotalMaxHp = 0
        [Int]$TotalMp    = 0
        [Int]$TotalGold  = 0

        If($null -NE $Party) {
            Foreach($Member in $Party) {
                If($null -EQ $Member) {
                    Continue
                }

                $TotalHp    += $Member.GetCurrentHp()
                $TotalMaxHp += $Member.GetMaxHp()

                If($Member.Stats.ContainsKey([StatId]::MagicPoints) -EQ $true) {
                    $TotalMp += $Member.Stats[[StatId]::MagicPoints].Counter.Value
                }

                $TotalGold += $Member.CurrentGold
            }
        }

        [String]$NextPartyText = "HP:$($TotalHp)/$($TotalMaxHp) MP:$($TotalMp) G:$($TotalGold)"

        If($NextPartyText.Length -GT 24) {
            $NextPartyText = "HP:$($TotalHp) MP:$($TotalMp) G:$($TotalGold)"
        }

        $NextPartyText = $this.FitText($NextPartyText, 24)

        [TrueColor]$NextPartyColor = [ColorLibrary]::BattleHpSafe

        If($TotalMaxHp -GT 0) {
            [Double]$HpRatio = ([Double]$TotalHp) / ([Double]$TotalMaxHp)

            If($HpRatio -LE [EntityStat]::DangerThreshold) {
                $NextPartyColor = [ColorLibrary]::BattleHpDanger
            } Elseif($HpRatio -LE [EntityStat]::CautionThreshold) {
                $NextPartyColor = [ColorLibrary]::BattleHpCaution
            }
        }

        If($NextPartyText -NE $this.CachedPartyText) {
            $this.CachedPartyText = $NextPartyText

            $this.PartySummaryLabel.SetText($NextPartyText)
        }

        If([Object]::ReferenceEquals($NextPartyColor, $this.CachedPartyColor) -EQ $false) {
            $this.CachedPartyColor = $NextPartyColor

            $this.PartySummaryLabel.SetActiveColor($NextPartyColor)
        }
    }
}
