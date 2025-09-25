#!/bin/bash
# Build delay module and testbench with iverilog
iverilog -o delay-iv.out -y ./builtin_components ./src/Base.v ./tb/cpu_tb.v
