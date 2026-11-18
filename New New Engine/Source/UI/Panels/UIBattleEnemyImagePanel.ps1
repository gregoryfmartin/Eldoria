using namespace System

Set-StrictMode -Version Latest





###############################################################################
#
# UI BATTLE ENEMY IMAGE PANEL
#
# TOP-RIGHT BATTLE PANEL DISPLAYING THE 37X15 ENEMY SPRITE INSIDE ITS BORDER
# ALONG WITH THE LIVING ENEMY COUNT.
#
###############################################################################

Class UIBattleEnemyImagePanel : UIPanel {
    Static [Int]$WindowLTRow      = 1
    Static [Int]$WindowLTColumn   = 42
    Static [Int]$WindowRBRow      = 17
    Static [Int]$WindowRBColumn   = 80
    Static [Int]$ImageOriginRow   = 2
    Static [Int]$ImageOriginCol   = 43

    [Boolean]$ImageDirty
    [EnemyEntityImage]$EnemyImage
    [String]$CachedSpecies
    [Int]$CachedAliveCount
    [Int]$CachedTotalCount
    [String]$CachedTitle

    UIBattleEnemyImagePanel() : base() {
        $this.LeftTop = [ATCoordinates]::new(
            [UIBattleEnemyImagePanel]::WindowLTRow,
            [UIBattleEnemyImagePanel]::WindowLTColumn
        )
        $this.RightBottom = [ATCoordinates]::new(
            [UIBattleEnemyImagePanel]::WindowRBRow,
            [UIBattleEnemyImagePanel]::WindowRBColumn
        )

        $this.UpdateDimensions()
        $this.SetupTitle('Enemy', [ColorLibrary]::TextColor)

        $this.ImageDirty       = $true
        $this.EnemyImage       = [EEIEmpty]::new()
        $this.CachedSpecies    = ''
        $this.CachedAliveCount = -1
        $this.CachedTotalCount = -1
        $this.CachedTitle      = 'Enemy'
    }

    [ATCoordinates]GetImageOrigin() {
        Return [ATCoordinates]::new(
            [UIBattleEnemyImagePanel]::ImageOriginRow,
            [UIBattleEnemyImagePanel]::ImageOriginCol
        )
    }

    [Void]SetAllElementsDirty() {
        ([UIPanel]$this).SetAllElementsDirty()

        $this.ImageDirty = $true
    }

    [Void]SyncWithManager(
        [BattleManager]$Manager
    ) {
        If(($null -EQ $Manager) -OR ($Manager.EnemySquad.Count -EQ 0)) {
            Return
        }

        [EnemyEntity]$Lead     = $Manager.EnemySquad[0]
        [Int]$AliveCount       = 0
        [Int]$TotalCount       = $Manager.EnemySquad.Count

        Foreach($Enemy in $Manager.EnemySquad) {
            If($Enemy.IsAlive() -EQ $true) {
                $AliveCount++
            }
        }

        [String]$NextTitle = "$($Lead.SpeciesName) ($($AliveCount)/$($TotalCount))"

        If($NextTitle -NE $this.CachedTitle) {
            $this.CachedTitle = $NextTitle

            $this.SetupTitle($NextTitle, $Lead.NameColor)
        }

        If(($Lead.SpeciesName -NE $this.CachedSpecies) -OR ($this.CachedTotalCount -NE $TotalCount)) {
            $this.CachedSpecies    = $Lead.SpeciesName
            $this.CachedTotalCount = $TotalCount
            $this.EnemyImage       = ($null -NE $Lead.Image) ? $Lead.Image : [EEIEmpty]::new()
            $this.ImageDirty       = $true
        }

        If($AliveCount -NE $this.CachedAliveCount) {
            $this.CachedAliveCount = $AliveCount

            If($AliveCount -EQ 0) {
                $this.SetBorderColor([ColorLibrary]::BattleBorderDefeated)
            } Else {
                $this.SetBorderColor([ColorLibrary]::WindowBorderActiveColor)
            }
        }
    }

    [Void]Draw() {
        ([UIPanel]$this).Draw()

        If(($this.IsActive() -EQ $true) -AND ($this.ImageDirty -EQ $true) -AND ($null -NE $this.EnemyImage)) {
            [String]$ImgSeq = $this.EnemyImage.ToAnsiControlSequenceString()

            If($ImgSeq.Length -GT 0) {
                Write-Host "$($ImgSeq)" -NoNewline
            }

            $this.ImageDirty = $false
        }
    }
}
