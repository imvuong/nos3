#!/bin/bash -i
#
# Convenience script for NOS3 development
# Use with the Dockerfile in the deployment repository
# https://github.com/nasa-itc/deployment
#

SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )
source $SCRIPT_DIR/env.sh

# NOS3 GPIO
rm -rf /tmp/gpio_fake

# NOS3 Stored HK
rm -rf $BASE_DIR/fsw/build/exe/cpu1/scratch/*

# Docker stop
cd $SCRIPT_DIR; $DFLAG compose down > /dev/null 2>&1
$DCALL ps --filter ancestor="$DBOX" -aq | xargs $DCALL stop > /dev/null 2>&1 &
$DCALL ps --filter=name="sc_*" -aq | xargs $DCALL stop > /dev/null 2>&1 &
$DCALL ps --filter=name="nos_*" -aq | xargs $DCALL stop > /dev/null 2>&1 &
$DCALL ps --filter=name="ait*" -aq | xargs $DCALL stop > /dev/null 2>&1 &
$DCALL ps --filter=name="influxdb*" -aq | xargs $DCALL stop > /dev/null 2>&1 &
$DCALL ps --filter=name="ttc-command*" -aq | xargs $DCALL stop > /dev/null 2>&1 &
$DCALL ps --filter ancestor="ballaerospace/cosmos:4.5.0" -aq | xargs $DCALL stop > /dev/null 2>&1 &
$DCALL ps --filter=name="cosmos-openc3-operator-1" -aq | xargs $DCALL stop > /dev/null 2>&1 &

# OpenC3/COSMOS containers
# Try to stop via docker compose if compose.yaml exists
if [ -f "$OPENC3_DIR/compose.yaml" ]; then
  # Determine docker compose command
  if command -v docker-compose > /dev/null 2>&1; then
    DOCKER_COMPOSE_CMD="docker-compose"
  elif docker compose version > /dev/null 2>&1; then
    DOCKER_COMPOSE_CMD="docker compose"
  else
    DOCKER_COMPOSE_CMD=""
  fi
  
  if [ -n "$DOCKER_COMPOSE_CMD" ]; then
    cd "$OPENC3_DIR" && $DOCKER_COMPOSE_CMD -f compose.yaml down > /dev/null 2>&1 &
  fi
fi

# Also stop individual OpenC3 containers by name as fallback
$DCALL ps --filter=name="cosmos-openc3-cosmos-cmd-tlm-api" -aq | xargs $DCALL stop > /dev/null 2>&1 &
$DCALL ps --filter=name="cosmos-openc3-traefik" -aq | xargs $DCALL stop > /dev/null 2>&1 &
$DCALL ps --filter=name="cosmos-openc3-redis-ephemeral" -aq | xargs $DCALL stop > /dev/null 2>&1 &
$DCALL ps --filter=name="cosmos-openc3-minio" -aq | xargs $DCALL stop > /dev/null 2>&1 &
$DCALL ps --filter=name="cosmos-openc3-redis" -aq | xargs $DCALL stop > /dev/null 2>&1 &

# Intentionally wait to complete
wait 

# Docker cleanup
$DCALL container prune -f > /dev/null 2>&1
$DNETWORK ls --filter=name="nos" | xargs $DNETWORK rm > /dev/null 2>&1
$DNETWORK ls --filter=name="cosmos-openc3-operator-1" | xargs $DNETWORK rm > /dev/null 2>&1
$DNETWORK ls --filter=name="openc3-cosmos-network" | xargs $DNETWORK rm > /dev/null 2>&1

# 42
rm -rf $USER_NOS3_DIR/42/NOS3InOut
rm -rf /tmp/gpio*

# COSMOS
yes | rm $GSW_DIR/Gemfile > /dev/null 2>&1
yes | rm $GSW_DIR/Gemfile.lock > /dev/null 2>&1

exit 0
