{attribute 'qualified_only'}
VAR_GLOBAL
    // ===== SENSORS: Factory I/O -> PLC (Coils) =====
    bHighSensor     : BOOL;    // Coil 0   TRUE = tall box in the height gate
    bLowSensor      : BOOL;    // Coil 1   TRUE = box in the height gate
    bPalletSensor   : BOOL;    // Coil 2   TRUE = pallet in the height gate
    bLoaded         : BOOL;    // Coil 3   TRUE = pallet is fully on the transfer
    bAtLeftEntry    : BOOL;    // Coil 4   NC: TRUE = free, FALSE = pallet there
    bAtLeftExit     : BOOL;    // Coil 5   NC: TRUE = free, FALSE = pallet there
    bAtRightEntry   : BOOL;    // Coil 6   NC: TRUE = free, FALSE = pallet there
    bAtRightExit    : BOOL;    // Coil 7   NC: TRUE = free, FALSE = pallet there
    bStartBtn       : BOOL;    // Coil 8   TRUE = pressed
    bResetBtn       : BOOL;    // Coil 9   TRUE = pressed
    bStopBtn        : BOOL;    // Coil 10  NC: TRUE = not pressed
    bEStopBtn       : BOOL;    // Coil 11  NC: TRUE = not pressed
    bAutoMode       : BOOL;    // Coil 12  selector switch (not used by the program)
    bFactoryRunning : BOOL;    // Coil 13  TRUE = Factory I/O is in Play mode

    // ===== ACTUATORS: PLC -> Factory I/O (Discrete Inputs) =====
    bConveyorEntry  : BOOL;    // Input 0
    bLoad           : BOOL;    // Input 1  transfer rollers forward
    bUnload         : BOOL;    // Input 2  transfer rollers backward (not used)
    bTransfLeft     : BOOL;    // Input 3  transfer chains to the left
    bTransfRight    : BOOL;    // Input 4  transfer chains to the right
    bConveyorLeft   : BOOL;    // Input 5
    bConveyorRight  : BOOL;    // Input 6
    bStartLight     : BOOL;    // Input 7
    bResetLight     : BOOL;    // Input 8
    bStopLight      : BOOL;    // Input 9
    wCounter        : WORD;    // Input Register 0

    // ===== HMI COMMANDS (the PLC sets them back to FALSE) =====
    bHMI_Start      : BOOL;
    bHMI_Stop       : BOOL;
    bHMI_Reset      : BOOL;
    bHMI_EStop      : BOOL;    // toggle: stays TRUE until switched off

    // ===== STATUS (for monitoring and HMI) =====
    iState          : INT := 0;    // 0=STOPPED 1=RUNNING 2=EMERGENCY 3=FAULT
    iFaultCode      : INT := 0;    // 0=none 1=connection lost 2=loading too long 3=transfer too long
    iBoxType        : INT := 0;    // 0=none 1=low 2=high
    iLeftCount      : INT := 0;
    iRightCount     : INT := 0;
    bConnected      : BOOL := FALSE; // TRUE = signals arrive from Factory I/O

    // ===== TEXTS AND LAMPS FOR THE HMI =====
    bAlarm          : BOOL := FALSE;
    iTotalCount     : INT := 0;
    sStatus         : STRING(80) := '';
    sBoxType        : STRING(20) := '';
END_VAR
