#!/bin/bash
# Runs the HLP ICRA 2020 experiment protocol headless in Octave and prints
# "[demo] RESULT: PASS|FAIL". HLP_COMBINATIONS=1 for a quicker single split.
set -e
cd /opt/hlp
octave-cli --no-gui /opt/hlp/docker/octave/hlp_demo.m
