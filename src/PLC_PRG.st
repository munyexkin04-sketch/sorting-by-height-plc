// Sorting by Height - main program
// Author: Zvoushe Munyaradzi

PROGRAM PLC_PRG
VAR
    // ===== SETTING: FALSE = low left, high right.  TRUE = the opposite =====
    bSwapExits      : BOOL := FALSE;

    // Sequence
    iStep           : INT := 1;      // 1=load 2=settle 3=transfer 4=clear
    bHighSeen       : BOOL := FALSE; // tall box was seen in the height gate
    bGoRight        : BOOL := FALSE; // direction for the current box
    bEntrySeen      : BOOL := FALSE; // pallet has reached the side conveyor

    // Commands
    bStartCmd       : BOOL;
    bStopCmd        : BOOL;
    bEStopCmd       : BOOL;
    bResetCmd       : BOOL;

    // Previous values (edge detection)
    bStartPrev      : BOOL := FALSE;
    bResetPrev      : BOOL := FALSE;
    bLeftExitPrev   : BOOL := FALSE;
    bRightExitPrev  : BOOL := FALSE;

    // Timers
    tonConnLost     : TON;
    tonSettle       : TON;
    tonClear        : TON;
    tonLoadFault    : TON;
    tonTransFault   : TON;
    tonFlashOn      : TON;
    tonFlashOff     : TON;
    bFlash          : BOOL := FALSE; // blinks every 0.5 s: proves the PLC is running
END_VAR

