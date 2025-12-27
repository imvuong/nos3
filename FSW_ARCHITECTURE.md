# NOS3 Flight Software (FSW) Architecture

## Overview

The NOS3 Flight Software is built on the NASA Core Flight System (cFS) framework, which provides a platform-independent, reusable software architecture for spacecraft flight software. The architecture follows a layered approach with clear separation between the operating system abstraction, platform support, core executive services, and mission applications.

## System Architecture Diagram

```mermaid
graph TB
    subgraph "OS Abstraction Layer (OSAL)"
        OSAL[OSAL<br/>Operating System<br/>Abstraction Layer<br/>- Tasks/Threads<br/>- Semaphores/Mutexes<br/>- Queues<br/>- File I/O<br/>- Time Services]
    end

    subgraph "Platform Support Package (PSP)"
        PSP[PSP<br/>Platform Support<br/>Package<br/>- Hardware Init<br/>- BSP Interface<br/>- CPU-specific code]
    end

    subgraph "Core Flight Executive (cFE)"
        subgraph "Core Services"
            ES[Executive Service<br/>CFE_ES<br/>- App Management<br/>- Task Management<br/>- System Reset<br/>- Memory Pools<br/>- Performance Data<br/>- Critical Data Store<br/>- System Log]
            
            SB[Software Bus Service<br/>CFE_SB<br/>- Publish/Subscribe<br/>- Message Routing<br/>- Pipe Management<br/>- Message ID Management]
            
            EVS[Event Service<br/>CFE_EVS<br/>- Event Logging<br/>- Event Filtering<br/>- Event Telemetry]
            
            TBL[Table Service<br/>CFE_TBL<br/>- Table Management<br/>- Table Loading<br/>- Table Validation<br/>- Table Dumping]
            
            TIME[Time Service<br/>CFE_TIME<br/>- Time Synchronization<br/>- MET/UTC Time<br/>- Time Commands]
            
            FS[File Service<br/>CFE_FS<br/>- File Header API<br/>- File Utilities]
        end
    end

    subgraph "Mission Applications"
        subgraph "Ground Interface"
            CI[Command Ingest<br/>CI<br/>- Command Reception<br/>- Command Validation<br/>- Command Routing to SB]
            
            TO[Telemetry Output<br/>TO<br/>- Telemetry Collection<br/>- Telemetry Formatting<br/>- Telemetry Transmission]
            
            CI_LAB[CI Lab<br/>CI_LAB<br/>- Command Testing<br/>- Ground Interface Testing]
        end

        subgraph "Command & Scheduling"
            SCH[Scheduler<br/>SCH<br/>- Major Frame Timing<br/>- Minor Frame Timing<br/>- TDM Operation<br/>- Schedule Table Management]
            
            SC[Stored Command<br/>SC<br/>- ATS Management<br/>- RTS Management<br/>- Command Sequencing<br/>- Time-tagged Commands]
        end

        subgraph "Data Management"
            DS[Data Storage<br/>DS<br/>- Message Storage<br/>- File Creation<br/>- Storage Management]
            
            FM[File Manager<br/>FM<br/>- File Operations<br/>- Directory Management<br/>- File Copy/Move/Delete]
            
            CF[CFDP Application<br/>CF<br/>- File Transfer<br/>- CFDP Protocol<br/>- PDU Management]
        end

        subgraph "Monitoring & Control"
            LC[Limit Checker<br/>LC<br/>- Telemetry Monitoring<br/>- Limit Checking<br/>- Threshold Violation<br/>- RTS Triggering]
        end

        subgraph "Network & Communication"
            SBN[Software Bus Network<br/>SBN<br/>- Multi-processor Bridge<br/>- SB Extension<br/>- Network Protocol]
            
            SBN_CLIENT[SBN Client<br/>SBN_CLIENT<br/>- SBN Client Interface]
        end

        subgraph "Hardware Abstraction"
            HWLIB[Hardware Library<br/>HWLIB<br/>- I2C Interface<br/>- SPI Interface<br/>- CAN Interface<br/>- UART Interface<br/>- GPIO Interface]
            
            IO_LIB[IO Library<br/>IO_LIB<br/>- I/O Abstraction<br/>- Transport Layer]
        end

        subgraph "Component Applications"
            COMPONENTS[Mission Components<br/>- Generic ADCS<br/>- Generic Radio<br/>- Generic EPS<br/>- Generic IMU<br/>- Generic CSS/FSS<br/>- Generic Star Tracker<br/>- Generic Thruster/Torquer<br/>- Generic Reaction Wheel<br/>- GPS<br/>- Camera<br/>- Sample Components<br/>- Custom Components...]
        end
    end

    subgraph "Ground System"
        GSW[Ground Software<br/>OpenC3/COSMOS/YAMCS]
    end

    %% OSAL/PSP connections
    OSAL <--> PSP
    cFE <--> OSAL
    cFE <--> PSP

    %% Core Services interconnections
    ES -->|Manages| SB
    ES -->|Manages| EVS
    ES -->|Manages| TBL
    ES -->|Manages| TIME
    ES -->|Manages| Apps
    
    SB <-->|Message Routing| EVS
    SB <-->|Message Routing| TBL
    SB <-->|Message Routing| TIME
    SB <-->|Message Routing| Apps
    SB <-->|Message Routing| FS
    
    EVS -->|Events| SB
    TBL -->|Table Updates| SB
    TIME -->|Time Sync| SB
    
    %% Ground Interface
    GSW <-->|Commands| CI
    CI -->|Commands| SB
    TO <-->|Telemetry| SB
    TO -->|Telemetry| GSW
    CI_LAB -->|Test Commands| SB
    
    %% Command & Scheduling
    TIME -->|Time Sync| SCH
    SCH -->|Wake-up Messages| SB
    SC -->|Commands| SB
    SCH -->|Schedule Triggers| SC
    
    %% Data Management
    DS <-->|Messages| SB
    FM <-->|File Operations| FS
    FM <-->|Commands/Telemetry| SB
    CF <-->|File Transfer| SB
    CF <-->|File Operations| FS
    
    %% Monitoring
    LC <-->|Telemetry| SB
    LC -->|RTS Trigger| SC
    LC -->|Events| EVS
    
    %% Network
    SBN <-->|Messages| SB
    SBN_CLIENT <-->|Messages| SB
    
    %% Hardware
    HWLIB <-->|HW Interface| PSP
    HWLIB <-->|HW Interface| OSAL
    COMPONENTS -->|HW Access| HWLIB
    COMPONENTS <-->|Commands/Telemetry| SB
    IO_LIB -->|I/O Transport| SB
    
    style ES fill:#ffcccc
    style SB fill:#ccffcc
    style EVS fill:#ccccff
    style TBL fill:#ffffcc
    style TIME fill:#ffccff
    style FS fill:#ccffff
```

