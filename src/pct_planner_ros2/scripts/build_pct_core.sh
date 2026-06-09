#!/usr/bin/env bash
set -euo pipefail

PCT_ROS2_WS="${PCT_ROS2_WS:-/mnt/nvme/workspace/pct_planner_ros2_ws}"
PCT_PLANNER_ROOT="${PCT_PLANNER_ROOT:-${PCT_ROS2_WS}/PCT_planner}"

cd "${PCT_PLANNER_ROOT}/planner"
./build_thirdparty.sh
./build.sh
