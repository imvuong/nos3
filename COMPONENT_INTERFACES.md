# NOS3 Component Interface Specifications

This document provides detailed interface specifications for each component in the NOS3 system, including inputs, outputs, protocols, and message formats.

## Table of Contents

1. [Ground Software Components](#ground-software-components)
2. [Core Network Components](#core-network-components)
3. [Flight Software](#flight-software)
4. [Middleware Components](#middleware-components)
5. [Dynamics Engine](#dynamics-engine)
6. [Hardware Component Simulators](#hardware-component-simulators)

---

## Ground Software Components

### Ground Software (OpenC3/COSMOS/YAMCS)

**Container**: `cosmos-openc3-operator-1`

```mermaid
graph LR
    subgraph GSW["Ground Software<br/>(OpenC3/COSMOS/YAMCS)"]
        INPUT1[Commands<br/>from Operator]
        INPUT2[Telemetry<br/>from FSW]
        OUTPUT1[Commands<br/>to FSW]
        OUTPUT2[Telemetry<br/>Display]
        OUTPUT3[JSON Commands<br/>to Sim Bridge]
    end
    
    OPERATOR[Operator<br/>Web/Desktop UI] --> INPUT1
    INPUT1 --> GSW
    GSW --> OUTPUT1
    OUTPUT1 --> FSW[Flight Software]
    FSW --> INPUT2
    INPUT2 --> GSW
    GSW --> OUTPUT2
    OUTPUT2 --> OPERATOR
    GSW --> OUTPUT3
    OUTPUT3 --> SIMBRIDGE[Sim Command Bridge]
```

**Interfaces:**
- **Input**: 
  - Commands from operator (web UI or desktop)
  - Telemetry from Flight Software (via Docker network)
  - Configuration files (COSMOS config/targets)
- **Output**:
  - Commands to Flight Software (UDP/IP or TCP/IP)
  - Telemetry display to operator
  - JSON commands to sim bridge (for fault injection)
- **Protocols**:
  - HTTP/WebSocket (OpenC3 web interface)
  - COSMOS command/telemetry protocol
  - UDP sockets for radio communication (port 6010/6011)
- **Network**: 
  - Connected to `nos3-core` network
  - Connected to spacecraft networks (e.g., `nos3-sc01`)
  - Network aliases: `cosmos`, `active-gs`

---

## Core Network Components

### Time Driver

**Container**: `nos-time-driver`

```mermaid
graph LR
    subgraph TD["Time Driver"]
        INPUT1[Time Sync<br/>from NOS Engine]
        OUTPUT1[Time Updates<br/>to NOS Engine Bus]
    end
    
    NOSENGINE[NOS Engine Server] --> INPUT1
    INPUT1 --> TD
    TD --> OUTPUT1
    OUTPUT1 --> NOSENGINE
    OUTPUT1 --> SIMS[All Simulators]
    OUTPUT1 --> FSW[Flight Software]
```

**Interfaces:**
- **Input**: 
  - Time synchronization requests from NOS Engine
- **Output**:
  - Time updates to NOS Engine time bus
  - Distributed time to all simulators and flight software
- **Protocol**: NOS Engine time bus protocol
- **Function**: Central time synchronization for entire simulation

---

### NOS Terminal (stdio-terminal)

**Container**: `nos-terminal`

```mermaid
graph LR
    subgraph NOSTERM["NOS Terminal<br/>(stdio-terminal)"]
        INPUT1[Commands<br/>from stdin]
        OUTPUT1[Responses<br/>to stdout]
        OUTPUT2[NOS Engine<br/>Command Bus]
    end
    
    STDIN[stdin] --> INPUT1
    INPUT1 --> NOSTERM
    NOSTERM --> OUTPUT1
    OUTPUT1 --> STDOUT[stdout]
    NOSTERM --> OUTPUT2
    OUTPUT2 --> SIMS[Simulators<br/>via NOS Engine]
```

**Interfaces:**
- **Input**: 
  - Commands from stdin (scripting/debugging)
- **Output**:
  - Responses to stdout
  - Commands to simulators via NOS Engine command bus
- **Protocol**: NOS Engine command bus, stdio
- **Function**: Provides stdio interface for scripting and testing simulators

---

### NOS UDP Terminal

**Container**: `nos-udp-terminal`

```mermaid
graph LR
    subgraph NOSUDP["NOS UDP Terminal<br/>(udp-terminal)"]
        INPUT1[UDP Commands<br/>Port: varies]
        OUTPUT1[UDP Responses]
        OUTPUT2[NOS Engine<br/>Command Bus]
    end
    
    EXTERNAL[External Tools] --> INPUT1
    INPUT1 --> NOSUDP
    NOSUDP --> OUTPUT1
    OUTPUT1 --> EXTERNAL
    NOSUDP --> OUTPUT2
    OUTPUT2 --> SIMS[Simulators<br/>via NOS Engine]
```

**Interfaces:**
- **Input**: 
  - UDP commands (remote access)
- **Output**:
  - UDP responses
  - Commands to simulators via NOS Engine command bus
- **Protocol**: UDP sockets, NOS Engine command bus
- **Function**: Remote terminal interface for simulator control

---

### Sim Command Bridge

**Container**: `nos-sim-bridge`

```mermaid
graph LR
    subgraph SIMBRIDGE["Sim Command Bridge<br/>(cmd/bus bridge)"]
        INPUT1[JSON Commands<br/>from GSW]
        OUTPUT1[JSON Responses]
        OUTPUT2[NOS Engine<br/>Command Bus]
        INPUT2[Bus Messages<br/>from NOS Engine]
    end
    
    GSW[Ground Software] --> INPUT1
    INPUT1 --> SIMBRIDGE
    SIMBRIDGE --> OUTPUT1
    OUTPUT1 --> GSW
    SIMBRIDGE --> OUTPUT2
    OUTPUT2 --> SIMS[Simulators]
    SIMS --> INPUT2
    INPUT2 --> SIMBRIDGE
```

**Interfaces:**
- **Input**: 
  - JSON commands from Ground Software
    - Format: `{"node":"target_node", "cmd_id":1, ...}`
    - Single line JSON with carriage return
- **Output**:
  - JSON responses to Ground Software
  - Commands to NOS Engine command bus
- **Protocol**: 
  - JSON over TCP/IP
  - NOS Engine command bus protocol
- **Function**: Bridges ground software commands to NOS Engine command bus for fault injection and simulator configuration

---

## Flight Software

### Flight Software (cFS/F')

**Container**: `sc01_nos_fsw`

```mermaid
graph LR
    subgraph FSW["Flight Software<br/>(cFS/F')"]
        INPUT1[Commands<br/>from GSW]
        INPUT2[Hardware Data<br/>via NOS Engine]
        OUTPUT1[Telemetry<br/>to GSW]
        OUTPUT2[Hardware Commands<br/>via HWLIB/NOS Engine]
        INTERNAL[Internal<br/>cFS Software Bus]
    end
    
    GSW[Ground Software] --> INPUT1
    INPUT1 --> FSW
    FSW --> OUTPUT1
    OUTPUT1 --> GSW
    FSW --> OUTPUT2
    OUTPUT2 --> HWLIB[Hardware Library]
    HWLIB --> NOSENGINE[NOS Engine]
    NOSENGINE --> INPUT2
    INPUT2 --> HWLIB
    HWLIB --> FSW
    FSW --> INTERNAL
    INTERNAL --> FSW
```

**Interfaces:**
- **Input**: 
  - Commands from Ground Software (UDP/TCP)
  - Hardware data from NOS Engine via HWLIB (I2C/SPI/CAN/UART)
  - Internal software bus messages (cFS/F')
- **Output**:
  - Telemetry to Ground Software
  - Hardware commands via HWLIB to NOS Engine
  - Internal software bus messages
- **Protocols**:
  - UDP/TCP for ground communication
  - HWLIB abstraction layer (I2C/SPI/CAN/UART)
  - cFS Software Bus (for cFS) or F' component interfaces
- **Function**: Executes flight software as if on real hardware, unaware of simulation

---

## Middleware Components

### NOS Engine Server

**Container**: `sc01-nos-engine-server`

```mermaid
graph TB
    subgraph NOSENGINE["NOS Engine Server"]
        INPUT1[Time from<br/>Time Driver]
        INPUT2[Messages from<br/>Flight Software]
        INPUT3[Messages from<br/>Simulators]
        OUTPUT1[Time to<br/>All Nodes]
        OUTPUT2[Messages to<br/>Flight Software]
        OUTPUT3[Messages to<br/>Simulators]
        BUSES[Bus Manager<br/>I2C/SPI/CAN/UART]
        NODES[Node Manager]
    end
    
    TIMEDRIVER[Time Driver] --> INPUT1
    INPUT1 --> NOSENGINE
    FSW[Flight Software] --> INPUT2
    INPUT2 --> BUSES
    SIMS[Simulators] --> INPUT3
    INPUT3 --> BUSES
    BUSES --> NODES
    NODES --> OUTPUT1
    OUTPUT1 --> SIMS
    OUTPUT1 --> FSW
    NOSENGINE --> OUTPUT2
    OUTPUT2 --> FSW
    NOSENGINE --> OUTPUT3
    OUTPUT3 --> SIMS
```

**Interfaces:**
- **Input**: 
  - Time synchronization from Time Driver
  - Messages from Flight Software nodes
  - Messages from Simulator nodes
- **Output**:
  - Time distribution to all nodes
  - Message routing between nodes on same bus
  - Bus protocol translation (I2C/SPI/CAN/UART)
- **Protocols**:
  - NOS Engine bus protocol
  - I2C simulation
  - SPI simulation
  - CAN simulation
  - UART simulation
- **Function**: 
  - Message passing middleware
  - Hardware bus simulation
  - Time synchronization
  - Node and bus management
  - Fault injection support

---

### CryptoLib

**Container**: `sc01-cryptolib`

```mermaid
graph LR
    subgraph CRYPTO["CryptoLib"]
        INPUT1[Security Requests<br/>from FSW]
        OUTPUT1[Encrypted Data<br/>to FSW]
        OUTPUT2[Decrypted Data<br/>to FSW]
    end
    
    FSW[Flight Software] --> INPUT1
    INPUT1 --> CRYPTO
    CRYPTO --> OUTPUT1
    OUTPUT1 --> FSW
    CRYPTO --> OUTPUT2
    OUTPUT2 --> FSW
```

**Interfaces:**
- **Input**: 
  - Security/encryption requests from Flight Software
- **Output**:
  - Encrypted/decrypted data to Flight Software
- **Protocol**: TCP/UDP sockets, standalone service
- **Network Alias**: `cryptolib`
- **Function**: Cryptographic services for flight software

---

## Dynamics Engine

### 42 Dynamics Engine

**Container**: `sc01-fortytwo`

```mermaid
graph TB
    subgraph FORTYTWO["42 Dynamics Engine"]
        INPUT1[Time from<br/>NOS Engine]
        INPUT2[Actuator Commands<br/>from Simulators]
        OUTPUT1[Ephemeris Data<br/>Position/Velocity]
        OUTPUT2[Attitude Data<br/>Quaternion/DCM]
        OUTPUT3[Environmental Data<br/>Sun/Magnetic Field]
        OUTPUT4[TCP/IP Socket<br/>Data Stream]
        VNC[VNC Interface<br/>Port 5801]
    end
    
    NOSENGINE[NOS Engine] --> INPUT1
    INPUT1 --> FORTYTWO
    SIMS[Simulators] --> INPUT2
    INPUT2 --> FORTYTWO
    FORTYTWO --> OUTPUT1
    FORTYTWO --> OUTPUT2
    FORTYTWO --> OUTPUT3
    OUTPUT1 --> OUTPUT4
    OUTPUT2 --> OUTPUT4
    OUTPUT3 --> OUTPUT4
    OUTPUT4 --> DATAPROVIDERS[42 Data Providers<br/>in Simulators]
    FORTYTWO --> VNC
    VNC --> OPERATOR[Operator<br/>Web Browser]
```

**Interfaces:**
- **Input**: 
  - Time synchronization from NOS Engine (time bus)
  - Actuator commands (thrusters, reaction wheels, torquers) from simulators
- **Output**:
  - Ephemeris: Spacecraft position/velocity (inertial and rotating frames)
  - Attitude: Quaternion, direction cosine matrix, angular velocity
  - Environment: Sun vector, magnetic field vector, eclipse status
  - TCP/IP socket stream (port varies, typically 4242)
  - VNC web interface (port 5801 for sc01)
- **Protocol**: 
  - NOS Engine time bus
  - TCP/IP sockets for data streaming
  - VNC/WebSocket for visualization
- **Function**: 
  - Multi-body dynamics simulation
  - Orbital mechanics
  - Environmental models (gravity, magnetic field, atmospheric density)
  - Provides truth data to component simulators

**42 Data Output Format** (via TCP/IP):
- Date/time
- Spacecraft in eclipse/sunlight
- Position in inertial frame
- Position in rotating frame
- Velocity in inertial frame
- Direction cosine matrices (inertial→rotating, inertial→body)
- Quaternion (inertial→body)
- Angular velocity
- Sun vector (inertial frame)
- Magnetic field vector (inertial frame)
- Angular momentum

---

### Truth 42 Simulator

**Container**: `sc01-truth42sim`

```mermaid
graph LR
    subgraph TRUTH42["Truth 42 Simulator"]
        INPUT1[42 Data<br/>via TCP/IP]
        OUTPUT1[Packed Telemetry<br/>to COSMOS]
        OUTPUT2[NOS Engine<br/>Messages]
    end
    
    FORTYTWO[42 Dynamics] --> INPUT1
    INPUT1 --> TRUTH42
    TRUTH42 --> OUTPUT1
    OUTPUT1 --> GSW[Ground Software<br/>COSMOS]
    TRUTH42 --> OUTPUT2
    OUTPUT2 --> NOSENGINE[NOS Engine]
```

**Interfaces:**
- **Input**: 
  - Environmental data from 42 via TCP/IP socket
- **Output**:
  - Packed telemetry to COSMOS/Ground Software
  - Environmental data to NOS Engine (for other simulators)
- **Protocol**: 
  - TCP/IP socket connection to 42
  - COSMOS telemetry protocol
  - NOS Engine messages
- **Function**: Provides 42 truth data as telemetry stream to ground software

---

## Hardware Component Simulators

### Generic Radio Simulator

**Container**: `sc01-generic-radio-sim`

```mermaid
graph TB
    subgraph RADIO["Generic Radio Simulator"]
        INPUT1[UDP Commands<br/>Port 5010, 5014, 7010]
        INPUT2[UDP Commands<br/>from GSW Port 6010]
        OUTPUT1[UDP Telemetry<br/>Port 5011, 5015, 7011]
        OUTPUT2[UDP Telemetry<br/>to GSW Port 6011]
        OUTPUT3[Command Forward<br/>to FSW]
    end
    
    FSW[Flight Software] --> INPUT1
    INPUT1 --> RADIO
    GSW[Ground Software] --> INPUT2
    INPUT2 --> RADIO
    RADIO --> OUTPUT1
    OUTPUT1 --> FSW
    RADIO --> OUTPUT2
    OUTPUT2 --> GSW
    RADIO --> OUTPUT3
    OUTPUT3 --> FSW
```

**Interfaces:**
- **Input**: 
  - UDP commands from FSW:
    - Primary: Port 5010 (FSW→Radio), 5011 (Radio→FSW)
    - Proximity: Port 7010 (FSW→Radio), 7011 (Radio→FSW)
    - Component: Port 5014 (FSW→Radio), 5015 (Radio→FSW)
  - UDP commands from GSW: Port 6010 (GSW→Radio)
- **Output**:
  - UDP telemetry to FSW (ports 5011, 5015, 7011)
  - UDP telemetry to GSW: Port 6011 (Radio→GSW)
  - Data forwarding (no storage, immediate forward)
- **Protocol**: UDP sockets
- **Command Format**:
  ```
  uint16: 0xDEAD (header)
  uint8:  command_id
    0 = Get Housekeeping
    1 = Set Configuration
  uint32: command_payload
  uint16: 0xBEEF (trailer)
  ```
- **Housekeeping Response**:
  ```
  uint16: 0xDEAD
  uint32: Command Counter
  uint32: Configuration
  uint32: Proximity Signal Strength
  uint16: 0xBEEF
  ```
- **Network Alias**: `radio-sim`

---

### Generic CSS (Coarse Sun Sensor) Simulator

**Container**: `sc01_generic-css-sim`

```mermaid
graph LR
    subgraph CSS["Generic CSS Simulator"]
        INPUT1[I2C Read<br/>Address 0x40]
        OUTPUT1[I2C Data<br/>6 ADC Values]
        INPUT2[42 Data<br/>via NOS Engine]
    end
    
    FSW[Flight Software<br/>via NOS Engine] --> INPUT1
    INPUT1 --> CSS
    CSS --> OUTPUT1
    OUTPUT1 --> FSW
    TRUTH42[Truth 42/42 Data] --> INPUT2
    INPUT2 --> CSS
```

**Interfaces:**
- **Input**: 
  - I2C read requests from Flight Software
    - Address: 0x40 (7-bit I2C address)
    - Master initiates read
  - Environmental data from 42 (sun vector) via NOS Engine
- **Output**:
  - I2C telemetry: 6 uint16 ADC values (big endian)
    - Conversion: Voltage = value * 0.001V
  - Data represents voltage from 6 sensor elements
- **Protocol**: I2C (Inter-Integrated Circuit)
- **Function**: Simulates 6-element coarse sun sensor array

---

### Generic EPS (Electrical Power System) Simulator

**Container**: `sc01_generic-eps-sim`

```mermaid
graph TB
    subgraph EPS["Generic EPS Simulator"]
        INPUT1[I2C Commands<br/>Address 0x2B]
        OUTPUT1[I2C Telemetry]
        INPUT2[42 Data<br/>via NOS Engine]
        SWITCHES[8 Switches<br/>Control]
    end
    
    FSW[Flight Software<br/>via NOS Engine] --> INPUT1
    INPUT1 --> EPS
    EPS --> OUTPUT1
    OUTPUT1 --> FSW
    TRUTH42[Truth 42/42 Data] --> INPUT2
    INPUT2 --> EPS
    INPUT1 --> SWITCHES
```

**Interfaces:**
- **Input**: 
  - I2C commands from Flight Software
    - Address: 0x2B (7-bit, 1MHz)
    - Command format:
      ```
      uint8: Slave Address [7:1] + R/W [0]
      uint8: Command
        0x00-0x07: Switch 0-7 State (0x00=OFF, 0xAA=ON)
        0x70: Telemetry Request
        0xAA: Reset (power cycle)
      uint8: Data
      uint8: CRC8
      ```
- **Output**:
  - I2C telemetry (updated at 1Hz, big endian):
    ```
    Battery Pack:
      uint16: voltage
      uint16: temperature
    EPS:
      uint16: 3.3V voltage
      uint16: 5.0V voltage
      uint16: 12.0V voltage
      uint16: temperature
    Solar Array:
      uint16: voltage
      uint16: temperature
    Switch [0-7]:
      uint16: voltage
      uint16: current
      uint16: status
        [15:8]: Error flags (0x00 = healthy)
        [7:0]:  0x00 = off, 0xAA = on
    uint8: CRC8
    ```
    - Conversions: Voltage = value * 0.001V, Current = value * 0.001A, Temp = value * 0.01°C - 60°C
- **Protocol**: I2C at 1MHz
- **Function**: Simulates power system with battery, solar array, 8 switches, and multiple voltage rails

---

### Generic FSS (Fine Sun Sensor) Simulator

**Container**: `sc01_generic-fss-sim`

```mermaid
graph LR
    subgraph FSS["Generic FSS Simulator"]
        INPUT1[SPI Command<br/>Chip Select]
        OUTPUT1[SPI Response<br/>Angles Alpha/Beta]
        INPUT2[42 Data<br/>via TCP/IP]
    end
    
    FSW[Flight Software<br/>via NOS Engine] --> INPUT1
    INPUT1 --> FSS
    FSS --> OUTPUT1
    OUTPUT1 --> FSW
    FORTYTWO[42 Dynamics<br/>TCP/IP] --> INPUT2
    INPUT2 --> FSS
```

**Interfaces:**
- **Input**: 
  - SPI commands from Flight Software
    - Command format:
      ```
      Sync Word: 0xDEADBEEF (4 bytes)
      Command Code: 0x01 (1 byte) - Angular position request
      Length: 0x01 (1 byte)
      Checksum: 0x02 (1 byte)
      ```
  - Environmental data from 42 via TCP/IP socket
    - Sun vector in sensor frame
- **Output**:
  - SPI response (speak when spoken to):
    ```
    Sync Word: 0xDEADBEEF (4 bytes)
    Command Code: 0x01 (1 byte)
    Length: 0x0A (1 byte)
    Application Data:
      float: Angle alpha (4 bytes, IEEE 754)
      float: Angle beta (4 bytes, IEEE 754)
      uint8: Error code
        0 = No error
        1 = Sun not in FOV or earth albedo
    Checksum: uint8 (1 byte)
    ```
  - Field of View: +/- 60 degrees
  - Angles: alpha = angle from +z axis in x-z plane, beta = angle from +z axis in y-z plane
- **Protocol**: SPI (Serial Peripheral Interface)
- **Function**: High-precision sun angle measurement

---

### Generic IMU (Inertial Measurement Unit) Simulator

**Container**: `sc01_generic-imu-sim`

```mermaid
graph LR
    subgraph IMU["Generic IMU Simulator"]
        INPUT1[CAN Commands]
        OUTPUT1[CAN Responses]
        INPUT2[42 Data<br/>via NOS Engine]
    end
    
    FSW[Flight Software<br/>via NOS Engine] --> INPUT1
    INPUT1 --> IMU
    IMU --> OUTPUT1
    OUTPUT1 --> FSW
    TRUTH42[Truth 42/42 Data] --> INPUT2
    INPUT2 --> IMU
```

**Interfaces:**
- **Input**: 
  - CAN commands from Flight Software:
    ```
    uint8: command_header (0x80)
    uint8: command_id
      0 = Get Housekeeping
      1 = Get IMU data
    ```
  - Environmental data from 42 (angular velocity, attitude) via NOS Engine
- **Output**:
  - CAN responses (commands are echoed first):
    - Housekeeping:
      ```
      uint32: Command Counter
      uint32: Configuration
      uint32: Status (0 = healthy, bits = errors)
      ```
    - IMU Data:
      ```
      uint32: Command Counter
      uint16: Data X (attitude/rotation component)
      uint16: Data Y
      uint16: Data Z
      ```
- **Protocol**: CAN (Controller Area Network)
- **Function**: Attitude, heading, and rotation measurement (accelerometers + gyroscopes)

---

### Generic Magnetometer Simulator

**Container**: `sc01_generic-mag-sim`

```mermaid
graph LR
    subgraph MAG["Generic Magnetometer Simulator"]
        INPUT1[SPI Read<br/>Chip Select 2]
        OUTPUT1[SPI Data<br/>X, Y, Z]
        INPUT2[42 Data<br/>via NOS Engine]
    end
    
    FSW[Flight Software<br/>via NOS Engine] --> INPUT1
    INPUT1 --> MAG
    MAG --> OUTPUT1
    OUTPUT1 --> FSW
    TRUTH42[Truth 42/42 Data] --> INPUT2
    INPUT2 --> MAG
```

**Interfaces:**
- **Input**: 
  - SPI read requests from Flight Software
    - Chip Select: 2
    - No commands (continuously readable)
  - Magnetic field vector from 42 via NOS Engine
- **Output**:
  - SPI telemetry:
    ```
    uint16: 0xDEAD (header)
    uint16: 0xBEEF (trailer)
    int32: Data X (magnetic field X component)
    int32: Data Y (magnetic field Y component)
    int32: Data Z (magnetic field Z component)
    ```
- **Protocol**: SPI, Chip Select 2
- **Function**: 3-axis magnetic field measurement

---

### Generic Reaction Wheel Simulator

**Container**: `sc01_generic-reactionwheel-sim0/1/2`

```mermaid
graph LR
    subgraph RW["Reaction Wheel Simulator"]
        INPUT1[Commands<br/>via NOS Engine]
        OUTPUT1[Telemetry<br/>via NOS Engine]
        INPUT2[42 Data<br/>via NOS Engine]
        OUTPUT2[Torque<br/>to 42]
    end
    
    FSW[Flight Software<br/>via NOS Engine] --> INPUT1
    INPUT1 --> RW
    RW --> OUTPUT1
    OUTPUT1 --> FSW
    TRUTH42[Truth 42/42 Data] --> INPUT2
    INPUT2 --> RW
    RW --> OUTPUT2
    OUTPUT2 --> FORTYTWO[42 Dynamics]
```

**Interfaces:**
- **Input**: 
  - Commands from Flight Software (via NOS Engine)
    - Speed/torque commands
  - Environmental data from 42
- **Output**:
  - Telemetry to Flight Software (via NOS Engine)
    - Wheel speed
    - Wheel current
    - Status
  - Torque to 42 dynamics engine
- **Protocol**: Via NOS Engine (protocol depends on implementation)
- **Function**: Attitude control actuator, applies torque to spacecraft

---

### Generic Star Tracker Simulator

**Container**: `sc01_generic-star-tracker-sim`

```mermaid
graph LR
    subgraph STAR["Generic Star Tracker Simulator"]
        INPUT1[UART Commands<br/>115200 8N1]
        OUTPUT1[UART Responses]
        INPUT2[42 Data<br/>via TCP/IP]
    end
    
    FSW[Flight Software<br/>via NOS Engine] --> INPUT1
    INPUT1 --> STAR
    STAR --> OUTPUT1
    OUTPUT1 --> FSW
    FORTYTWO[42 Dynamics<br/>TCP/IP] --> INPUT2
    INPUT2 --> STAR
```

**Interfaces:**
- **Input**: 
  - UART commands (115200 8N1, speak when spoken to):
    ```
    uint16: 0xDEAD (header)
    uint8:  command_id
      0 = Get Housekeeping
      1 = Get Star Tracker data
      2 = Set Configuration
    uint32: command_payload
    uint16: 0xBEEF (trailer)
    ```
  - Environmental data from 42 via TCP/IP socket
- **Output**:
  - UART responses (command echoed first):
    - Housekeeping:
      ```
      uint16: 0xDEAD
      uint32: Command Counter
      uint32: Configuration
      uint32: Status (0 = healthy)
      uint16: 0xBEEF
      ```
    - Star Tracker Data:
      ```
      uint16: 0xDEAD
      ... (star tracker specific data)
      uint16: 0xBEEF
      ```
  - Field of View: +/- 4 degrees
- **Protocol**: UART 115200 8N1
- **Function**: Star field-based attitude determination

---

### Generic Thruster Simulator

**Container**: `sc01_generic-thruster-sim`

```mermaid
graph LR
    subgraph THRUSTER["Generic Thruster Simulator"]
        INPUT1[UART Commands<br/>115200 8N1]
        OUTPUT1[UART Echo]
        OUTPUT2[Force<br/>to 42]
        INPUT2[42 Data<br/>via TCP/IP]
    end
    
    FSW[Flight Software<br/>via NOS Engine] --> INPUT1
    INPUT1 --> THRUSTER
    THRUSTER --> OUTPUT1
    OUTPUT1 --> FSW
    THRUSTER --> OUTPUT2
    OUTPUT2 --> FORTYTWO[42 Dynamics]
    FORTYTWO --> INPUT2
    INPUT2 --> THRUSTER
```

**Interfaces:**
- **Input**: 
  - UART commands (115200 8N1):
    ```
    uint16: 0xDEAD (header)
    uint8:  thruster_number (0-3)
    uint8:  percentage (0-100, percentage of full thrust)
    uint16: 0xBEEF (trailer)
    ```
  - Environmental data from 42 via TCP/IP socket
- **Output**:
  - Command echo (confirmation)
  - Thrust force vector to 42 dynamics engine
    - +x axis is thrust direction
- **Protocol**: UART 115200 8N1
- **Function**: Propulsion system, applies force to spacecraft

---

### Generic Torquer Simulator

**Container**: `sc01_generic-torquer-sim`

```mermaid
graph LR
    subgraph TORQUER["Generic Torquer Simulator"]
        INPUT1[Commands<br/>via NOS Engine]
        OUTPUT1[Telemetry<br/>via NOS Engine]
        OUTPUT2[Torque<br/>to 42]
        INPUT2[42 Data<br/>Magnetic Field]
    end
    
    FSW[Flight Software<br/>via NOS Engine] --> INPUT1
    INPUT1 --> TORQUER
    TORQUER --> OUTPUT1
    OUTPUT1 --> FSW
    TORQUER --> OUTPUT2
    OUTPUT2 --> FORTYTWO[42 Dynamics]
    MAG[Magnetometer/42] --> INPUT2
    INPUT2 --> TORQUER
```

**Interfaces:**
- **Input**: 
  - Commands from Flight Software (via NOS Engine)
    - Magnetic dipole commands
  - Magnetic field vector from 42
- **Output**:
  - Telemetry to Flight Software (via NOS Engine)
    - Current, status
  - Magnetic torque to 42 dynamics engine
- **Protocol**: Via NOS Engine
- **Function**: Magnetic torque rods for attitude control

---

### GPS Simulator

**Container**: `sc01_gps`

```mermaid
graph LR
    subgraph GPS["GPS Simulator"]
        INPUT1[Commands<br/>via NOS Engine]
        OUTPUT1[GPS Data<br/>via NOS Engine]
        INPUT2[42 Data<br/>via TCP/IP]
    end
    
    FSW[Flight Software<br/>via NOS Engine] --> INPUT1
    INPUT1 --> GPS
    GPS --> OUTPUT1
    OUTPUT1 --> FSW
    FORTYTWO[42 Dynamics<br/>TCP/IP] --> INPUT2
    INPUT2 --> GPS
```

**Interfaces:**
- **Input**: 
  - Commands from Flight Software (via NOS Engine)
  - Ephemeris data from 42 via TCP/IP socket
- **Output**:
  - GPS telemetry (position, velocity, time) to Flight Software
- **Protocol**: Via NOS Engine (typically UART)
- **Function**: GPS receiver simulation (Novatel OEM615 based)

---

### Camera Simulator

**Container**: `sc01_camsim`

```mermaid
graph LR
    subgraph CAM["Camera Simulator"]
        INPUT1[Commands<br/>via NOS Engine]
        OUTPUT1[Image Data<br/>via NOS Engine]
        INPUT2[42 Data<br/>via TCP/IP]
    end
    
    FSW[Flight Software<br/>via NOS Engine] --> INPUT1
    INPUT1 --> CAM
    CAM --> OUTPUT1
    OUTPUT1 --> FSW
    FORTYTWO[42 Dynamics<br/>TCP/IP] --> INPUT2
    INPUT2 --> CAM
```

**Interfaces:**
- **Input**: 
  - Commands from Flight Software (via NOS Engine)
    - Image capture commands
  - Environmental data from 42
- **Output**:
  - Image data to Flight Software (via NOS Engine)
    - PPM format images
- **Protocol**: Via NOS Engine
- **Function**: Camera system simulation (ArduCam based)

---

## Summary of Protocols by Component

| Component | Protocol | Details |
|-----------|----------|---------|
| Ground Software | HTTP/WebSocket, UDP, TCP | Web UI, command/telemetry, radio |
| Flight Software | UDP/TCP, HWLIB | Ground comm, hardware abstraction |
| NOS Engine | Custom bus protocol | I2C/SPI/CAN/UART simulation |
| Time Driver | NOS Engine time bus | Time synchronization |
| 42 Dynamics | TCP/IP, NOS Engine | Data streaming, time sync |
| Radio | UDP | Multiple ports (5010/5011, 6010/6011, etc.) |
| CSS | I2C | Address 0x40 |
| EPS | I2C | Address 0x2B, 1MHz |
| FSS | SPI | Sync word 0xDEADBEEF |
| IMU | CAN | Command header 0x80 |
| Magnetometer | SPI | Chip Select 2 |
| Reaction Wheels | Via NOS Engine | Protocol varies |
| Star Tracker | UART | 115200 8N1 |
| Thruster | UART | 115200 8N1 |
| Torquer | Via NOS Engine | Protocol varies |
| GPS | Via NOS Engine | Typically UART |
| Camera | Via NOS Engine | Image data transfer |

---

## Common Message Patterns

### Standard Command Format (UART components)
```
Header:  uint16 = 0xDEAD
Command: uint8  = command_id
Payload: uint32 = command_specific_data
Trailer: uint16 = 0xBEEF
```

### Standard Response Format (UART components)
```
Header:  uint16 = 0xDEAD
Data:    variable length (component specific)
Trailer: uint16 = 0xBEEF
```

### Housekeeping Response Pattern
Most components provide:
- Command Counter (uint32): Increments with each command
- Configuration (uint32): Current configuration
- Status (uint32): Health status (0 = healthy, bits = errors)

### 42 Data Provider Pattern
Components using 42 data connect via TCP/IP socket:
- Hostname: localhost (or configured)
- Port: Component-specific (4242 for truth, others vary)
- Format: Binary stream from 42
- Data: Ephemeris, attitude, environmental vectors