## Architecture Layers

### 1. OS Abstraction Layer (OSAL)

**Purpose**: Provides a standardized interface to operating system services, allowing cFS to run on different operating systems without code changes.

**Key Services**:
- Task/Thread management
- Semaphores and Mutexes
- Message Queues
- File I/O operations
- Time services
- Timers
- Memory management
- Network sockets

**Location**: `fsw/osal/`

---

### 2. Platform Support Package (PSP)

**Purpose**: Provides platform-specific code for hardware initialization and low-level hardware interfaces.

**Key Functions**:
- Hardware initialization (BSP)
- CPU-specific code
- Boot code
- Reset handling
- Platform configuration

**Location**: `fsw/psp/`

---

### 3. Core Flight Executive (cFE)

The cFE provides five core services plus a file service API. Each service runs as its own task and provides APIs for applications.

#### 3.1 Executive Service (ES)

**Task**: `CFE_ES`

**Responsibilities**:
- System startup and initialization
- Application lifecycle management (start, stop, restart, reload)
- Task management (main tasks and child tasks)
- Memory pool management
- Performance data collection
- Critical Data Store (CDS) for persistent data
- System log management
- System reset and restart
- Version information

**Key APIs**: `cfe_es.h`

**Location**: `fsw/cfe/modules/es/`

