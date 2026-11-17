using namespace System

Set-StrictMode -Version Latest





###############################################################################
#
# CONTEXT
#
# THE ONE THING THAT YOU YOUNG WHIPPER SNAPPERS DON'T UNDERSTAND. GET FUCKED.
#
###############################################################################

Class Context {
    [Hashtable]$References

    Context() {
        $this.References = @{}
    }

    Context(
        [Hashtable]$References
    ) {
        $this.References = ($null -EQ $References) ? @{} : $References
    }
}
