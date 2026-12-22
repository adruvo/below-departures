"""A lighthouse in the colors of its coast. Two airports have one."""

import math

from kit import GRAPHITE, WHITE, Model


def lighthouse(name, low, bands):
    m = Model(name)
    m.tube((0, 0, 0), (0, 0, 0.7), 1.3, low, "cloth", 20, 1.15)
    for step in range(5):
        z = 0.7 + step * 1.15
        m.tube((0, 0, z), (0, 0, z + 1.15), 0.98 - step * 0.08, bands[step % 2], "cloth", 20, 0.9 - step * 0.08)
    m.tube((0, 0, 6.45), (0, 0, 6.6), 0.92, GRAPHITE, "paint", 20)
    for step in range(12):
        angle = math.tau * step / 12
        m.tube((math.cos(angle) * 0.86, math.sin(angle) * 0.86, 6.6), (math.cos(angle) * 0.86, math.sin(angle) * 0.86, 6.98), 0.02, WHITE, "paint", 5)
    m.tube((0, 0, 6.6), (0, 0, 7.4), 0.45, "ffdf9a", "lamp", 14)
    for step in range(6):
        angle = math.tau * step / 6
        m.tube((math.cos(angle) * 0.47, math.sin(angle) * 0.47, 6.6), (math.cos(angle) * 0.47, math.sin(angle) * 0.47, 7.4), 0.03, GRAPHITE, "paint", 6)
    m.tube((0, 0, 7.4), (0, 0, 8.0), 0.68, bands[0], "paint", 16, 0.05)
    return m
