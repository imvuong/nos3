#!/bin/bash -i
set -e

# Default GSW is cosmos
GSW="openc3"

# Parse GSW selection
while [[ $# -gt 0 ]]; do
  case "$1" in
    --use-yamcs)
      GSW="yamcs"
      shift
      ;;
    --use-cosmos-gui)
      GSW="cosmos-gui"
      shift
      ;;      
    --use-cosmos)
      GSW="cosmos"
      shift
      ;;
    --use-openc3)
      GSW="openc3"
      shift
      ;;
    *)
      echo "Unknown option: $1"
      echo "Usage: $0 [--use-cosmos | --use-cosmos-gui | --use-yamcs | --use-openc3]"
      exit 1
      ;;
  esac
done

SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )
source "$SCRIPT_DIR/env.sh"

if [ ! -d $USER_NOS3_DIR ]; then
    echo ""
    echo "    Need to run make prep first!"
    echo ""
    exit 1
fi

if [ ! -d $BASE_DIR/cfg/build ]; then
    echo ""
    echo "    Need to run make config first!"
    echo ""
    exit 1
fi

mkdir -p $FSW_DIR/data/{cam,evs,hk,inst}
mkdir -p /tmp/nos3/data/{cam,evs,hk,inst} /tmp/nos3/uplink
cp $BASE_DIR/fsw/build/exe/cpu1/cf/cfe_es_startup.scr /tmp/nos3/uplink/tmp0.so 2>/dev/null || true
cp $BASE_DIR/fsw/build/exe/cpu1/cf/sample.so /tmp/nos3/uplink/tmp1.so 2>/dev/null || true

# Remove existing network if it exists, disconnecting containers first if needed
if $DNETWORK inspect nos3-core >/dev/null 2>&1; then
    echo "Removing existing nos3-core network..."
    # Try to remove the network first
    if ! $DNETWORK rm nos3-core 2>/dev/null; then
        # If removal failed, disconnect all containers from the network
        echo "Disconnecting containers from nos3-core network..."
        CONTAINERS=$($DCALL ps -a --format "{{.Names}}" 2>/dev/null || true)
        for container in $CONTAINERS; do
            $DNETWORK disconnect nos3-core "$container" 2>/dev/null || true
        done
        # Try removing again
        $DNETWORK rm nos3-core 2>/dev/null || true
    fi
fi
$DNETWORK create \
    --driver=bridge \
    --subnet=192.168.41.0/24 \
    --gateway=192.168.41.1 \
    nos3-core

# Clean up existing containers that might conflict
echo "Cleaning up existing containers..."
CONTAINER_NAMES=(
    "cosmos-openc3-operator-1"
    "nos-terminal"
    "nos-udp-terminal"
    "nos-sim-bridge"
    "nos-time-driver"
)

# Remove containers if they exist
for container_name in "${CONTAINER_NAMES[@]}"; do
    if $DCALL ps -a --format "{{.Names}}" | grep -q "^${container_name}$"; then
        echo "Removing existing container: $container_name"
        $DCALL rm -f "$container_name" 2>/dev/null || true
    fi
done

echo "Launch GSW..."

if [ "$GSW" == "cosmos" ]; then
  echo "Launching COSMOS..."
  # Remove existing container if it exists
  $DCALL rm -f cosmos-openc3-operator-1 2>/dev/null || true
  $DCALL run -d --name cosmos-openc3-operator-1 \
      --log-driver json-file --log-opt max-size=5m --log-opt max-file=3 \
      -v "$GSW_DIR/config:/cosmos/config:ro" \
      -v "$GSW_DIR:/cosmos" \
      -v "$BASE_DIR/scripts:/scripts:ro" \
      -v /tmp/nos3:/tmp/nos3 \
      --network=nos3-core \
      -v /tmp/.X11-unix:/tmp/.X11-unix:ro \
      -e DISPLAY=$DISPLAY \
      -e QT_X11_NO_MITSHM=1 \
      -e PROCESSOR_ENDIANNESS="LITTLE_ENDIAN" \
      -w /cosmos/tools \
      ballaerospace/cosmos:4.5.0 tail -f /dev/null

  sleep 5
  $DCALL exec cosmos-openc3-operator-1 bash -c "apt update && apt install -y xvfb"
  $DCALL exec -d cosmos-openc3-operator-1 bash -c "xvfb-run ruby CmdTlmServer /cosmos/config/tools/cmd_tlm_server/cmd_tlm_server.txt"

