#!/bin/bash
source "$(dirname "$0")/env.sh"
clang "${c_flags[@]}" -c Shared/Hardware.c -o .build/read.o
swiftc "${swift_flags[@]}" -O -import-objc-header Shared/Hardware.h Shared/*.swift Models/*.swift Stores/*.swift Services/Sensors.swift Tests/Sensors/main.swift .build/read.o -framework IOKit -o .build/metrics
.build/metrics
