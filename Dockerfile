FROM ros:jazzy-ros-base

# desktop, not desktop-full: in Jazzy desktop-full pulls in ros_gz and Gazebo.
RUN apt-get update && apt-get install -y --no-install-recommends \
        ros-jazzy-desktop \
        ros-jazzy-rmw-cyclonedds-cpp \
        ros-jazzy-foxglove-bridge \
        ros-jazzy-foxglove-msgs \
        ros-jazzy-xacro \
        ros-jazzy-robot-state-publisher \
        ros-jazzy-joint-state-publisher \
        ros-jazzy-joint-state-publisher-gui \
        python3-pip \
        gdb \
        bash-completion \
    && rm -rf /var/lib/apt/lists/*

# The Ubuntu 24.04 image already has uid 1000 as "ubuntu"; rename it so files
# written to bind mounts belong to the host user.
RUN usermod -l ros -d /home/ros -m ubuntu \
    && groupmod -n ros ubuntu \
    && echo 'ros ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/ros \
    && chmod 0440 /etc/sudoers.d/ros

COPY ros_env.sh /etc/ros_env.sh
COPY entrypoint.sh /entrypoint.sh
RUN echo 'source /etc/ros_env.sh' >> /etc/bash.bashrc

USER ros
WORKDIR /home/ros
ENV ROS_WS=/home/ros/ws
# The marker file stops Ubuntu's bash.bashrc from printing the sudo hint.
RUN rosdep update --rosdistro jazzy \
    && touch /home/ros/.sudo_as_admin_successful

ENTRYPOINT ["/entrypoint.sh"]
CMD ["bash"]
