#!/bin/bash
export MSYS2_ARG_CONV_EXCL="*"
export PATH="$PATH:/c/Users/User/AppData/Local/Android/Sdk/platform-tools"
adb exec-out screencap -p > "/c/Users/User/AppData/Local/Temp/$1"
ls -la "/c/Users/User/AppData/Local/Temp/$1"
