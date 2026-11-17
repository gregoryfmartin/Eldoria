using namespace System

Set-StrictMode -Version Latest





###############################################################################
#
# UI CELL SPINNER
#
# A SPINNER THAT OCCUPIES A SINGLE BUFFER CELL.
#
###############################################################################

Class UICellSpinner : UIBase {
    [StringAnimator]$Animator
    [Double]$AnimationSpeedScalar

    UICellSpinner() : base() {
        $this.Animator = [StringAnimator]::new(
            @(
                '|',
                '\',
                '-',
                '/'
            ),
            2 # START WITH SOMETHING SMALL SO I CAN TEST IT
        )
        $this.AnimationSpeedScalar = 1.0 # I'M NOT EVEN SURE I'M GOING TO USE THIS, BUT I'M HANGING ONTO IT FOR THE TIME BEING
        $this.SetUserData("$($this.Animator.GetCurrentFrame())")
        $this.Dirty = $true
    }

    UICellSpinner(
        [Int]$Fps,
        [TrueColor]$ForegroundColor
    ) : base() {
        $this.Animator = [StringAnimator]::new(
            @(
                '|',
                '\',
                '-',
                '/'
            ),
            $Fps
        )
        $this.AnimationSpeedScalar   = 1.0
        $this.Prefix.ForegroundColor = [ATForegroundColor24]::new($ForegroundColor)
        $this.SetUserData("$($this.Animator.GetCurrentFrame())")
        $this.Dirty = $true
    }

    [Void]Update(
        [Context]$Context
    ) {
        ([UIBase]$this).Update($Context)

        [Double]$DeltaTime     = $Context.References[[SMState]::ContextDeltaTime]
        [Int]$PreviousFrameIdx = $this.Animator.CurrentFrameIndex

        $this.Animator.Update($DeltaTime)

        If($this.Animator.CurrentFrameIndex -NE $PreviousFrameIdx) {
            $this.SetUserData("$($this.Animator.GetCurrentFrame())")
            $this.Dirty = $true
        }
    }
}