elif [ "$GSW" == "cosmos-gui" ]; then
    # Remove existing container if it exists
    $DCALL rm -f cosmos-openc3-operator-1 2>/dev/null || true
    $DFLAGS -v $BASE_DIR:$BASE_DIR -dit -v /tmp/nos3:/tmp/nos3 -v /tmp/.X11-unix:/tmp/.X11-unix:ro -e DISPLAY=$DISPLAY -e QT_X11_NO_MITSHM=1 -e PROCESSOR_ENDIANNESS="LITTLE_ENDIAN" -w $GSW_DIR --name cosmos-openc3-operator-1 --network=nos3-core ballaerospace/cosmos:4.5.0

    echo ""
    echo "Please quickly click the COSMOS Ok button to launch"
    echo "Afterwards click the top left COSMOS button in the NOS3 Launcher"
    sleep 20
    echo ""
    echo "If you haven't fully started COSMOS by now, you're too late ... start over"
    echo ""

elif [ "$GSW" == "yamcs" ]; then
  echo "Launching YAMCS..."
  YAMCS_CFG_BUILD_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )
  YAMCS_SCRIPT_DIR=$YAMCS_CFG_BUILD_DIR
  source $YAMCS_SCRIPT_DIR/env.sh

  # rm -rf $USER_NOS3_DIR/yamcs 2> /dev/null
  cp -r $BASE_DIR/gsw/yamcs $USER_NOS3_DIR/
  echo "Directories Created"

  # Remove existing container if it exists
  $DCALL rm -f cosmos-openc3-operator-1 2>/dev/null || true
  $DCALL run -dit \
      --name cosmos-openc3-operator-1 \
      --hostname cosmos \
      --network=nos3-core \
      --network-alias=cosmos \
      -p 8090:8090 -p 5012:5012 \
      -e COMPONENT_DIR=$COMPONENT_DIR \
      -v $BASE_DIR:$BASE_DIR \
      -v $USER_NOS3_DIR:$USER_NOS3_DIR \
      -w $USER_NOS3_DIR/yamcs \
      $DBOX \
      mvn -Dmaven.repo.local=$USER_NOS3_DIR/.m2/repository -DCOMPONENT_DIR=$COMPONENT_DIR yamcs:run

  if command -v firefox > /dev/null 2>&1; then
    if ! pgrep -x firefox > /dev/null; then
        echo "Opening Firefox to localhost:8090..."
        sleep 30 && firefox localhost:8090 &
    fi
  else
    echo "Firefox not found. Please open localhost:8090 manually in your browser."
  fi

elif [ "$GSW" == "openc3" ]; then
  echo "Launching OpenC3..."
  
  # Check if docker compose is available
  if command -v docker-compose > /dev/null 2>&1; then
    DOCKER_COMPOSE_CMD="docker-compose"
  elif docker compose version > /dev/null 2>&1; then
    DOCKER_COMPOSE_CMD="docker compose"
  else
    echo "Error: docker-compose or 'docker compose' is required for OpenC3"
    exit 1
  fi

  # Ensure OpenC3 directory exists
  if [ ! -d "$OPENC3_DIR" ]; then
    echo "Error: OpenC3 directory not found at $OPENC3_DIR"
    echo "Please run 'make prep' first"
    exit 1
  fi

  # Check for .env file
  if [ ! -f "$OPENC3_DIR/.env" ]; then
    echo "Warning: OpenC3 .env file not found at $OPENC3_DIR/.env"
    echo "OpenC3 may not start correctly without proper configuration"
  fi

  # Start OpenC3 using docker-compose
  cd "$OPENC3_DIR"
  $DOCKER_COMPOSE_CMD -f compose.yaml up -d

  # Wait a bit for services to start
  echo "Waiting for OpenC3 services to initialize..."
  sleep 10

  # Find the actual OpenC3 operator container name
  # Docker-compose may prefix the container name with the project name
  OPENC3_CONTAINER=""
  for container_name in $($DCALL ps --format "{{.Names}}" 2>/dev/null); do
    if echo "$container_name" | grep -q "openc3-operator"; then
      OPENC3_CONTAINER="$container_name"
      break
    fi
  done

  # Connect the OpenC3 operator container to nos3-core network
  if [ -n "$OPENC3_CONTAINER" ]; then
    echo "Connecting $OPENC3_CONTAINER to nos3-core network..."
    $DNETWORK connect nos3-core "$OPENC3_CONTAINER" --alias cosmos --alias active-gs 2>/dev/null || true
  else
    echo "Warning: openc3-operator container not found. OpenC3 may not be fully started."
    echo "Available containers:"
    $DCALL ps --format "{{.Names}}" 2>/dev/null || true
  fi

  if command -v firefox > /dev/null 2>&1; then
    if ! pgrep -x firefox > /dev/null; then
      echo "Opening Firefox to localhost:2900..."
      sleep 30 && firefox localhost:2900 &
    fi
  else
    echo "Firefox not found. Please open localhost:2900 manually in your browser."
  fi

  cd "$SCRIPT_DIR"