// ============ 1. BLINK SIGNAL ============
tonFlashOn(IN := NOT bFlash, PT := T#500ms);
tonFlashOff(IN := bFlash, PT := T#500ms);
IF tonFlashOn.Q THEN
    bFlash := TRUE;
END_IF
IF tonFlashOff.Q THEN
    bFlash := FALSE;
END_IF

// ============ 2. CONNECTION CHECK ============
// These six signals are normally TRUE. All FALSE together = no connection.
GVL_IO.bConnected := GVL_IO.bEStopBtn OR GVL_IO.bStopBtn OR GVL_IO.bAtLeftEntry OR GVL_IO.bAtRightEntry OR GVL_IO.bAtLeftExit OR GVL_IO.bAtRightExit;

// ============ 3. COMMANDS (panel + HMI) ============
bStartCmd := GVL_IO.bStartBtn OR GVL_IO.bHMI_Start;
bResetCmd := GVL_IO.bResetBtn OR GVL_IO.bHMI_Reset;
bStopCmd  := (GVL_IO.bConnected AND NOT GVL_IO.bStopBtn) OR GVL_IO.bHMI_Stop;
bEStopCmd := (GVL_IO.bConnected AND NOT GVL_IO.bEStopBtn) OR GVL_IO.bHMI_EStop;

// ============ 4. MOTORS OFF BY DEFAULT ============
GVL_IO.bConveyorEntry := FALSE;
GVL_IO.bLoad          := FALSE;
GVL_IO.bUnload        := FALSE;
GVL_IO.bTransfLeft    := FALSE;
GVL_IO.bTransfRight   := FALSE;
GVL_IO.bConveyorLeft  := FALSE;
GVL_IO.bConveyorRight := FALSE;

// ============ 5. EMERGENCY STOP AND CONNECTION LOSS ============
IF bEStopCmd THEN
    GVL_IO.iState := 2;
END_IF

tonConnLost(IN := (GVL_IO.iState = 1) AND NOT GVL_IO.bConnected, PT := T#1s);
IF tonConnLost.Q THEN
    GVL_IO.iFaultCode := 1;
    GVL_IO.iState := 3;
END_IF

// ============ 6. STATE MACHINE ============
CASE GVL_IO.iState OF

0:  // ---------- STOPPED ----------
    IF bResetCmd AND NOT bResetPrev THEN
        GVL_IO.iLeftCount  := 0;
        GVL_IO.iRightCount := 0;
    END_IF

    IF bStartCmd AND NOT bStartPrev AND NOT bStopCmd AND GVL_IO.bConnected THEN
        // Transfer and height gate empty: begin with a new box.
        // Otherwise continue with the box that is already there.
        IF NOT GVL_IO.bLoaded AND NOT GVL_IO.bPalletSensor AND NOT GVL_IO.bLowSensor AND NOT GVL_IO.bHighSensor AND GVL_IO.bAtLeftEntry AND GVL_IO.bAtRightEntry THEN
            iStep     := 1;
            bHighSeen := FALSE;
        END_IF
        GVL_IO.iFaultCode := 0;
        GVL_IO.iState     := 1;
    END_IF

1:  // ---------- RUNNING ----------
    // Side conveyors always run and carry the boxes away
    GVL_IO.bConveyorLeft  := TRUE;
    GVL_IO.bConveyorRight := TRUE;

    CASE iStep OF

    1:  // LOAD: bring the pallet onto the transfer and measure the height
        GVL_IO.bConveyorEntry := TRUE;
        GVL_IO.bLoad          := TRUE;
        IF GVL_IO.bHighSensor THEN
            bHighSeen := TRUE;
        END_IF
        IF GVL_IO.bLoaded THEN
            GVL_IO.bConveyorEntry := FALSE;
            GVL_IO.bLoad          := FALSE;
            IF bHighSeen THEN
                GVL_IO.iBoxType := 2;
            ELSE
                GVL_IO.iBoxType := 1;
            END_IF
            bGoRight   := bHighSeen XOR bSwapExits;
            bEntrySeen := FALSE;
            iStep      := 2;
        END_IF

    2:  // SETTLE: everything stands still before the chains lift
        IF tonSettle.Q THEN
            iStep := 3;
        END_IF

    3:  // TRANSFER: chains move the pallet to the chosen side
        GVL_IO.bTransfRight := bGoRight;
        GVL_IO.bTransfLeft  := NOT bGoRight;
        // Entry sensors are NC: FALSE = pallet is there
        IF (bGoRight AND NOT GVL_IO.bAtRightEntry) OR (NOT bGoRight AND NOT GVL_IO.bAtLeftEntry) THEN
            bEntrySeen := TRUE;
        ELSIF bEntrySeen THEN
            iStep := 4;
        END_IF

    4:  // CLEAR: chains run a little longer so the pallet is fully off
        GVL_IO.bTransfRight := bGoRight;
        GVL_IO.bTransfLeft  := NOT bGoRight;
        IF tonClear.Q THEN
            GVL_IO.bTransfRight := FALSE;
            GVL_IO.bTransfLeft  := FALSE;
            GVL_IO.iBoxType := 0;
            bHighSeen := FALSE;
            iStep := 1;
        END_IF

    END_CASE

    // Count a box when it arrives at the exit sensor (NC: TRUE -> FALSE)
    IF bLeftExitPrev AND NOT GVL_IO.bAtLeftExit AND GVL_IO.bConnected THEN
        GVL_IO.iLeftCount := GVL_IO.iLeftCount + 1;
    END_IF
    IF bRightExitPrev AND NOT GVL_IO.bAtRightExit AND GVL_IO.bConnected THEN
        GVL_IO.iRightCount := GVL_IO.iRightCount + 1;
    END_IF

    IF bStopCmd THEN
        GVL_IO.iState := 0;
    END_IF

2:  // ---------- EMERGENCY: release E-Stop, then Reset ----------
    IF NOT bEStopCmd AND bResetCmd AND NOT bResetPrev THEN
        GVL_IO.iState := 0;
    END_IF

3:  // ---------- FAULT: remove the cause, then Reset ----------
    IF bResetCmd AND NOT bResetPrev THEN
        GVL_IO.iFaultCode := 0;
        GVL_IO.iState := 0;
    END_IF

END_CASE

// ============ 7. TIMERS (called in every scan) ============
tonSettle(IN := (GVL_IO.iState = 1) AND (iStep = 2), PT := T#300ms);
tonClear(IN := (GVL_IO.iState = 1) AND (iStep = 4), PT := T#500ms);
tonLoadFault(IN := (GVL_IO.iState = 1) AND GVL_IO.bFactoryRunning AND (iStep = 1), PT := T#60s);
tonTransFault(IN := (GVL_IO.iState = 1) AND GVL_IO.bFactoryRunning AND (iStep = 3), PT := T#20s);
IF tonLoadFault.Q THEN
    GVL_IO.iFaultCode := 2;
    GVL_IO.iState := 3;
END_IF
IF tonTransFault.Q THEN
    GVL_IO.iFaultCode := 3;
    GVL_IO.iState := 3;
END_IF

// ============ 8. MOTORS ONLY IN RUNNING ============
IF GVL_IO.iState <> 1 THEN
    GVL_IO.bConveyorEntry := FALSE;
    GVL_IO.bLoad          := FALSE;
    GVL_IO.bTransfLeft    := FALSE;
    GVL_IO.bTransfRight   := FALSE;
    GVL_IO.bConveyorLeft  := FALSE;
    GVL_IO.bConveyorRight := FALSE;
END_IF

// ============ 9. LIGHTS AND COUNTER ============
GVL_IO.bStartLight := (GVL_IO.iState = 1);
GVL_IO.bStopLight  := (GVL_IO.iState = 0);
GVL_IO.bResetLight := (GVL_IO.iState >= 2) AND bFlash;
GVL_IO.wCounter    := INT_TO_WORD(GVL_IO.iLeftCount + GVL_IO.iRightCount);

// ============ 10. REMEMBER VALUES FOR THE NEXT SCAN ============
bStartPrev     := bStartCmd;
bResetPrev     := bResetCmd;
bLeftExitPrev  := GVL_IO.bAtLeftExit;
bRightExitPrev := GVL_IO.bAtRightExit;
GVL_IO.bHMI_Start := FALSE;
GVL_IO.bHMI_Stop  := FALSE;
GVL_IO.bHMI_Reset := FALSE;

// ============ 11. HMI TEXTS ============
GVL_IO.bAlarm      := (GVL_IO.iState >= 2);
GVL_IO.iTotalCount := GVL_IO.iLeftCount + GVL_IO.iRightCount;

CASE GVL_IO.iBoxType OF
1:
    GVL_IO.sBoxType := 'Low';
2:
    GVL_IO.sBoxType := 'High';
ELSE
    GVL_IO.sBoxType := '-';
END_CASE

CASE GVL_IO.iState OF
0:
    IF GVL_IO.bConnected THEN
        GVL_IO.sStatus := 'STOPPED: press START';
    ELSE
        GVL_IO.sStatus := 'STOPPED: Factory I/O is not connected';
    END_IF
1:
    IF iStep = 1 THEN
        GVL_IO.sStatus := 'RUNNING: loading a box';
    ELSIF bGoRight THEN
        GVL_IO.sStatus := 'RUNNING: moving the box right';
    ELSE
        GVL_IO.sStatus := 'RUNNING: moving the box left';
    END_IF
2:
    GVL_IO.sStatus := 'EMERGENCY STOP: release E-STOP, then press RESET';
3:
    CASE GVL_IO.iFaultCode OF
    1:
        GVL_IO.sStatus := 'FAULT: connection lost. Reconnect, then RESET';
    2:
        GVL_IO.sStatus := 'FAULT: no box arrived. Check entry, then RESET';
    3:
        GVL_IO.sStatus := 'FAULT: box stuck on transfer. Clear it, then RESET';
    END_CASE
END_CASE
