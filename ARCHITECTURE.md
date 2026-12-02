# NOS3 System Architecture

## Overview

NOS3 (NASA Operational Simulator for Small Satellites) is a comprehensive spacecraft simulation system that uses Docker containers to provide an isolated, reproducible environment for flight software development, integration & test, mission operations training, and verification & validation.

## System Architecture Diagram

### High-Level Architecture
```mermaid
graph TB
  %% High-Level Architecture (Simplified)

  subgraph GSL["Ground Software Layer"]
    GSW["Ground Software Container<br/>OpenC3 / COSMOS / YAMCS"]
  end

  subgraph CORE["Core Network (nos3-core)"]
    CORENET["Core Services<br/>Terminals / Sim-Bridge / Time Driver"]
  end

  subgraph SC["Spacecraft Network (nos3-sc01)"]
    subgraph FLT["Flight Software"]
      FSW["Flight Software (cFS)"]
      CRYPTO["CryptoLib"]
    end

    subgraph MID["Middleware"]
      NOSENG["NOS Engine Server<br/>(bus + message passing)"]
    end

    subgraph DYN["Dynamics & Environment"]
      F42["42 Dynamics Engine"]
      TRUTH["Truth 42 Simulator"]
    end

    subgraph HWSIM["Hardware Component Simulators"]
      SIMS["Sensors / Actuators / Radio / Camera<br/>(all device sims)"]
    end
  end

  %% Primary links
  GSW <-->|Commands / Telemetry| FSW
  GSW <-->|Network bridge| CORENET
  CORENET <-->|Cmd/Tlm + Time| SC

  %% Internal spacecraft links
  FSW <-->|HW bus interface| NOSENG
  CRYPTO <-->|Security support| FSW
  NOSENG <-->|I2C / SPI / CAN / UART| SIMS

  F42 <-->|Environment state| TRUTH
  TRUTH <-->|Env data| NOSENG
  F42 <-->|Time driven via| NOSENG

  style GSW fill:#e1f5ff
  style FSW fill:#ffe1f5
  style NOSENG fill:#fff5e1
  style F42 fill:#e1ffe1
  style CORENET fill:#f0f0f0
```
### Hardware components

```mermaid
graph LR
    subgraph FSW_LAYER [Flight Software Layer]
        FSW[cFS/F' Flight Software]
        HWLIB[Hardware Library Interface]
        FSW --- HWLIB
    end

    subgraph BUS_MIDDLEWARE [Communication Middleware]
        NOSENGINE[NOS Engine Message Bus<br/><i>Simulated I2C, SPI, UART, CAN</i>]
    end

    subgraph HW_SIMS [Hardware Component Simulators]
        subgraph SENSORS [Sensors]
            CSS[Coarse Sun Sensor]
            FSS[Fine Sun Sensor]
            GPS[GPS Receiver]
            IMU[Inertial Measurement Unit]
            MAG[Magnetometer]
            STAR[Star Tracker]
            CAM[Camera System]
        end

        subgraph ACTUATORS [Actuators]
            RW[Reaction Wheels 0-2]
            THR[Thrusters]
            TORQ[Magnetic Torquers]
        end

        subgraph INFRA [Power & Comms]
            EPS[Electrical Power System]
            RADIO[Radio Transceiver]
        end
    end

    subgraph PHYSICS_ENV [Physics & Environment]
        FORTYTWO[42 Dynamics Engine]
        TRUTH[Truth Data Provider]
    end

    %% Connections
    HWLIB <==>|Bus Protocol Calls| NOSENGINE
    
    %% Hardware to Bus
    SENSORS <--> NOSENGINE
    ACTUATORS <--> NOSENGINE
    INFRA <--> NOSENGINE

    %% Physics Loop
    FORTYTWO <-->|State Vectors| TRUTH
    TRUTH <-->|Environmental Truth| SENSORS
    ACTUATORS -->|Force/Torque Vectors| FORTYTWO
    
    %% External Comms
    RADIO <-->|RF Link Sim| GSW[(Ground Software)]

    %% Styling
    style HW_SIMS fill:#f9f9f9,stroke:#333,stroke-dasharray: 5 5
    style SENSORS fill:#e1f5fe,stroke:#01579b
    style ACTUATORS fill:#fff3e0,stroke:#e65100
    style INFRA fill:#f3e5f5,stroke:#4a148c
    style PHYSICS_ENV fill:#e8f5e9,stroke:#1b5e20
    style BUS_MIDDLEWARE fill:#fffde7,stroke:#fbc02d
```
### Detailed Architecture