fi

### Build 42 Docker image
FORTYTWO_IMAGE="nos3-42:latest"
FORTYTWO_DOCKERFILE_DIR="$BASE_DIR/workspace/42/containers"

echo "Building 42 Docker image..."
if [ ! -d "$FORTYTWO_DOCKERFILE_DIR" ]; then
    echo "Error: 42 Dockerfile directory not found at $FORTYTWO_DOCKERFILE_DIR"
    exit 1
fi

if [ ! -f "$FORTYTWO_DOCKERFILE_DIR/Dockerfile_with_build_x-vnc" ]; then
    echo "Error: Dockerfile_with_build_x-vnc not found at $FORTYTWO_DOCKERFILE_DIR/Dockerfile_with_build_x-vnc"
    exit 1
fi

cd "$FORTYTWO_DOCKERFILE_DIR"
$DCALL build \
    --build-arg GIT_URL=https://github.com/ericstoneking/42.git \
    --build-arg GIT_BRANCH=master \
    --build-arg VNC_PASSWORD=0123456789 \
    --tag "$FORTYTWO_IMAGE" \
    -f Dockerfile_with_build_x-vnc .

cd "$SCRIPT_DIR"

### Connections
# Remove existing containers if they exist
$DCALL rm -f nos-terminal nos-udp-terminal nos-sim-bridge nos-time-driver 2>/dev/null || true

$DCALL run -dit --name nos-terminal --network=nos3-core \
    -v "$SIM_DIR:$SIM_DIR" -w "$SIM_BIN" $DBOX \
    ./nos3-single-simulator -f nos3-simulator.xml stdio-terminal

$DCALL run -dit --name nos-udp-terminal --network=nos3-core \
    -v "$SIM_DIR:$SIM_DIR" -w "$SIM_BIN" $DBOX \
    ./nos3-single-simulator -f nos3-simulator.xml udp-terminal

$DCALL run -dit --name nos-sim-bridge --network=nos3-core \
    -v "$SIM_DIR:$SIM_DIR" -w "$SIM_BIN" $DBOX \
    ./nos3-sim-cmdbus-bridge -f nos3-simulator.xml

CFG_FILE="-f nos3-simulator.xml"

$DCALL run -dit --name nos-time-driver --network=nos3-core \
    --log-driver json-file --log-opt max-size=5m --log-opt max-file=3 \
    -v "$SIM_DIR:$SIM_DIR" -w "$SIM_BIN" $DBOX \
    ./nos3-single-simulator -f nos3-simulator.xml time

