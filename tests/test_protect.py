"""Spec des algorithmes de nuance-protect.

Doit rester aligné avec nuance-protect/shared/common.lua.
"""

from __future__ import annotations

import math
import unittest


FNV_OFFSET = 2166136261
FNV_PRIME = 16777619


def fnv1a32(data: str) -> int:
    h = FNV_OFFSET
    for b in data.encode("utf-8"):
        h ^= b
        h = (h * FNV_PRIME) & 0xFFFFFFFF
    return h


def fingerprint(parts: list[str]) -> str:
    joined = "|".join(parts)
    a = fnv1a32(joined)
    b = fnv1a32(joined + "|nuance-protect")
    return f"{a:08x}{b:08x}"


def normalize_identifier(value: str | None) -> str | None:
    if not isinstance(value, str):
        return None
    trimmed = value.strip().lower()
    return trimmed or None


def normalize_list(values: list[str] | None) -> list[str]:
    out: list[str] = []
    seen: set[str] = set()
    for item in values or []:
        n = normalize_identifier(item)
        if n and n not in seen:
            seen.add(n)
            out.append(n)
    return out


def identifier_overlap(left, right):
    s = set(normalize_list(left))
    for item in normalize_list(right):
        if item in s:
            return True, item
    return False, None


def hit_window(timestamps, now_ms, window_ms, max_hits):
    cutoff = now_ms - window_ms
    kept = [ts for ts in timestamps if ts > cutoff]
    if len(kept) >= max_hits:
        return False, kept, len(kept)
    kept.append(now_ms)
    return True, kept, len(kept)


def distance3(a, b) -> float:
    return math.sqrt((a["x"] - b["x"]) ** 2 + (a["y"] - b["y"]) ** 2 + (a["z"] - b["z"]) ** 2)


def validate_move(prev, curr, dt_ms, rules):
    if not prev or not curr:
        return True, "warmup"
    if not dt_ms or dt_ms <= 0 or dt_ms > rules.get("maxSampleMs", 5000):
        return True, "warmup"
    if prev.get("bucket") != curr.get("bucket"):
        return True, "bucket"
    if curr.get("justSpawned") or prev.get("justSpawned"):
        return True, "spawn"

    dist = distance3(prev, curr)
    speed = dist / (dt_ms / 1000.0)
    max_speed = rules["onFoot"]
    if curr.get("inVeh"):
        max_speed = rules["inVehicle"]
        if curr.get("vehClass") in (15, 16):
            max_speed = rules["inAir"]
    elif curr.get("falling"):
        max_speed = max(max_speed, rules.get("falling", max_speed))

    grace = rules.get("graceMultiplier", 1.35)
    if dist >= rules.get("maxTeleport", 80.0) and speed > max_speed * grace:
        return False, "teleport"
    if speed > max_speed * grace:
        return False, "speed"
    return True, None


def explosion_denied(ev, cfg):
    if ev.get("isInvisible") and ev.get("damageScale", 0) >= cfg.get("invisibleDamageBan", 1.0):
        return True, "invisible_nuke"
    if cfg.get("blockedTypes", {}).get(ev.get("type")):
        return True, "blocked_type"
    if ev.get("damageScale", 0) > cfg.get("maxDamageScale", 2.0):
        return True, "damage_scale"
    return False, None


def next_strike_action(count, policy):
    if policy.get("ban") and count >= policy["ban"]:
        return "ban"
    if policy.get("kick") and count >= policy["kick"]:
        return "kick"
    if policy.get("warn") and count >= policy["warn"]:
        return "warn"
    return "log"


def ban_is_active(ban, now):
    if not ban or ban.get("active") is False:
        return False
    expires = ban.get("expiresAt")
    if expires in (None, 0):
        return True
    return now < expires


def player_matches_ban(ban, identifiers, tokens, now):
    if not ban_is_active(ban, now):
        return False, None
    hit, which = identifier_overlap(ban.get("identifiers") or [], identifiers or [])
    if hit:
        return True, which
    return identifier_overlap(ban.get("tokens") or [], tokens or [])


class FingerprintTests(unittest.TestCase):
    def test_stable_and_unique(self):
        a = fingerprint(["cfxk_aaa", "Nuance RP", "secret"])
        b = fingerprint(["cfxk_aaa", "Nuance RP", "secret"])
        c = fingerprint(["cfxk_bbb", "Nuance RP", "secret"])
        self.assertEqual(a, b)
        self.assertEqual(len(a), 16)
        self.assertNotEqual(a, c)

    def test_secret_changes_bind(self):
        left = fingerprint(["cfxk_aaa", "Nuance", "one"])
        right = fingerprint(["cfxk_aaa", "Nuance", "two"])
        self.assertNotEqual(left, right)


