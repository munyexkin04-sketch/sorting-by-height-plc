# Technical documentation: Sorting by Height

**Author:** Zvoushe Munyaradzi
**Date:** December 2026

## 1. System description

Pallets with low or high boxes arrive on the entry conveyor. A light gate at the end of the conveyor measures the height. The pallet then stops on a transfer unit, whose chains move it to the left or right side conveyor.

![High box on the right conveyor](../images/scene-high-box.png)

## 2. I/O list

### Sensors: Factory I/O to PLC (Modbus coils)

| Coil | Factory I/O tag | PLC variable | TRUE means |
|---|---|---|---|
| 0 | High sensor | `bHighSensor` | High box in the gate |
| 1 | Low sensor | `bLowSensor` | Box in the gate |
| 2 | Pallet sensor | `bPalletSensor` | Pallet in the gate |
| 3 | Loaded | `bLoaded` | Pallet fully on the transfer |
| 4 | At left entry | `bAtLeftEntry` | Free (NC) |
| 5 | At left exit | `bAtLeftExit` | Free (NC) |
| 6 | At right entry | `bAtRightEntry` | Free (NC) |
| 7 | At right exit | `bAtRightExit` | Free (NC) |
| 8 | Start | `bStartBtn` | Pressed |
| 9 | Reset | `bResetBtn` | Pressed |
| 10 | Stop | `bStopBtn` | Not pressed (NC) |
| 11 | Emergency stop | `bEStopBtn` | Not pressed (NC) |
| 12 | Auto | `bAutoMode` | Auto selected (not used) |
| 13 | FACTORY I/O (Running) | `bFactoryRunning` | Simulation is playing |

### Actuators: PLC to Factory I/O (Modbus discrete inputs)

| Input | Factory I/O tag | PLC variable |
|---|---|---|
| 0 | Conveyor entry | `bConveyorEntry` |
| 1 | Load | `bLoad` |
| 2 | Unload | `bUnload` (not used) |
| 3 | Transf. left | `bTransfLeft` |
| 4 | Transf. right | `bTransfRight` |
| 5 | Conveyor left | `bConveyorLeft` |
| 6 | Conveyor right | `bConveyorRight` |
| 7 | Start light | `bStartLight` |
| 8 | Reset light | `bResetLight` |
| 9 | Stop light | `bStopLight` |
| Input register 0 | Counter | `wCounter` |

![Factory I/O mapping](../images/factory-io-mapping.png)

## 3. Setup

### CODESYS

1. Create a Standard project for **CODESYS Control Win V3 x64** in Structured Text.
2. Add a Global Variable List named `GVL_IO` and paste in `src/GVL_IO.st`.
3. Paste `src/PLC_PRG.st` into `PLC_PRG`: everything up to `END_VAR` goes in the declaration part, the rest in the code part.
4. Add **Ethernet**, then **ModbusTCP Server Device** below it: port 502, bind to adapter off, discrete bit areas on, 16 coils, 16 discrete inputs.
5. Map the bits as in the I/O list, using full paths such as `Application.GVL_IO.bHighSensor`.
6. Under Device, PLC Settings, set **Always update variables** to **Enabled 1**.
7. Build, log in, download and start.

### Factory I/O

1. Open **Sorting by Height (Basic)** and choose the **Modbus TCP/IP Client** driver.
2. Set host `127.0.0.1`, port 502, slave ID 1, Read Digital = **Inputs**, Read Register = **Input Registers**.
3. Assign the tags as in the I/O list, connect and press Play.

### HMI

The HMI screen is part of the CODESYS project. Open `http://localhost:8080/webvisu.htm` while the PLC is running.

## 4. Operation

| Action | Steps |
|---|---|
| Start | Press START |
| Stop | Press STOP. START continues with the same box |
| Emergency stop | Press E-STOP. Everything stops |
| Recover | Release E-STOP, press RESET, then START |
| Clear counters | Press RESET while stopped |

## 5. Program structure

### System states (`iState`)

| Value | State | Behaviour |
|---|---|---|
| 0 | Stopped | Motors off, waits for START |
| 1 | Running | Sorting sequence active |
| 2 | Emergency | Motors off, needs RESET |
| 3 | Fault | Motors off, needs RESET |

### Fault codes (`iFaultCode`)

| Code | Cause | Detected after |
|---|---|---|
| 1 | Connection to Factory I/O lost | 1 s |
| 2 | No pallet reached the transfer | 60 s |
| 3 | Pallet did not leave the transfer | 20 s |

### Design decisions

- **Motors are off by default.** Each scan first switches every motor off, then the active step switches on what it needs.
- **Height is latched.** `bHighSeen` stores the high signal until the box has been transferred.
- **Connection check.** Six signals are normally TRUE. If all are FALSE together, the connection is lost.
- **HMI commands reset themselves.** The PLC clears START, STOP and RESET after reading them, so each press counts once.
- **One setting swaps the exits.** `bSwapExits` reverses left and right.

## 6. Test plan

| No. | Test | Expected result |
|---|---|---|
| 1 | Low box enters | Goes left, left counter +1 |
| 2 | High box enters | Goes right, right counter +1 |
| 3 | STOP during loading, then START | Motors stop, then the same box continues |
| 4 | E-STOP during transfer | All motors stop, alarm message appears |
| 5 | START during emergency | Nothing starts |
| 6 | Release E-STOP, RESET, START | Sorting starts again |
| 7 | Disconnect the driver while running | Motors stop, fault 1 |
| 8 | RESET while stopped | Counters return to 0 |