SATNUM=1
for (( i=1; i<=$SATNUM; i++ )); do
    SC_NUM="sc0"$i
    SC_NET="nos3-"$SC_NUM
    CFG_FILE="-f nos3-simulator.xml"

    # Remove existing spacecraft containers before creating network
    SC_CONTAINERS=$($DCALL ps -a --format "{{.Names}}" | grep "^${SC_NUM}" || true)
    for container in $SC_CONTAINERS; do
        echo "Removing existing container: $container"
        $DCALL rm -f "$container" 2>/dev/null || true
    done

    $DNETWORK rm $SC_NET 2>/dev/null || true
    $DNETWORK create $SC_NET

    echo "$SC_NUM - Create spacecraft network..."
    echo "$SC_NUM - Connect GSW to spacecraft network..."
    # Determine the GSW container name based on GSW type
    if [ "$GSW" == "openc3" ]; then
      # Use the container name we found earlier, or search again if not set
      if [ -z "$OPENC3_CONTAINER" ]; then
        # Find the actual OpenC3 operator container name
        # Docker-compose may prefix the container name with the project name
        for container_name in $($DCALL ps --format "{{.Names}}" 2>/dev/null); do
          if echo "$container_name" | grep -q "openc3-operator"; then
            OPENC3_CONTAINER="$container_name"
            break
          fi
        done
      fi
      GSW_CONTAINER="$OPENC3_CONTAINER"
      if [ -z "$GSW_CONTAINER" ]; then
        echo "Error: openc3-operator container not found. Cannot connect to spacecraft network."
        echo "Available containers:"
        $DCALL ps --format "{{.Names}}" 2>/dev/null || true
        exit 1
      fi
    else
      GSW_CONTAINER="cosmos-openc3-operator-1"
    fi
    $DNETWORK connect $SC_NET $GSW_CONTAINER --alias cosmos --alias active-gs

    echo "$SC_NUM - 42..."
    rm -rf $USER_NOS3_DIR/42/NOS3InOut
    cp -r $BASE_DIR/cfg/build/InOut $USER_NOS3_DIR/42/NOS3InOut
    
    # Verify required files exist
    if [ ! -f "$USER_NOS3_DIR/42/42" ]; then
        echo "Warning: 42 binary not found at $USER_NOS3_DIR/42/42"
        echo "The container may not start correctly. Please ensure the 42 binary exists."
    fi
    
    if [ ! -d "$USER_NOS3_DIR/42/NOS3InOut" ]; then
        echo "Error: Failed to create NOS3InOut directory at $USER_NOS3_DIR/42/NOS3InOut"
        echo "Source directory: $BASE_DIR/cfg/build/InOut"
        exit 1
    fi
    
    if [ ! -f "$FORTYTWO_DOCKERFILE_DIR/entrypoint.sh" ]; then
        echo "Error: entrypoint.sh not found at $FORTYTWO_DOCKERFILE_DIR/entrypoint.sh"
        exit 1
    fi
    
    # Calculate VNC port: 5801 for sc01, 5802 for sc02, etc.
    VNC_PORT=$((5800 + i))
    # Create startapp.sh script inline for 42 container
    STARTAPP_SCRIPT="$USER_NOS3_DIR/42/startapp.sh"
    cat > "$STARTAPP_SCRIPT" << 'EOF'
#!/bin/bash -x

export DISPLAY=:1

# Verify 42 binary exists (working directory is already set to /42)
if [ ! -f "./42" ]; then
    echo "Error: 42 binary not found in $(pwd)"
    echo "Looking for 42 binary..."
    find . -name "42" -type f -executable 2>/dev/null || true
    echo "Container will continue running for debugging..."
    # Don't exit - let container stay alive for debugging
fi

# Verify NOS3InOut directory exists
if [ ! -d "NOS3InOut" ]; then
    echo "Error: NOS3InOut directory not found in $(pwd)"
    echo "Current directory contents:"
    ls -la
    echo "Container will continue running for debugging..."
    # Don't exit - let container stay alive for debugging
fi

# Run 42 with NOS3InOut directory as argument if both exist
if [ -f "./42" ] && [ -d "NOS3InOut" ]; then
    echo "Starting 42 with NOS3InOut in $(pwd)..."
    # Start 42 directly in the background (not inside xterm) so graphics windows can initialize properly
    ./42 NOS3InOut > /tmp/42.log 2>&1 &
    # Start an xterm for manual access/debugging
    xterm 2>&1 || echo "Warning: Failed to start xterm" &
else
    echo "Cannot start 42 application - missing binary or NOS3InOut directory"
    echo "Starting xterm for manual debugging..."
    xterm 2>&1 || echo "Warning: Failed to start xterm" &
fi

