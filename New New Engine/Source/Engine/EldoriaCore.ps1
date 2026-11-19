using namespace System

Set-StrictMode -Version Latest





###############################################################################
#
# ELDORIA CORE
#
###############################################################################

Class EldoriaCore : GameCore {
    EldoriaCore() {}

    [Void]InitializeStates() {
        $this.GameState = [SMStateMachine]::new('GSInit')

        $this.GameState.AddState([GSInit]::new())
        $this.GameState.AddState([GSSplashScreenA]::new())
        $this.GameState.AddState([GSAnimatedSodaCanTestScreen]::new())
        $this.GameState.AddState([GSUiTestScreen]::new())
        $this.GameState.AddState([GSDialFaceplateTestScreen]::new())
        $this.GameState.AddState([GSCommonElementsTestScreen]::new())
        $this.GameState.AddState([GSBattleTestScreen]::new())
        $this.GameState.AddState([GSWorldMapTestScreen]::new())

        $this.GameState.AddTransition(
            [SMTransition]::new(
                'GSInit',
                'Ready',
                'GSWorldMapTestScreen'
            )
        )
    }
}