#### 3.2 Software Bus Service (SB)

**Task**: `CFE_SB`

**Responsibilities**:
- Publish/Subscribe messaging system
- Message routing based on Message ID
- Pipe management (message queues for applications)
- Message delivery (one-to-one, one-to-many, many-to-one)
- Subscription management
- Message ID allocation

**Message Format**: CCSDS Space Packet standard

**Key APIs**: `cfe_sb.h`

**Location**: `fsw/cfe/modules/sb/`

#### 3.3 Event Service (EVS)

**Task**: `CFE_EVS`

**Responsibilities**:
- Event logging and reporting
- Event filtering (by application, event type, event ID)
- Event telemetry generation
- Event format standardization
- Event squelching

**Event Types**: Critical, Error, Informational, Debug

**Key APIs**: `cfe_evs.h`

**Location**: `fsw/cfe/modules/evs/`

#### 3.4 Table Service (TBL)

**Task**: `CFE_TBL`

**Responsibilities**:
- Table registration and management
- Table loading and validation
- Table dumping
- Table sharing between applications
- Table checksum validation
- Table update notification

**Key APIs**: `cfe_tbl.h`

**Location**: `fsw/cfe/modules/tbl/`

#### 3.5 Time Service (TIME)

**Task**: `CFE_TIME`

**Responsibilities**:
- Time synchronization (MET and UTC)
- Time commands (set time, adjust time)
- Time correlation
- Time telemetry
- 1 Hz time signal distribution
- Time packet format

**Key APIs**: `cfe_time.h`

**Location**: `fsw/cfe/modules/time/`

#### 3.6 File Service (FS)

**Service Type**: API only (no task)

**Responsibilities**:
- File header management
- File utilities
- Standardized file format headers

**Key APIs**: `cfe_fs.h`

**Location**: `fsw/cfe/modules/fs/`

---

## Mission Applications

### Ground Interface Applications

#### Command Ingest (CI)

**Purpose**: Receives commands from external sources (ground station) and forwards them to the Software Bus.

**Functions**:
- Command reception over transport channels (UDP/TCP)
- Command validation
- Command routing to appropriate applications via SB
- Command statistics

**Location**: `fsw/apps/ci/`

#### Telemetry Output (TO)

**Purpose**: Collects telemetry from the Software Bus and transmits it to external destinations (ground station).

**Functions**:
- Telemetry subscription from SB
- Telemetry formatting
- Telemetry transmission over transport channels
- Multiple channel support
- Telemetry statistics

**Location**: `fsw/apps/to/`

#### CI Lab

**Purpose**: Testing and development tool for command ingest functionality.

**Location**: `fsw/apps/ci_lab/`

---

### Command & Scheduling Applications

#### Scheduler (SCH)

**Purpose**: Generates Software Bus wake-up messages at predetermined timing intervals for Time Division Multiplexed (TDM) operation.

**Functions**:
- Major frame timing (synchronized with TIME 1 Hz signal)
- Minor frame timing (configurable slots within major frame)
- Schedule table management
- Deterministic execution timing
- Multiple schedule table support

**Location**: `fsw/apps/sch/`

#### Stored Command (SC)

**Purpose**: Manages autonomous command sequences with time tags.

**Functions**:
- Absolute Time Sequence (ATS) management
- Relative Time Sequence (RTS) management
- Command sequencing
- Time-tagged command execution
- Command script loading and validation
- Command execution statistics

**Location**: `fsw/apps/sc/`

---

### Data Management Applications

#### Data Storage (DS)

**Purpose**: Stores Software Bus messages in files for later retrieval and transfer.

**Functions**:
- Message subscription and storage
- File creation and management
- Storage device management
- Multiple file support
- File statistics

**Location**: `fsw/apps/ds/`

#### File Manager (FM)

**Purpose**: Provides onboard file system management services.