# Keep container running
tail -f /dev/null
EOF
    chmod +x "$STARTAPP_SCRIPT"
    $DCALL run -d --name ${SC_NUM}-fortytwo -h fortytwo --network=$SC_NET \
        --log-driver json-file --log-opt max-size=5m --log-opt max-file=3 \
        -p ${VNC_PORT}:80 \
        -v "$USER_NOS3_DIR/42:/42" \
        -v "$FORTYTWO_DOCKERFILE_DIR/entrypoint.sh:/entrypoint.sh:ro" \
        -v "$STARTAPP_SCRIPT:/startapp.sh:ro" \
        -w "/42" $FORTYTWO_IMAGE
    
    # Wait a moment for container to start
    sleep 2
    
    # Check if container is running
    if ! $DCALL ps --format "{{.Names}}" | grep -q "^${SC_NUM}-fortytwo$"; then
        echo "ERROR: Container ${SC_NUM}-fortytwo is not running!"
        echo "Container status:"
        $DCALL ps -a --format "{{.Names}}\t{{.Status}}" | grep "${SC_NUM}-fortytwo" || echo "Container not found"
        echo ""
        echo "Container logs:"
        $DCALL logs ${SC_NUM}-fortytwo 2>&1 | tail -50 || echo "Could not retrieve logs"
        echo ""
        echo "Please check the logs above to diagnose the issue."
    else
        echo "  Container ${SC_NUM}-fortytwo is running"
        echo "  VNC web interface available at http://localhost:${VNC_PORT}/vnc.html"
    fi

    echo "$SC_NUM - Flight Software..."
    $DCALL run -dit --name ${SC_NUM}_nos_fsw -h nos-fsw --network=$SC_NET \
        -v "$BASE_DIR:$BASE_DIR" -v "$FSW_DIR:$FSW_DIR" -v "$SCRIPT_DIR:$SCRIPT_DIR" \
        -e USER=$(whoami) -e LD_LIBRARY_PATH=$FSW_DIR:/usr/lib:/usr/local/lib \
        -w $FSW_DIR --sysctl fs.mqueue.msg_max=10000 --ulimit rtprio=99 --cap-add=sys_nice \
        $DBOX bash -c "exec ./core-cpu1 -R PO"

    echo "$SC_NUM - CryptoLib..."
    $DCALL run -d --name ${SC_NUM}-cryptolib --network=$SC_NET \
        --log-driver json-file --log-opt max-size=5m --log-opt max-file=3 \
        --network-alias=cryptolib \
        -v "$BASE_DIR:$BASE_DIR" -w "$BASE_DIR/gsw/build" $DBOX ./support/standalone

    echo "$SC_NUM - Simulators..."
    echo "$SC_NUM - NOS Engine Server..."
    $DCALL run -dit --name ${SC_NUM}-nos-engine-server -h nos-engine-server --network=$SC_NET \
        --log-driver json-file --log-opt max-size=5m --log-opt max-file=3 \
        -v "$SIM_DIR:$SIM_DIR" -w "$SIM_BIN" $DBOX \
        /usr/bin/nos_engine_server_standalone -f $SIM_BIN/nos_engine_server_config.json

    $DCALL run -dit --name ${SC_NUM}-truth42sim --network=$SC_NET --network-alias=truth42sim \
        -h truth42sim --log-driver json-file --log-opt max-size=5m --log-opt max-file=3 \
        -v "$SIM_DIR:$SIM_DIR" -w "$SIM_BIN" $DBOX \
        ./nos3-single-simulator $CFG_FILE truth42sim

    for sim in \
        camsim generic-css-sim generic-eps-sim generic-fss-sim \
        gps generic-imu-sim generic-mag-sim \
        generic-reactionwheel-sim0 generic-reactionwheel-sim1 \
        generic-reactionwheel-sim2 generic-radio-sim sample-sim \
        generic-star-tracker-sim generic-thruster-sim generic-torquer-sim; do

        if [[ "$sim" == "generic-radio-sim" ]]; then
            $DCALL run -d --name ${SC_NUM}-${sim} --network=$SC_NET \
                -h radio-sim --network-alias=radio-sim \
                -v "$SIM_DIR:$SIM_DIR" -w "$SIM_BIN" $DBOX \
                ./nos3-single-simulator $CFG_FILE $sim
        else
            $DCALL run -d --name ${SC_NUM}_${sim} --network=$SC_NET \
                -v "$SIM_DIR:$SIM_DIR" -w "$SIM_BIN" $DBOX \
                ./nos3-single-simulator $CFG_FILE $sim
        fi
    done

    $DNETWORK connect --alias nos-time-driver $SC_NET nos-time-driver

    echo "Connecting ground simulators to spacecraft network..."
    $DNETWORK connect $SC_NET nos-terminal
    $DNETWORK connect $SC_NET nos-udp-terminal
    $DNETWORK connect $SC_NET nos-sim-bridge
done

echo "Docker headless launch script completed!"
