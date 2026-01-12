#!/usr/bin/python
#
# Send joint values to UR5 using messages
#

from std_msgs.msg import Header
from trajectory_msgs.msg import JointTrajectory
from trajectory_msgs.msg import JointTrajectoryPoint
from sensor_msgs.msg import JointState

import rospy

# Joint names for UR5
joint_names = ['shoulder_pan_joint', 'shoulder_lift_joint',
                'elbow_joint', 'wrist_1_joint', 'wrist_2_joint',
                'wrist_3_joint']
TOPIC_joint_control = '/pos_joint_traj_controller/command'
TOPIC_joint_state = '/joint_states'

target_sequences = [
    [0, 0, 0.754, -0.754, 0, -0.754],
    [0.5, -0.5, 0.6, -1.2, 0.4, 0.0],
    [-1.0, -0.8, 1.2, -1.0, 1.57, 0.0],
    [1.2, -1.0, 1.0, -1.5, -0.5, 0.8],
    [0.3, -0.6, 0.9, -1.1, 0.2, -0.3],
    [-0.7, -0.3, 0.5, -1.3, 1.2, 0.4],
    [1.0, -1.2, 1.3, -0.8, 0.6, -0.6],
    [-1.2, -1.0, 0.8, -1.6, 0.3, 1.0],
    [0.8, -0.4, 0.7, -1.0, -0.2, -1.2],
    [0, 0, 0, 0, 0, 0],
]

current_joints = {}


def joint_state_cb(data):
    global current_joints
    for n,p in zip(data.name,data.position):
        current_joints[n] = p

def diff(current,target):
    d = [0,0,0,0,0,0]
    for i,n in enumerate(joint_names):
        d[i] = abs(current[n]-target[i])
    return max(d)

def main():

    rospy.init_node('send_joints')
    pub = rospy.Publisher(TOPIC_joint_control, JointTrajectory, queue_size=1)
    sub = rospy.Subscriber(TOPIC_joint_state, JointState, joint_state_cb)

    # Create the topic message
    traj = JointTrajectory()
    traj.header = Header()
    traj.joint_names = joint_names

    rate = rospy.Rate(10)

    t0 = rospy.Time.now()
    while t0.secs==0 and t0.nsecs==0:
        rate.sleep()
        t0 = rospy.Time.now()

    while not rospy.is_shutdown():
        for target_joints in target_sequences:
            start_time = rospy.Time.now()
            while not rospy.is_shutdown() and (rospy.Time.now() - start_time).to_sec() < 2.0:
                t1 = rospy.Time.now()
                traj.header.stamp = t1
                pts = JointTrajectoryPoint()
                pts.positions = target_joints
                pts.time_from_start = rospy.Duration(1.0)

                # Set the points to the trajectory
                traj.points = []
                traj.points.append(pts)

                # Publish the message
                pub.publish(traj)

                rate.sleep()


if __name__ == '__main__':
    try:
        main()
    except rospy.ROSInterruptException:
        print ("Program interrupted before completion")