class RateLimitTests(unittest.TestCase):
    def test_allows_under_threshold(self):
        bucket = []
        for i in range(5):
            ok, bucket, count = hit_window(bucket, 1000 + i * 10, 1000, 5)
            self.assertTrue(ok)
            self.assertEqual(count, i + 1)

    def test_blocks_over_threshold(self):
        bucket = []
        for i in range(5):
            ok, bucket, _ = hit_window(bucket, 1000 + i, 1000, 5)
            self.assertTrue(ok)
        ok, bucket, count = hit_window(bucket, 1006, 1000, 5)
        self.assertFalse(ok)
        self.assertEqual(count, 5)

    def test_window_expires(self):
        ok, bucket, _ = hit_window([1000, 1100, 1200], 2300, 1000, 3)
        self.assertTrue(ok)
        self.assertEqual(bucket, [2300])


class IdentifierTests(unittest.TestCase):
    def test_overlap_is_case_insensitive(self):
        hit, which = identifier_overlap(
            ["License:AbC", "steam:110000"],
            ["license:abc"],
        )
        self.assertTrue(hit)
        self.assertEqual(which, "license:abc")

    def test_no_overlap(self):
        hit, _ = identifier_overlap(["license:1"], ["license:2"])
        self.assertFalse(hit)


class MovementTests(unittest.TestCase):
    rules = {
        "onFoot": 12.0,
        "inVehicle": 90.0,
        "inAir": 160.0,
        "falling": 80.0,
        "maxTeleport": 80.0,
        "graceMultiplier": 1.35,
        "maxSampleMs": 5000,
    }

    def test_normal_walk(self):
        prev = {"x": 0, "y": 0, "z": 0, "bucket": 0, "inVeh": False}
        curr = {"x": 6, "y": 0, "z": 0, "bucket": 0, "inVeh": False}
        ok, reason = validate_move(prev, curr, 1000, self.rules)
        self.assertTrue(ok)
        self.assertIsNone(reason)

    def test_speedhack_on_foot(self):
        prev = {"x": 0, "y": 0, "z": 0, "bucket": 0, "inVeh": False}
        curr = {"x": 80, "y": 0, "z": 0, "bucket": 0, "inVeh": False}
        ok, reason = validate_move(prev, curr, 1000, self.rules)
        self.assertFalse(ok)
        self.assertEqual(reason, "teleport")

    def test_bucket_change_is_ignored(self):
        prev = {"x": 0, "y": 0, "z": 0, "bucket": 0, "inVeh": False}
        curr = {"x": 4000, "y": 0, "z": 0, "bucket": 2, "inVeh": False}
        ok, reason = validate_move(prev, curr, 200, self.rules)
        self.assertTrue(ok)
        self.assertEqual(reason, "bucket")

    def test_plane_speed_allowed(self):
        prev = {"x": 0, "y": 0, "z": 200, "bucket": 0, "inVeh": True, "vehClass": 16}
        curr = {"x": 140, "y": 0, "z": 200, "bucket": 0, "inVeh": True, "vehClass": 16}
        ok, reason = validate_move(prev, curr, 1000, self.rules)
        self.assertTrue(ok)
        self.assertIsNone(reason)


class ExplosionTests(unittest.TestCase):
    cfg = {
        "invisibleDamageBan": 1.0,
        "maxDamageScale": 2.0,
        "blockedTypes": {4: True, 29: True},
    }

    def test_invisible_nuke(self):
        denied, reason = explosion_denied(
            {"type": 1, "damageScale": 10, "isInvisible": True},
            self.cfg,
        )
        self.assertTrue(denied)
        self.assertEqual(reason, "invisible_nuke")

    def test_blocked_type(self):
        denied, reason = explosion_denied(
            {"type": 29, "damageScale": 0.5, "isInvisible": False},
            self.cfg,
        )
        self.assertTrue(denied)
        self.assertEqual(reason, "blocked_type")

    def test_legit_explosion(self):
        denied, _ = explosion_denied(
            {"type": 2, "damageScale": 1.0, "isInvisible": False},
            self.cfg,
        )
        self.assertFalse(denied)


class StrikeAndBanTests(unittest.TestCase):
    def test_escalation(self):
        policy = {"warn": 2, "kick": 4, "ban": 6}
        self.assertEqual(next_strike_action(1, policy), "log")
        self.assertEqual(next_strike_action(2, policy), "warn")
        self.assertEqual(next_strike_action(4, policy), "kick")
        self.assertEqual(next_strike_action(6, policy), "ban")

    def test_permanent_and_expired_ban(self):
        self.assertTrue(ban_is_active({"active": True, "expiresAt": 0}, 100))
        self.assertFalse(ban_is_active({"active": True, "expiresAt": 50}, 100))
        self.assertFalse(ban_is_active({"active": False, "expiresAt": 0}, 100))

    def test_token_ban_match(self):
        ban = {
            "active": True,
            "expiresAt": 0,
            "identifiers": ["license:abc"],
            "tokens": ["3:deadbeef"],
        }
        hit, which = player_matches_ban(ban, ["steam:1"], ["3:DEADBEEF"], 10)
        self.assertTrue(hit)
        self.assertEqual(which, "3:deadbeef")


if __name__ == "__main__":
    unittest.main()
