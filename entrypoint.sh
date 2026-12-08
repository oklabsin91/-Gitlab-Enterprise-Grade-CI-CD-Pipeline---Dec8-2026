#!/bin/bash
echo "I am inside container using entrypont.sh"

exec apache2ctl -D FOREGROUND
