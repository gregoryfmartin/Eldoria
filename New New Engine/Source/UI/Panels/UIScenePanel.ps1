using namespace System

Set-StrictMode -Version Latest





###############################################################################
#
# UI SCENE PANEL
#
# CENTERED NAVIGATION VIEWPORT PANEL RENDERING THE 48X18 SCENE IMAGE WITH
# DIRECTIONAL EXIT-CODED BORDER COLORS (OPEN VS. BLOCKED) AND POI TITLE ACCENT.
#
###############################################################################

Class UIScenePanel : UIPanel {
    Static [Int]$WindowLTRow    = 4
    Static [Int]$WindowLTColumn = 16
    Static [Int]$WindowRBRow    = 23
    Static [Int]$WindowRBColumn = 65
    Static [Int]$ImageOriginRow = 5
    Static [Int]$ImageOriginCol = 17
    Static [Int]$MaxTitleLength = 44

    [Boolean]$ImageDirty
    [SceneImage]$CurrentSceneImage
    [String]$CachedTitle
    [TrueColor]$CachedTitleColor
    [String]$CachedSceneKey
    [TrueColor[]]$CachedBorderColors

    UIScenePanel() : base() {
        $this.LeftTop = [ATCoordinates]::new(
            [UIScenePanel]::WindowLTRow,
            [UIScenePanel]::WindowLTColumn
        )
        $this.RightBottom = [ATCoordinates]::new(
            [UIScenePanel]::WindowRBRow,
            [UIScenePanel]::WindowRBColumn
        )

        $this.UpdateDimensions()
        $this.SetupTitle('Scene', [ColorLibrary]::TextColor)

        $this.ImageDirty         = $false
        $this.CurrentSceneImage  = [SIEmpty]::new()
        $this.CachedTitle        = 'Scene'
        $this.CachedTitleColor   = [ColorLibrary]::TextColor
        $this.CachedSceneKey     = ''
        $this.CachedBorderColors = $null

        $this.Subscribe(@{
            'SMUiElementActive_OnEnter' = {
                Param(
                    [Context]$Context
                )

                [UIScenePanel]$SelfPanel = $Context.References[[SMUiElementStateMachine]::ContextSelfElement]

                If($null -NE $SelfPanel.CachedBorderColors) {
                    $SelfPanel.BorderDrawColors = $SelfPanel.CachedBorderColors
                }

                If($null -NE $SelfPanel.CachedTitleColor) {
                    $SelfPanel.TitleColor = $SelfPanel.CachedTitleColor
                }

                If($SelfPanel.CachedSceneKey.Length -GT 0) {
                    $SelfPanel.ImageDirty = $true
                }

                $SelfPanel.SetAllDirty()
            }
        })
    }

    [ATCoordinates]GetImageOrigin() {
        Return [ATCoordinates]::new(
            [UIScenePanel]::ImageOriginRow,
            [UIScenePanel]::ImageOriginCol
        )
    }

    [Void]SetAllElementsDirty() {
        ([UIPanel]$this).SetAllElementsDirty()

        $this.ImageDirty = $true
    }

    [String]FitTitleText(
        [String]$Text
    ) {
        If([String]::IsNullOrEmpty($Text) -EQ $true) {
            Return ''
        }

        If($Text.Length -GT [UIScenePanel]::MaxTitleLength) {
            Return $Text.Substring(0, [UIScenePanel]::MaxTitleLength)
        }

        Return $Text
    }

    [TrueColor]ResolveTitleColor(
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
            Default                    { Return [ColorLibrary]::TextColor }
        }

        Return [ColorLibrary]::TextColor
    }

    [Void]SyncWithTile(
        [MapTile]$Tile,
        [String]$TitleText
    ) {
        If($null -EQ $Tile) {
            Return
        }

        [String]$RawTitle         = ([String]::IsNullOrEmpty($TitleText) -EQ $true) ? "$($Tile.Biome)" : $TitleText
        [String]$SafeTitle        = $this.FitTitleText($RawTitle)
        [TrueColor]$NextTitleClr  = $this.ResolveTitleColor($Tile.PoiType)

        $this.CachedTitle      = $SafeTitle
        $this.CachedTitleColor = $NextTitleClr

        $this.SetupTitle($SafeTitle, $NextTitleClr)

        [Boolean]$ExitNorth = $true
        [Boolean]$ExitSouth = $true
        [Boolean]$ExitEast  = $true
        [Boolean]$ExitWest  = $true

        If(($null -NE $Tile.Exits) -AND ($Tile.Exits.Length -GE 4)) {
            $ExitNorth = [Boolean]$Tile.Exits[0]
            $ExitSouth = [Boolean]$Tile.Exits[1]
            $ExitEast  = [Boolean]$Tile.Exits[2]
            $ExitWest  = [Boolean]$Tile.Exits[3]
        }

        [TrueColor]$NorthColor = ($ExitNorth -EQ $true) ? [ColorLibrary]::NavBorderExitOpen : [ColorLibrary]::NavBorderExitBlocked
        [TrueColor]$SouthColor = ($ExitSouth -EQ $true) ? [ColorLibrary]::NavBorderExitOpen : [ColorLibrary]::NavBorderExitBlocked
        [TrueColor]$EastColor  = ($ExitEast -EQ $true) ? [ColorLibrary]::NavBorderExitOpen : [ColorLibrary]::NavBorderExitBlocked
        [TrueColor]$WestColor  = ($ExitWest -EQ $true) ? [ColorLibrary]::NavBorderExitOpen : [ColorLibrary]::NavBorderExitBlocked

        [TrueColor[]]$BorderColors = New-Object 'TrueColor[]' 8
        $BorderColors[[WindowBorderPart]::LeftTop]     = $NorthColor
        $BorderColors[[WindowBorderPart]::Top]         = $NorthColor
        $BorderColors[[WindowBorderPart]::RightTop]    = $NorthColor
        $BorderColors[[WindowBorderPart]::Right]       = $EastColor
        $BorderColors[[WindowBorderPart]::RightBottom] = $SouthColor
        $BorderColors[[WindowBorderPart]::Bottom]      = $SouthColor
        $BorderColors[[WindowBorderPart]::LeftBottom]  = $SouthColor
        $BorderColors[[WindowBorderPart]::Left]        = $WestColor

        $this.CachedBorderColors = $BorderColors
        $this.BorderDrawColors   = $BorderColors
        $this.BorderDrawDirty    = [Boolean[]]@(
            $true,
            $true,
            $true,
            $true
        )
        $this.TitleDirty = $true

        [String]$NextSceneKey = "$($Tile.Biome)|$($Tile.RoadMask)|$($Tile.PoiType)"

        If($NextSceneKey -NE $this.CachedSceneKey) {
            $this.CachedSceneKey    = $NextSceneKey
            $this.CurrentSceneImage = [SceneImageCatalog]::GetSceneImage(
                $Tile.Biome,
                $Tile.RoadMask,
                $Tile.PoiType,
                $this.GetImageOrigin()
            )

            If($null -EQ $this.CurrentSceneImage) {
                $this.CurrentSceneImage = [SIEmpty]::new()
            }

            $this.ImageDirty = $true
        }
    }

    [Void]Draw() {
        ([UIPanel]$this).Draw()

        If(($this.ImageDirty -EQ $true) -AND ($null -NE $this.CurrentSceneImage)) {
            [String]$ImageSeq = $this.CurrentSceneImage.ToAnsiControlSequenceString()

            If($ImageSeq.Length -GT 0) {
                Write-Host "$($ImageSeq)" -NoNewline
            }

            $this.ImageDirty = $false
        }
    }
}