```mermaid
graph TD
    subgraph "Ground Software Layer"
        GSW[Ground Software Container<br/>cosmos-openc3-operator-1<br/>OpenC3/COSMOS/YAMCS]
    end

    subgraph "Core Network: nos3-core"
        NOSTERM[nos-terminal<br/>stdio-terminal]
        NOSUDP[nos-udp-terminal<br/>udp-terminal]
        SIMBRIDGE[nos-sim-bridge<br/>cmd/bus bridge]
        TIMEDRIVER[nos-time-driver<br/>Time synchronization]
    end

    subgraph "Spacecraft Network: nos3-sc01"
        subgraph "Flight Software"
            FSW[Flight Software<br/>sc01_nos_fsw<br/>core-cpu1<br/>cFS/F']
        end

        subgraph "Dynamics & Environment"
            FORTYTWO[42 Dynamics Engine<br/>sc01-fortytwo<br/>Spacecraft dynamics<br/>Attitude & Ephemeris<br/>VNC:5801]
        end

        subgraph "Middleware"
            NOSENGINE[NOS Engine Server<br/>sc01-nos-engine-server<br/>Message passing middleware<br/>I2C/SPI/CAN/UART buses]
            CRYPTOLIB[CryptoLib<br/>sc01-cryptolib<br/>Security/Crypto support]
        end

        subgraph "Truth Simulator"
            TRUTH42[Truth 42 Sim<br/>sc01-truth42sim<br/>Environmental data provider]
        end

        subgraph "Hardware Component Simulators"
            CSS[CSS Sim<br/>generic-css-sim<br/>Coarse Sun Sensor]
            EPS[EPS Sim<br/>generic-eps-sim<br/>Electrical Power System]
            FSS[FSS Sim<br/>generic-fss-sim<br/>Fine Sun Sensor]
            GPS[GPS Sim<br/>gps<br/>GPS Receiver]
            IMU[IMU Sim<br/>generic-imu-sim<br/>Inertial Measurement Unit]
            MAG[MAG Sim<br/>generic-mag-sim<br/>Magnetometer]
            RADIO[Radio Sim<br/>generic-radio-sim<br/>Communication Radio]
            RW0[Reaction Wheel 0<br/>generic-reactionwheel-sim0]
            RW1[Reaction Wheel 1<br/>generic-reactionwheel-sim1]
            RW2[Reaction Wheel 2<br/>generic-reactionwheel-sim2]
            STAR[Star Tracker Sim<br/>generic-star-tracker-sim]
            THRUSTER[Thruster Sim<br/>generic-thruster-sim]
            TORQUER[Torquer Sim<br/>generic-torquer-sim]
            CAM[CAM Sim<br/>camsim<br/>Camera]
        end
    end

    %% Connections from Ground Software
    GSW <-->|Commands/Telemetry| FSW
    GSW <-->|Network alias: cosmos, active-gs| SIMBRIDGE

    %% Core network connections to spacecraft
    NOSTERM <-->|Connected| FSW
    NOSUDP <-->|Connected| FSW
    SIMBRIDGE <-->|Command/Telemetry Bus| FSW
    TIMEDRIVER <-->|Time Sync| NOSENGINE

    %% Flight Software connections
    FSW <-->|Hardware Bus Interface<br/>via HWLIB| NOSENGINE

    %% NOS Engine connections to simulators
    NOSENGINE <-->|I2C/SPI/CAN/UART| CSS
    NOSENGINE <-->|I2C/SPI/CAN/UART| EPS
    NOSENGINE <-->|I2C/SPI/CAN/UART| FSS
    NOSENGINE <-->|I2C/SPI/CAN/UART| GPS
    NOSENGINE <-->|I2C/SPI/CAN/UART| IMU
    NOSENGINE <-->|I2C/SPI/CAN/UART| MAG
    NOSENGINE <-->|I2C/SPI/CAN/UART| RADIO
    NOSENGINE <-->|I2C/SPI/CAN/UART| RW0
    NOSENGINE <-->|I2C/SPI/CAN/UART| RW1
    NOSENGINE <-->|I2C/SPI/CAN/UART| RW2
    NOSENGINE <-->|I2C/SPI/CAN/UART| STAR
    NOSENGINE <-->|I2C/SPI/CAN/UART| THRUSTER
    NOSENGINE <-->|I2C/SPI/CAN/UART| TORQUER
    NOSENGINE <-->|I2C/SPI/CAN/UART| CAM

    %% Dynamics connections
    FORTYTWO <-->|Environmental Data<br/>Ephemeris, Attitude, Sun, Mag Field| TRUTH42
    TRUTH42 <-->|Environmental State| NOSENGINE
    FORTYTWO <-->|Time driven via| NOSENGINE

    %% Radio to Ground
    RADIO <-->|UDP<br/>Commands/Telemetry| GSW

    %% CryptoLib connection
    CRYPTOLIB <-->|Security Support| FSW

    style GSW fill:#e1f5ff
    style FSW fill:#ffe1f5
    style NOSENGINE fill:#fff5e1
    style FORTYTWO fill:#e1ffe1
    style TIMEDRIVER fill:#f0f0f0
```

## Detailed Component Description

### Ground Software (GSW)

**Container**: `cosmos-openc3-operator-1`

The ground software layer provides the operator interface for commanding and monitoring the spacecraft. NOS3 supports multiple ground software options:

