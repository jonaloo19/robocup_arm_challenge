# RoboCup ARM Challenge - WSL2 Setup (Ubuntu 20.04 + GPU)

This repository is a guide to installing the RoboCup ARM challenge development environment on Windows 11 + WSL2 (Ubuntu 20.04) with NVIDIA GPU access. It includes a one-shot setup script for ROS Noetic and the ARM Gazebo stack with the Universal Robots UR5e model.

This setup is an alternative to the official RoboCup ARM instructions, which rely on VirtualBox or Docker:
- VirtualBox guide: https://drive.google.com/file/d/1rVBmJmEFjujB9l4rMBZvZn50rprETTFg/view
- Docker repo: https://github.com/iocchi/arm_gazebo

This setup aims to avoid the VirtualBox/Docker overhead and provides a repeatable, GPU-accelerated setup that runs directly in WSL2.

## WSL2 Ubuntu 20.04 + NVIDIA GPU setup

Before running the install script, follow the dedicated WSL2 + GPU walkthrough here: [wsl-ubuntu20.04-nvidia README](./wsl-ubuntu20.04-nvidia/README.md). It lives in a separate folder to keep the GPU/driver onboarding isolated and easy to maintain, while this page stays focused on the RoboCup ARM stack installation steps.


## Installation flow

1. Clone this repo (contains the install script):

```bash
git clone https://github.com/jonaloo19/robocup_arm_challenge.git
cd robocup_arm_challenge
```

2. Run the setup script:

```bash
chmod +x arm_setup.sh
./arm_setup.sh
```

The `arm_setup.sh` bootstraps the WSL2 Ubuntu 20.04 environment by installing ROS Noetic and ARM Gazebo dependencies, cloning the required repos, and building the catkin workspace.

- ROS Noetic (desktop-full)
- Gazebo ROS packages and controllers
- MoveIt, robot state publisher, and related ROS tooling
- libfranka + franka_ros
- Universal Robots (UR) stack + UR5e model
- Robotiq gripper stack + patch from arm_gazebo
- ARM Gazebo simulation workspace (catkin)
- Copy the killros.sh to home directory for easy access


## Running the ARM Game environment

1. Run this to launch the UR5 arm model in an empty world
```bash
roslaunch arm_gazebo arm_ur5.launch world:=`rospack find arm_gazebo`/worlds/arm_empty.world  x:=-0.10 y:=0 z:=0.615
```

2. Run this to spawn the objects on the table
```bash
roscd arm_gazebo/scripts  # the actual path is ~/src/arm_gazebo/scripts
python gazebo_objects.py -a ../config/ARM0.txt
```
or other object layout `ARM1.txt`

3. Run this to launch the rviz with camera viewing and TF frame information:

```bash
roscd arm_gazebo/config
rosrun rviz rviz -d robot_camera.rviz
```

4. For convenient, you can execute the bash file that launches all the components in a terminal using tmux:

```bash
cd src/arm_gazebo/bin/
./init_sim.bash
```

The video below showed the ARM Gazebo and RViz running smoothly on WSL (Ubuntu 20.04) with GPU acceleration:

[video1.mp4](./media/video1.mp4)
![video1.gif](./media/video1.gif)


## Driving the ARM

`ur5_arm_test.py` drives the UR5 by publishing `JointTrajectory` commands to `/pos_joint_traj_controller/command`. It cycles through a preset list of joint angles, holding each pose for about 2 seconds while monitoring `/joint_states`. The video below shows the arm stepping through those scripted poses in Gazebo.

You can run the Python script directly from a terminal:
```bash
cd ~/robocup_arm_challenge
python ur5_arm_test.py
```
[video2.mp4](./media/video2.mp4)
![video2.gif](./media/video2.gif)


## Kill ROS

Stops existing ROS/Gazebo processes before relaunching to avoid conflicts like multiple action servers or duplicate topic publishers.

```bash
chmod +x killros.sh
```
Note: One-time setup to make the script executable.

```bash
./killros.sh
```
Note: Terminates running ROS/Gazebo processes.