**Functions**:
- File copy, move, rename
- File deletion
- Directory creation/deletion
- File and directory information
- Directory listings
- File decompression
- File integrity checking

**Location**: `fsw/apps/fm/`

#### CFDP Application (CF)

**Purpose**: Provides CCSDS File Delivery Protocol (CFDP) compliant file transfer services.

**Functions**:
- File receive and transmit
- CFDP PDU processing
- File transfer protocol implementation
- Transfer statistics

**Location**: `fsw/apps/cf/`

---

### Monitoring & Control Applications

#### Limit Checker (LC)

**Purpose**: Monitors telemetry data points and compares values against predefined thresholds.

**Functions**:
- Telemetry point monitoring
- Threshold limit checking
- Limit violation detection
- Event generation on violations
- RTS triggering on violations
- Watchpoint management

**Location**: `fsw/apps/lc/`

---

### Network & Communication Applications

#### Software Bus Network (SBN)

**Purpose**: Extends the Software Bus across multiple processors, partitions, or networks.

**Functions**:
- Multi-processor SB bridging
- Network protocol support
- Subscription synchronization
- Message forwarding
- Peer management

**Location**: `fsw/apps/sbn/`

#### SBN Client

**Purpose**: Client interface for Software Bus Network.

**Location**: `fsw/apps/sbn_client/`

---

### Hardware Abstraction

#### Hardware Library (HWLIB)

**Purpose**: Provides hardware bus abstraction layer for I2C, SPI, CAN, and UART interfaces.

**Functions**:
- I2C interface abstraction
- SPI interface abstraction (with chip select management)
- CAN interface abstraction
- UART interface abstraction
- GPIO interface
- Platform-specific hardware drivers

**Protocols Supported**:
- I2C: Up to 30 devices
- SPI: 3 buses, 10 devices per bus
- CAN: Up to 30 devices
- UART: Up to 30 devices

**Location**: `fsw/apps/hwlib/`

#### IO Library

**Purpose**: Provides I/O abstraction and transport layer interfaces.

**Location**: `fsw/apps/io_lib/`

---

### Component Applications

**Purpose**: Mission-specific hardware component applications that interface with spacecraft hardware through the Hardware Library (HWLIB).

**Location**: `components/*/fsw/`

Each component typically includes:
- Flight Software (cFS application)
- Ground Software (command/telemetry definitions)
- Simulator (hardware simulation)
- Support files (configuration, documentation)

#### Attitude Determination and Control Components

##### Generic ADCS (Attitude Determination and Control System)
- **Purpose**: Provides attitude determination and control system functionality
- **Communication**: Varies based on implementation
- **Location**: `components/generic_adcs/`

##### Generic IMU (Inertial Measurement Unit)
- **Purpose**: Measures linear and angular acceleration in three axes using accelerometers and gyroscopes
- **Communication**: CAN bus protocol
- **Features**:
  - Provides attitude, heading, and rotation data
  - IEEE 754 floating-point data format
  - Command-based data requests
- **Location**: `components/generic_imu/`

##### Generic Star Tracker
- **Purpose**: Provides high-accuracy attitude determination using star field recognition
- **Communication**: UART (115200 8N1)
- **Features**:
  - Field of view: +/- 4 degrees
  - Quaternion output (Q0, Q1, Q2, Q3)
  - Valid flag for quaternion status
  - Header/trailer protocol (0xDEAD/0xBEEF)
- **Location**: `components/generic_star_tracker/`

##### Generic CSS (Coarse Sun Sensor)
- **Purpose**: Provides coarse sun angle measurements using multiple photodiodes
- **Communication**: I2C protocol (address 0x40)
- **Features**:
  - 6 ADC channels for voltage measurements
  - Big endian data format
  - Voltage conversion: uint16 value * 0.001V
- **Location**: `components/generic_css/`

##### Generic FSS (Fine Sun Sensor)
- **Purpose**: Provides precise sun angle measurements with high accuracy
- **Communication**: SPI protocol
- **Features**:
  - 2-axis sensor
  - Field of view: +/- 60 degrees
  - Alpha and beta angle outputs
  - Error code reporting (sun in/out of FOV)
  - Sync word protocol (0xDEADBEEF)