- **OpenC3**: Modern, web-based ground system (default)
- **COSMOS**: Legacy Ball Aerospace COSMOS ground system
- **YAMCS**: YAMCS mission control system

The ground software communicates with the flight software through command and telemetry interfaces, and connects to the spacecraft network(s) via Docker networking.

### Core Network (nos3-core)

Shared containers that support all spacecraft in the system:

1. **nos-terminal**: Provides stdio terminal interface for scripting and debugging
2. **nos-udp-terminal**: Provides UDP-based terminal interface for remote access
3. **nos-sim-bridge**: Command and telemetry bus bridge between ground software and simulators
4. **nos-time-driver**: Central time synchronization driver that distributes time to all simulators and flight software via NOS Engine

### Spacecraft Network (nos3-sc01, nos3-sc02, ...)

Each spacecraft simulation runs in its own isolated Docker network. The default configuration launches one spacecraft (`sc01`), but the system supports multiple spacecraft.

#### Flight Software (FSW)

**Container**: `sc01_nos_fsw`

Runs the actual flight software stack:
- **cFS (Core Flight System)**: NASA's flight software framework, or
- **F' (F Prime)**: NASA's embedded systems framework

The flight software executes as if it were running on actual hardware, with no knowledge that it's running in a simulation. It communicates with hardware simulators through the NOS Engine middleware via the Hardware Library (HWLIB).

#### Dynamics Engine (42)

**Container**: `sc01-fortytwo`

42 is a general-purpose, multi-body, multi-spacecraft dynamics simulator that:
- Maintains spacecraft attitude and orientation
- Computes ephemeris (position/velocity)
- Provides environmental data (sun vector, magnetic field, etc.)
- Runs with VNC interface accessible at `http://localhost:5801` (for sc01)

#### NOS Engine Server

**Container**: `sc01-nos-engine-server`

NOS Engine is the message passing middleware that simulates hardware buses:
- Provides abstracted bus interfaces (I2C, SPI, CAN, UART)
- Manages nodes and buses for component communication
- Enables time synchronization across all simulators
- Allows fault injection and bus error simulation

#### Hardware Component Simulators

Each component simulator runs in its own container and simulates specific spacecraft hardware:

- **CSS** (Coarse Sun Sensor): Solar array orientation sensors
- **EPS** (Electrical Power System): Power management and battery simulation
- **FSS** (Fine Sun Sensor): High-precision sun sensing
- **GPS**: GPS receiver simulation
- **IMU** (Inertial Measurement Unit): Gyroscope and accelerometer
- **MAG** (Magnetometer): Magnetic field sensing
- **Radio**: Communication system (UDP-based, interfaces with ground)
- **Reaction Wheels** (0, 1, 2): Attitude control actuators
- **Star Tracker**: Star field-based attitude determination
- **Thruster**: Propulsion system
- **Torquer**: Magnetic torque rods
- **CAM**: Camera system

All component simulators communicate with the flight software through NOS Engine buses, simulating the actual hardware bus protocols (I2C, SPI, CAN, UART).

#### Truth 42 Simulator

**Container**: `sc01-truth42sim`

Provides environmental data from the 42 dynamics engine to other simulators that need orbital/attitude information.

#### CryptoLib

**Container**: `sc01-cryptolib`

Provides cryptographic and security services for the flight software.

## Communication Flow

1. **Operator → Ground Software**: Operator uses OpenC3/COSMOS/YAMCS interface to send commands
2. **Ground Software → Flight Software**: Commands flow through Docker network to flight software
3. **Flight Software → NOS Engine**: Flight software uses HWLIB to communicate with hardware via NOS Engine
4. **NOS Engine → Component Simulators**: NOS Engine routes messages to appropriate hardware simulators
5. **Component Simulators → NOS Engine**: Simulators respond with telemetry/data
6. **NOS Engine → Flight Software**: Responses flow back through NOS Engine to flight software
7. **Flight Software → Ground Software**: Telemetry flows back to ground software
8. **Ground Software → Operator**: Operator sees telemetry in ground system interface

## Network Architecture

- **nos3-core**: Bridge network (192.168.41.0/24) containing shared services
- **nos3-sc01, nos3-sc02, ...**: Individual bridge networks for each spacecraft
- Ground software container connects to both core and spacecraft networks
- Core containers connect to spacecraft networks for time sync and terminal access

## Container Isolation

Each process runs in its own container following Docker best practices:
- Process isolation
- Resource limits (CPU, memory)
- Network isolation via Docker networks
- Volume mounts for shared data and configuration
- Log management (JSON file driver with rotation)

## Time Synchronization

The `nos-time-driver` container drives time progression for the entire simulation. Time flows through NOS Engine to:
- All component simulators
- Flight software
- 42 dynamics engine
- Ground software

This ensures all components operate on a synchronized timeline.

## Multi-Spacecraft Support

While the default configuration launches one spacecraft (sc01), NOS3 can be configured to launch multiple spacecraft. Each spacecraft runs in its own isolated network with its own set of containers, but shares the core network services (time driver, terminals, etc.).

