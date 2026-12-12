# ContainerROS2

A ROS 2 Jazzy development image (Ubuntu 24.04) to build project images on.
It holds ROS and the tools every project shares, and nothing simulator-specific:
Gazebo, Unity endpoints and the like belong in the project image built on top.

## Contents

| Group | Packages |
|---|---|
| ROS | `ros-jazzy-desktop` (rclcpp, rclpy, RViz2, rqt, tf2, demos) |
| Middleware | Fast DDS (default), Cyclone DDS (`RMW_IMPLEMENTATION=rmw_cyclonedds_cpp`) |
| Recording | rosbag2 with MCAP storage |
| Visualization | `foxglove_bridge`, `foxglove_msgs` |
| Robot model | `xacro`, `robot_state_publisher`, `joint_state_publisher(_gui)` |
| Tools | colcon, rosdep, vcstool, build-essential, cmake, gdb, git, pip |

`ros-jazzy-desktop` is used instead of `desktop-full`, because in Jazzy
`desktop-full` includes `ros_gz` and Gazebo. Three `ros-jazzy-gz-*-vendor`
packages (cmake, math, utils) are still present: RViz2's default plugins depend
on gz-math. They are libraries, not the simulator.

The user is `ros` (uid/gid 1000, passwordless sudo), so files written to bind
mounts belong to a host user with uid 1000.

## Build

```bash
docker compose build
```

This tags the image `containerros2:jazzy`. Project images pick up a new base
only when they are rebuilt.

## Run

```bash
docker compose run --rm ros
```

The service uses host networking and the host IPC namespace, the NVIDIA GPU
through CDI (`nvidia.com/gpu=all`) with PRIME render offload, and the X11
socket for RViz2 and rqt.

Every shell sources `/opt/ros/jazzy/setup.bash`, and also
`$ROS_WS/install/setup.bash` when it exists (`ROS_WS` defaults to
`/home/ros/ws`).

Foxglove runs on the host and connects to `ws://localhost:8765` once
`ros2 launch foxglove_bridge foxglove_bridge_launch.xml` runs in the container.
foxglove_bridge 3.x only accepts the `foxglove.sdk.v1` subprotocol, so the
Foxglove app has to be a current release; clients that only speak
`foxglove.websocket.v1` are refused with 400.

## Using it in a project

Dockerfile:

```dockerfile
FROM containerros2:jazzy
USER root
RUN apt-get update && apt-get install -y --no-install-recommends <project packages> \
    && rm -rf /var/lib/apt/lists/*
USER ros
```

compose.yaml, reusing the runtime settings above:

```yaml
services:
  dev:
    extends:
      file: ../ContainerROS2/compose.yaml
      service: ros
    image: myproject:dev
    build:
      context: .
    environment:
      ROS_DOMAIN_ID: 42
      ROS_WS: /home/ros/myproject_ws
    volumes:
      - ./myproject_ws:/home/ros/myproject_ws
```

Give each project its own `ROS_DOMAIN_ID`: all containers share the host
network, so two projects on the same domain see each other's topics.

Discovery is limited to this machine (`ROS_AUTOMATIC_DISCOVERY_RANGE=LOCALHOST`).
A project that talks to a robot over the network sets it to `SUBNET`.