- **Location**: `components/generic_fss/`

##### Generic Magnetometer (MAG)
- **Purpose**: Measures magnetic field strength in three axes
- **Communication**: SPI protocol (chip select 2)
- **Features**:
  - 3-axis magnetic field data (X, Y, Z)
  - Header/trailer protocol (0xDEAD/0xBEEF)
  - 32-bit signed integer data format
- **Location**: `components/generic_mag/`

#### Actuation Components

##### Generic Reaction Wheel
- **Purpose**: Provides attitude control torque through momentum exchange
- **Communication**: Varies based on implementation
- **Features**:
  - Momentum storage and release
  - Speed control
- **Location**: `components/generic_reaction_wheel/`

##### Generic Thruster
- **Purpose**: Provides translational and rotational control through thrust generation
- **Communication**: UART (115200 8N1)
- **Features**:
  - Multiple thruster support (0-3)
  - Percentage-based thrust control (0-100%)
  - Header/trailer protocol (0xDEAD/0xBEEF)
  - Direct spacecraft translation/rotation control
- **Location**: `components/generic_thruster/`

##### Generic Torquer (Magnetorquer)
- **Purpose**: Provides attitude control through magnetic field interaction with Earth's magnetic field
- **Communication**: Uses HWLIB torquer library (PWM interface)
- **Features**:
  - Current-based control (percentage of maximum)
  - Magnetic field generation
  - Used for wheel unloading and fine attitude control
  - Coordinate system: +z along coil axis
- **Location**: `components/generic_torquer/`

#### Power and Communication Components

##### Generic EPS (Electrical Power System)
- **Purpose**: Manages spacecraft power distribution and monitoring
- **Communication**: I2C protocol (1MHz, address 0x2B)
- **Features**:
  - 8 switchable power channels
  - Battery voltage and temperature monitoring
  - Solar array voltage and temperature monitoring
  - Multiple bus voltage monitoring (3.3V, 5.0V, 12.0V)
  - Per-channel voltage, current, and status
  - Spacecraft reset capability
  - CRC8 error checking
- **Location**: `components/generic_eps/`

##### Generic Radio
- **Purpose**: Provides communication interface between spacecraft and ground
- **Communication**: UDP sockets
- **Features**:
  - Primary and proximity communication interfaces
  - Multiple UDP ports for FSW/GSW communication
  - Forward data capability
  - Signal strength monitoring
  - Configuration management
- **Location**: `components/generic_radio/`

#### Navigation Components

##### NovAtel OEM615 GPS Receiver
- **Purpose**: Provides Global Navigation Satellite System (GNSS) positioning and timing
- **Communication**: USART (Universal Synchronous/Asynchronous Receiver/Transmitter)
- **Features**:
  - Dual-frequency GNSS receiver
  - Multiple log types (BESTXYZA, GPGGA, RANGECMPA, etc.)
  - Configurable logging periods
  - ASCII command interface
  - Standard NOS3 component commands (NOOP, HK, etc.)
- **Location**: `components/novatel_oem615/`

#### Payload Components

##### ArduCam Mini
- **Purpose**: Camera system for image capture
- **Communication**: Varies based on implementation
- **Features**:
  - ArduCAM-M-2MP OV2640 support
  - Image capture and storage
- **Location**: `components/arducam/`

#### Software and Management Components

##### MGR (Manager)
- **Purpose**: Mission management application for storing and managing mission-critical telemetry
- **Communication**: Software Bus only (no physical hardware)
- **Features**:
  - Mission telemetry storage
  - File-based persistence (store/load from file)
  - Mission-specific operational functionality
  - Deployable device management capability
- **Location**: `components/mgr/`

