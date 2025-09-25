#!/bin/bash
# Run simulation with an optional INPUT_FILE argument
# Usage: ./run.sh INPUT_FILE=txt.txt

if [ "$#" -ne 1 ]; then
    echo "Usage: $0 INPUT_FILE=filename"
    exit 1
fi

vvp delay-iv.out +$1
