"""Run in the original MPFB source directory with NumPy.
Save the result as .tools/mh/fingers.bin and run --headless --script release/bake_grips.gd.
"""
import json
import numpy as np


vertices = []
groups = {}
with open("base.obj") as obj:
    for line in obj:
        fields = line.split()
        if not fields:
            continue
        if fields[0] == "v":
            vertices.append([float(x) for x in fields[1:]])
        elif fields[0] == "g":
            group = groups.setdefault(fields[1], [])
        elif fields[0] == "f":
            group.append([int(x.split("/")[0]) - 1 for x in fields[1:]])


def idx(group):
    return np.unique(groups[group])


p = np.array(vertices)
target_delta = np.loadtxt("caucasian-male-young.target.gz")
p[target_delta[:, 0].astype(int)] += target_delta[:, 1:]
with open("weights.game_engine.json") as source:
    joints = json.load(source)["weights"]


def unit(a):
    return a / np.linalg.norm(a)


def frame(direction, up):
    z = -unit(direction)
    x = unit(np.cross(up, z))
    return np.array([x, np.cross(z, x), z])


# Recreate the wrist cut and subdivision order of the original CC0 glove.
wrist = p[idx("joint-r-hand")].mean(0)
roots = np.array([p[idx(f"joint-r-finger-{i}-1")].mean(0) for i in range(2, 6)])
source = frame(roots.mean(0) - wrist, roots[0] - roots[-1])
target = frame([-.015, .014, -.16], [0, 1, 0])
palm = (p - wrist) @ source.T @ target * .164 + [.069, -.014, .122]
keep = (p[:, 0] < -4.1) & (p[:, 2] > 1.65) & (p[:, 1] < 3.3) & (palm[:, 2] < .176)
faces = np.array(groups["body"])
ids, quads = np.unique(faces[keep[faces].all(1)], return_inverse=True)
quads = quads.reshape(-1, 4)
weights = np.zeros((len(p), 6))
for i, digit in enumerate(("thumb", "index", "middle", "ring", "pinky")):
    for joint in range(1, 4):
        for vertex, amount in joints[f"{digit}_0{joint}_r"]:
            weights[vertex, i] += amount
            weights[vertex, 5] += amount * (joint - 1) * .5
weights = weights[ids]
pairs = np.stack([quads, np.roll(quads, -1, axis=1)], axis=2).reshape(-1, 2)
edges = np.unique(np.sort(pairs, axis=1), axis=0)
weights = np.r_[weights, weights[edges].mean(1), weights[quads].mean(1)]
weights.clip(0, 1).astype("<f4").tofile("fingers.bin")
