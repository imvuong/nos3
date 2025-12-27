# NOS3 Setup and Build Instructions

## Prerequisites

Ensure you have Docker and Docker Compose installed on your system.

## Initial Setup

1. Clone the repository and initialize submodules:

```bash
git clone https://github.com/nasa/nos3.git
cd nos3
git submodule update --init --recursive
```

## Environment Preparation

2. Prepare the development environment:

```bash
make prep
```

This command sets up the Docker containers, clones required repositories (including the 42 simulator), and creates necessary directories for NOS3 development.

## Configuration

3. Configure the mission:

```bash
make config
```

This step generates the mission configuration files needed for building and running NOS3.

## Building Components

4. Build the Flight Software (FSW):

```bash
make fsw
```

Compiles the flight software binaries needed for the spacecraft simulation.

5. Build the Simulators:

```bash
make sim
```

Builds the simulation binaries that model spacecraft dynamics and hardware.

6. Build the Ground Software (GSW):

```bash
make gsw
```

Compiles the ground software binaries, including the ground station interface and command/telemetry systems.

## Running the System

7. Launch the system with Docker:

```bash
make headless
```

Launches NOS3 in headless mode with Docker. This starts all components (flight software, simulators, and ground software) without GUI interfaces.

## Stopping the System

8. Stop all running components:

```bash
make headless-stop
```

Stops all NOS3 services, containers, and processes.

## Additional Information

- For a full build of all components, you can use: `make all`
- To launch with a GUI interface, use: `make launch`
- For help with additional commands, run: `make help` or `make help-all`
- To clean build artifacts: `make clean`
