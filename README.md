# Sorting by Height: PLC Conveyor Control System

**Author: Zvoushe Munyaradzi**

An automatic conveyor system that measures the height of each box and sends it to the correct side: **low boxes to the left, high boxes to the right**. The PLC program is written in Structured Text (IEC 61131-3) in CODESYS and controls a 3D factory in Factory I/O over Modbus TCP. An operator runs the line from a web-based HMI.

![Factory scene](images/scene-overview.png)

## Operator screen (HMI)

A high box is moved to the right:

![HMI](images/hmi-running.png)

A low box is moved to the left:

![HMI, low box](images/hmi-moving-left.png)

The line is stopped and the counters are cleared:

![HMI, stopped](images/hmi-stopped.png)

## Features

- Height detection that remembers the result while the box passes the sensors
- State machine for the system (stopped, running, emergency, fault) and a separate 4-step sorting sequence
- Emergency stop, normal stop, and restart that continues with the box already on the transfer
- Fault detection for a lost connection, a missing box and a box stuck on the transfer
- Operator panel buttons and HMI buttons working in parallel
- HMI with status messages, lamps and box counters, opened in a web browser

## System architecture

```mermaid
flowchart LR
    HMI["HMI in web browser<br/>CODESYS WebVisu"] <--> PLC["Soft PLC<br/>CODESYS Control Win V3 x64"]
    PLC <-->|"Modbus TCP, port 502"| FIO["Factory I/O<br/>Sorting by Height (Basic)"]
```

CODESYS is the Modbus TCP **server**. Factory I/O is the **client**: it writes the sensor values and reads the motor commands.

## Sorting sequence

```mermaid
stateDiagram-v2
    [*] --> Load
    Load --> Settle: pallet fully on the transfer
    Settle --> Transfer: after 0.3 s
    Transfer --> Clear: pallet has passed the side sensor
    Clear --> Load: after 0.5 s
```

| Step | Name | What happens |
|---|---|---|
| 1 | Load | Entry conveyor and transfer rollers bring the box in. The height is measured on the way. |
| 2 | Settle | Entry and transfer stand still before the chains start. |
| 3 | Transfer | Chains move the pallet left (low) or right (high). |
| 4 | Clear | Chains run a little longer so the pallet is fully off. |

## Tools

| Tool | Use |
|---|---|
| CODESYS V3.5 | PLC programming and HMI |
| CODESYS Control Win V3 x64 | Soft PLC running on a laptop |
| Factory I/O 2.5.10 | 3D factory simulation |
| Modbus TCP | Communication |

## Repository contents

| Path | Contents |
|---|---|
| [`src/GVL_IO.st`](src/GVL_IO.st) | Global variables: sensors, actuators, HMI and status |
| [`src/PLC_PRG.st`](src/PLC_PRG.st) | Main program |
| [`docs/technical-documentation.md`](docs/technical-documentation.md) | I/O list, setup, operation, faults and test plan |
| [`codesys/`](codesys/README.md) | CODESYS project |
| `images/` | Screenshots |

## Run it yourself

See the [setup guide](docs/technical-documentation.md#3-setup).

## What I learned

1. **Check every sensor before trusting it.** The side conveyor sensors and the stop buttons are normally closed, so TRUE means "free" or "not pressed".
2. **A sensor signal can be too short to use directly.** The height has to be stored while the box passes the beams.
3. **Start simple.** I first tried the turntable version of this scene, then moved to this one to get the communication and sequence right.
4. **Make the PLC show that it is alive.** One blinking variable quickly separates a program problem from a connection problem.

## Possible improvements

- Production data logging and trend charts
- User login levels on the HMI
- The advanced scene with a turntable

## References

- [Factory I/O documentation](https://docs.factoryio.com)
- [CODESYS online help](https://content.helpme-codesys.com)
- Public projects using the same scene, consulted for sensor behaviour and Modbus settings: [AnesuKupeta/PLC-Conveyor-Sorting-System](https://github.com/AnesuKupeta/PLC-Conveyor-Sorting-System), [jose-cerejo/tia-portal-sorting-line](https://github.com/jose-cerejo/tia-portal-sorting-line)

## Note

This is a simulation project for learning. The emergency stop is a software function. A real machine needs a certified safety circuit.