##### SYN (SYNOPSIS)
- **Purpose**: Science Yield improvement via Onboard Prioritization and Summary of Information System
- **Communication**: Software Bus and file system
- **Features**:
  - Autonomous science data product generation
  - Data product prioritization
  - Downlink planning
  - ASDS (Autonomous Science Data Systems) framework
  - Database management for data products
  - Integration with OWLS project data
- **Location**: `components/syn/`

##### OnAIR (On-board Artificial Intelligence Research)
- **Purpose**: Framework enabling AI algorithms written in Python to interact with cFS
- **Communication**: Software Bus, Redis, or file-based
- **Features**:
  - Python-based AI algorithm integration
  - Telemetry data ingestion from multiple sources
  - Plugin architecture for AI components
  - Complex reasoning and diagnosis capabilities
  - Kalman filtering support
  - CSV output and reporting plugins
  - Redis adapter for real-time telemetry
  - SBN adapter for cFS Software Bus Network
- **Location**: `components/onair/`

##### CryptoLib
- **Purpose**: Provides software-only solution for securing communications using CCSDS Space Data Link Security Protocol - Extended Procedures (SDLS-EP)
- **Communication**: Software Bus
- **Features**:
  - Secure communication between spacecraft and ground
  - SDLS-EP protocol implementation
  - Encryption and authentication
- **Location**: `components/cryptolib/`

#### Development and Testing Components

##### Sample Component
- **Purpose**: Template component for development and testing
- **Communication**: UART
- **Features**:
  - Example component structure
  - Template generator for new components
  - Multiple command support
  - Telemetry and data request capabilities
  - Used as basis for creating new components
- **Location**: `components/sample/`

---

## Message Flow Architecture

```mermaid
sequenceDiagram
    participant GSW as Ground Software
    participant CI as Command Ingest
    participant SB as Software Bus
    participant APP as Application
    participant TO as Telemetry Output
    participant HWLIB as Hardware Library
    participant HW as Hardware Simulator

    GSW->>CI: Command (UDP/TCP)
    CI->>SB: Command Message
    SB->>APP: Routed Command
    APP->>EVS: Event Message
    APP->>SB: Telemetry Message
    APP->>HWLIB: Hardware Command
    HWLIB->>HW: I2C/SPI/CAN/UART
    HW-->>HWLIB: Hardware Response
    HWLIB-->>APP: Hardware Data
    APP->>SB: Telemetry with HW Data
    SB->>TO: Telemetry Message
    TO->>GSW: Telemetry (UDP/TCP)
    EVS->>SB: Event Telemetry
    SB->>TO: Event Message
    TO->>GSW: Event Telemetry
```

## Software Bus Publish/Subscribe Model

```mermaid
graph LR
    subgraph "Software Bus (SB)"
        SB_CORE[SB Core<br/>Message Router]
    end

    APP1[Application 1] -->|Publish MsgID 1| SB_CORE
    APP2[Application 2] -->|Publish MsgID 2| SB_CORE
    APP3[Application 3] -->|Publish MsgID 3| SB_CORE

    SB_CORE -->|Subscribe MsgID 1| APP2
    SB_CORE -->|Subscribe MsgID 1| APP4
    SB_CORE -->|Subscribe MsgID 2| APP1
    SB_CORE -->|Subscribe MsgID 3| APP4
    SB_CORE -->|Subscribe MsgID 3| APP5

    APP4[Application 4]
    APP5[Application 5]
```

**Key Features**:
- One-to-one messaging
- One-to-many messaging (broadcast)
- Many-to-one messaging (aggregation)
- Dynamic subscription/unsubscription
- Message filtering by Message ID
- Pipe-based message delivery

## Application Startup Sequence

1. **System Boot**: PSP initializes hardware
2. **OSAL Initialization**: OSAL initializes OS services
3. **cFE Core Services Startup**:
   - ES starts first
   - EVS starts
   - SB starts
   - TBL starts
   - TIME starts
4. **ES Reads Startup Script**: `cfe_es_startup.scr`
5. **Applications Loaded**: ES loads applications per startup script
   - Applications register with ES
   - Applications create SB pipes
   - Applications subscribe to messages
   - Applications initialize

