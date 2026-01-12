#!/usr/bin/env bash

#Stop on error and catch undefined variables
set -euo pipefail

# Re-exec with bash if invoked via sh or another shell.
if [ -z "${BASH_VERSION:-}" ]; then
  echo "This script must be run with bash." >&2
  exec /usr/bin/env bash "$0" "$@"
fi

WS="${HOME}/ros/catkin_ws"
SRC="${HOME}/src/ros"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"


echo "============================================="
echo " 1/7 Install ROS Noetic from official source     "
echo "============================================="

sudo sh -c 'echo "deb http://packages.ros.org/ros/ubuntu $(lsb_release -sc) main" > /etc/apt/sources.list.d/ros-latest.list'

sudo apt install curl # if you haven't already installed curl
curl -s https://raw.githubusercontent.com/ros/rosdistro/master/ros.asc | sudo apt-key add -

sudo apt update
sudo apt install ros-noetic-desktop-full
sudo apt install ros-noetic-rosbash
echo "source /opt/ros/noetic/setup.bash" >> ~/.bashrc
echo "export DISABLE_ROS1_EOL_WARNINGS=1" >> ~/.bashrc

source ~/.bashrc

echo "============================================="
echo " 2/7 Install base system + ROS deps via apt      "
echo "============================================="

sudo apt-key adv --keyserver 'hkp://keyserver.ubuntu.com:80' \
  --recv-key C1CF6E31E6BADE8868B172B4F42ED6FBAB17C654

sudo apt-get update

sudo apt-get install -y --no-install-recommends \
  build-essential cmake git libpoco-dev libeigen3-dev \
  apt-utils tmux less sudo nano xterm \
  mesa-utils libgl1-mesa-glx \
  ros-noetic-gazebo-ros-pkgs ros-noetic-gazebo-ros-control \
  ros-noetic-moveit ros-noetic-tf-conversions \
  ros-noetic-robot-state-publisher \
  ros-noetic-joint-trajectory-controller ros-noetic-joint-state-controller \
  ros-noetic-gripper-action-controller ros-noetic-position-controllers \
  ros-noetic-gazebo-ros ros-noetic-gazebo-plugins \
  ros-noetic-combined-robot-hw \
  ros-noetic-ros-control \
  ros-noetic-ros-controllers \
  ros-noetic-boost-sml \
  python3-rosdep

if [ ! -e /usr/bin/python ]; then
  sudo ln -s /usr/bin/python3 /usr/bin/python
fi

echo "set -g mouse on" > "${HOME}/.tmux.conf"
touch "${HOME}/.sudo_as_admin_successful"

echo "============================================="
echo " 3/7 ARM + FRANKA + UR + ROBOTIQ SETUP (Noetic)  "
echo "============================================="

mkdir -p "${WS}/src"
source /opt/ros/noetic/setup.bash
cd "${WS}/src"
catkin_init_workspace
cd "${WS}"
catkin_make

echo "" >> "${HOME}/.bashrc"
echo "source ${WS}/devel/setup.bash" >> "${HOME}/.bashrc"
echo "" >> "${HOME}/.bashrc"

/bin/bash -ci "cd ${WS}; catkin_make"

echo "============================================="
echo " 4/7 Build and install libfranka               "
echo "============================================="

mkdir -p "${HOME}/lib/libfrankainstall/"
cd "${HOME}/lib/libfrankainstall/"

if [ ! -d libfranka ]; then
  git clone --branch 0.13.2 --recursive https://github.com/frankaemika/libfranka
fi

cd libfranka
git submodule update
mkdir -p build
cd build
cmake -DCMAKE_BUILD_TYPE=Release ..
cmake --build .

sudo make install

echo "============================================="
echo " 5/7 Fetch robot stacks                        "
echo "============================================="

mkdir -p "${SRC}"

cd "${SRC}"

if [ ! -d franka_ros ]; then
  git clone --recursive https://github.com/frankaemika/franka_ros franka_ros
fi
if [ ! -d panda_moveit_config ]; then
  git clone https://github.com/ros-planning/panda_moveit_config.git panda_moveit_config
fi

cd "${WS}/src"
ln -sfn "${SRC}/franka_ros" .
ln -sfn "${SRC}/panda_moveit_config" .

if [ ! -d "${SRC}/general-message-pkgs" ]; then
  git clone https://github.com/JenniferBuehler/general-message-pkgs.git \
    "${SRC}/general-message-pkgs"
fi
if [ ! -d "${SRC}/gazebo-pkgs" ]; then
  git clone https://github.com/JenniferBuehler/gazebo-pkgs.git \
    "${SRC}/gazebo-pkgs"
fi

cd "${WS}/src"
ln -sfn "${SRC}/general-message-pkgs" .
ln -sfn "${SRC}/gazebo-pkgs" .

cd "${SRC}"
if [ ! -d universal_robot ]; then
  git clone -b noetic-devel https://github.com/ros-industrial/universal_robot.git
fi
if [ ! -d robotiq ]; then
  git clone https://github.com/filesmuggler/robotiq.git
fi

cd "${HOME}/src"
if [ ! -d arm_gazebo ]; then
  git clone https://github.com/iocchi/arm_gazebo.git
fi

cd "${WS}/src"
ln -sfn "${HOME}/src/arm_gazebo" .

PATCH_SRC="${HOME}/src/arm_gazebo/docker/patches/robotiq_85_gripper.transmission.xacro"
PATCH_DST="${SRC}/robotiq/robotiq_description/urdf/robotiq_85_gripper.transmission.xacro"
if [ -f "$PATCH_SRC" ]; then
  cp "$PATCH_SRC" "$PATCH_DST"
else
  echo "Patch not found at ${PATCH_SRC}" >&2
  echo "Skipping robotiq_85_gripper.transmission.xacro patch." >&2
fi

cd "${WS}/src"
ln -sfn "${SRC}/universal_robot" .
ln -sfn "${SRC}/robotiq" .

echo "============================================="
echo " 6/7 Resolve ROS dependencies                  "
echo "============================================="

sudo apt update

cd "${WS}"
rosdep update --include-eol-distros
rosdep install --from-paths src --ignore-src --rosdistro=noetic -y -r

echo "============================================="
echo " 7/7 Build full workspace                      "
echo "============================================="

catkin_make

cp "${SCRIPT_DIR}/killros.sh" "${HOME}/killros.sh"

echo "============================================="
echo " ✅ ARM STACK SETUP COMPLETE"
echo "============================================="
echo ""
echo "➡️  Open a new terminal or run:"
echo "    source ~/.bashrc"
