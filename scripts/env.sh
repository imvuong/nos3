#!/bin/bash
#
# Convenience script for NOS3 development
#

SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )
BASE_DIR=$(cd `dirname $SCRIPT_DIR` && pwd)
FSW_DIR=$BASE_DIR/fsw/build/exe/cpu1
GSW_BIN=$BASE_DIR/gsw/cosmos/build/openc3-cosmos-nos3
GSW_DIR=$BASE_DIR/gsw/cosmos
SIM_DIR=$BASE_DIR/sims/build
SIM_BIN=$SIM_DIR/bin
COMPONENT_DIR=$SCRIPT_DIR/../components

if [ -d $SIM_DIR/bin ]; then
    SIMS=$(ls $SIM_BIN/nos3*simulator) 
fi 

DATE=$(date "+%Y%m%d%H%M")
# Get number of CPUs - works on both Linux and macOS
if command -v nproc >/dev/null 2>&1; then
    NUM_CPUS="$( nproc 2>/dev/null )"
elif [[ "$OSTYPE" == "darwin"* ]]; then
    # macOS: use sysctl
    NUM_CPUS="$( sysctl -n hw.ncpu 2>/dev/null )"
else
    # Linux fallback
    NUM_CPUS="$( sysctl -n hw.ncpu 2>/dev/null )"
fi
# Fallback to 1 if CPU detection fails
if [ -z "$NUM_CPUS" ] || [ "$NUM_CPUS" = "0" ]; then
    NUM_CPUS=1
fi

USERDIR=$BASE_DIR
USER_NOS3_DIR=$USERDIR/workspace
USER_FPRIME_PATH=$USERDIR/.cookiecutter_replay

OPENC3_DIR=$USER_NOS3_DIR/cosmos
OPENC3_PATH=$OPENC3_DIR/openc3.sh

INFLUXDB_DB=ait
INFLUXDB_ADMIN_USER=ait
INFLUXDB_ADMIN_PASSWORD=admin_password

###
### Notes: 
###   Podman and/or Docker on RHEL not yet supported
###
#if [ -f "/etc/redhat-release" ]; then
#    DCALL="docker"
#    DFLAGS="docker run --rm -it -v /etc/passwd:/etc/passwd:ro -v /etc/group:/etc/group:ro -u $(id -u $(stat -c '%U' $SCRIPT_DIR/env.sh)):$(getent group $(stat -c '%G' $SCRIPT_DIR/env.sh) | cut -d: -f3)"
#    DFLAGS_CPUS="$DFLAGS --cpus=$NUM_CPUS"
#    DCREATE="docker create --rm -it"
#    DNETWORK="docker network"
#else
    DCALL="docker"
    # Get file owner and group IDs - works on both Linux and macOS
    if [[ "$OSTYPE" == "darwin"* ]]; then
        # macOS: stat -f gives numeric IDs directly
        USER_ID=$(stat -f '%u' $SCRIPT_DIR/env.sh)
        GROUP_ID=$(stat -f '%g' $SCRIPT_DIR/env.sh)
    else
        # Linux: stat -c gives names, need to convert to IDs
        FILE_OWNER=$(stat -c '%U' $SCRIPT_DIR/env.sh)
        FILE_GROUP=$(stat -c '%G' $SCRIPT_DIR/env.sh)
        USER_ID=$(id -u $FILE_OWNER)
        GROUP_ID=$(getent group $FILE_GROUP | cut -d: -f3)
    fi
    DFLAGS="docker run --rm -it -v /etc/passwd:/etc/passwd:ro -v /etc/group:/etc/group:ro -u $USER_ID:$GROUP_ID"
    DFLAGS_CPUS="$DFLAGS --cpus=$NUM_CPUS"
    DCREATE="docker create --rm -it"
    DNETWORK="docker network"
#fi

DBOX="ivvitc/nos3-64:20250514"

# Debugging
#echo "Script directory = " $SCRIPT_DIR
#echo "Base directory   = " $BASE_DIR
#echo "DFLAGS           = " $DFLAGS
#echo "FSW directory    = " $FSW_DIR
#echo "GSW bin          = " $GSW_BIN
#echo "GSW directory    = " $GSW_DIR
#echo "Sim directory    = " $SIM_BIN
#echo "Sim list         = " $SIMS
#echo "Docker flags     = " $DFLAGS
#echo "Docker create    = " $DCREATE
#echo "Docker network   = " $DNETWORK
#echo "Date             = " $DATE
#echo "Local user .nos3 = " $USER_NOS3_DIR
#echo "OpenC3 directory = " $OPENC3_DIR
#echo "OpenC3 path      = " $OPENC3_PATH
