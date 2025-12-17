#!/bin/bash

# Script to create a new 1C:Enterprise infobase

if [ -z "$1" ]; then
    echo "Usage: $0 <infobase-name>"
    echo "Example: $0 mybase"
    exit 1
fi

INFOBASE_NAME=$1
INFOBASE_PATH="/var/1cv8/${INFOBASE_NAME}"

echo "Creating infobase: ${INFOBASE_NAME}"
echo "Path: ${INFOBASE_PATH}"
echo ""

# Check if using Docker
if docker ps | grep -q "1c-enterprise-server"; then
    echo "Creating infobase in Docker container..."
    docker exec -it 1c-enterprise-server bash -c "
        mkdir -p ${INFOBASE_PATH} && \
        /opt/1cv8/x86_64/*/1cv8 CREATEINFOBASE File='${INFOBASE_PATH}' \
        /DBFormat=2017 \
        /UseTemplate=1
    "
else
    echo "Creating infobase on local system..."
    sudo mkdir -p ${INFOBASE_PATH}
    sudo /opt/1cv8/x86_64/*/1cv8 CREATEINFOBASE File="${INFOBASE_PATH}" \
        /DBFormat=2017 \
        /UseTemplate=1
fi

if [ $? -eq 0 ]; then
    echo ""
    echo "Infobase created successfully!"
    echo "You can now connect to it using 1C:Enterprise client"
    echo "File path: ${INFOBASE_PATH}"
else
    echo ""
    echo "Error creating infobase. Please check the logs."
    exit 1
fi
