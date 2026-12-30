#!/bin/bash
source "$(dirname "$0")/env.sh"
swiftc "${swift_flags[@]}" Shared/*.swift Helper/Controller.swift Helper/Preferences.swift Models/*.swift Stores/*.swift Tests/*.swift -o .build/tests
.build/tests