## File System Layout

```
fsw/
├── osal/          # OS Abstraction Layer
├── psp/           # Platform Support Package
├── cfe/           # Core Flight Executive
│   ├── modules/
│   │   ├── es/    # Executive Service
│   │   ├── sb/    # Software Bus Service
│   │   ├── evs/   # Event Service
│   │   ├── tbl/   # Table Service
│   │   ├── time/  # Time Service
│   │   ├── fs/    # File Service
│   │   └── ...
│   └── ...
├── apps/          # Core cFS Applications
│   ├── ci/        # Command Ingest
│   ├── to/        # Telemetry Output
│   ├── sch/       # Scheduler
│   ├── sc/        # Stored Command
│   ├── ds/        # Data Storage
│   ├── fm/        # File Manager
│   ├── cf/        # CFDP
│   ├── lc/        # Limit Checker
│   ├── sbn/       # Software Bus Network
│   ├── hwlib/     # Hardware Library
│   └── ...
└── components/    # Mission Components
    └── */fsw/     # Component Flight Software
```

## Communication Patterns

### Command Flow
1. Ground Software → CI (UDP/TCP)
2. CI → SB (Command Message)
3. SB → Target Application (routed by Message ID)
4. Application processes command
5. Application → EVS (Event messages)
6. Application → SB (Command acknowledgment telemetry)

### Telemetry Flow
1. Application → SB (Telemetry Message)
2. SB → TO (routed by subscription)
3. TO → Ground Software (UDP/TCP)

### Hardware Access Flow
1. Application → HWLIB API (I2C/SPI/CAN/UART call)
2. HWLIB → OSAL/PSP (low-level hardware access)
3. Hardware → HWLIB (response)
4. HWLIB → Application (data return)
5. Application → SB (telemetry with hardware data)

### Time Synchronization Flow
1. TIME Service receives external time signal
2. TIME → SB (1 Hz time signal)
3. SB → SCH (time signal)
4. SCH → SB (major frame wake-up messages)
5. SB → Applications (scheduled wake-ups)

## Key Design Principles

1. **Layered Architecture**: Clear separation of concerns (OSAL → PSP → cFE → Apps)
2. **Publish/Subscribe**: Loose coupling between applications via Software Bus
3. **Platform Independence**: OSAL and PSP abstractions enable portability
4. **Dynamic Loading**: Applications can be loaded/unloaded at runtime
5. **Standardized APIs**: Consistent interfaces across all services
6. **Event-Driven**: Event Service for logging and monitoring
7. **Time Division Multiplexing**: Deterministic scheduling via SCH
8. **Table-Driven Configuration**: TBL service for runtime configuration
9. **Hardware Abstraction**: HWLIB enables hardware independence
10. **Message-Based**: All inter-application communication via SB messages

## Typical NOS3 Configuration

Based on the startup script, a typical NOS3 configuration includes:

**Core Services** (always loaded):
- CFE_ES, CFE_EVS, CFE_SB, CFE_TBL, CFE_TIME

**Core Applications**:
- CI (Command Ingest)
- TO (Telemetry Output)
- SCH (Scheduler)
- SC (Stored Command)
- DS (Data Storage)
- FM (File Manager)
- CF (CFDP)
- LC (Limit Checker)
- SBN (Software Bus Network)

**Hardware Abstraction**:
- HWLIB (Hardware Library)
- IO_LIB (IO Library)

**Mission Components**:
- **Attitude Determination**: Generic ADCS, Generic IMU, Generic Star Tracker, Generic CSS, Generic FSS, Generic Magnetometer
- **Actuation**: Generic Reaction Wheel, Generic Thruster, Generic Torquer
- **Power & Communication**: Generic EPS, Generic Radio
- **Navigation**: NovAtel OEM615 GPS
- **Payload**: ArduCam Mini
- **Software**: MGR (Manager), SYN (SYNOPSIS), OnAIR (AI Framework), CryptoLib
- **Development**: Sample Component (template)
- Custom mission-specific components

