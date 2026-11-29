"""Offline CLI command construction tests. No Bridge or gameplay required."""
from __future__ import annotations

import importlib.util
from pathlib import Path
import unittest

SOURCE = Path(__file__).resolve().parents[1] / "tools" / "kiraui_bridge_cli.py"
SPEC = importlib.util.spec_from_file_location("kiraui_bridge_cli", SOURCE)
assert SPEC and SPEC.loader
MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)


class BridgeCLITests(unittest.TestCase):
    def test_readonly_commands(self):
        for argv, expected in [
            (["windows"], {"action":"windows"}),
            (["list","--window","KiraUI"], {"action":"list","window":"KiraUI"}),
            (["get","--window","KiraUI","--id","MobFarm"],
             {"action":"get","window":"KiraUI","id":"MobFarm"}),
            (["invoke","--window","KiraUI","--id","Reload"],
             {"action":"invoke","window":"KiraUI","id":"Reload"}),
        ]:
            args = MODULE.make_parser().parse_args(argv)
            self.assertEqual(MODULE.build_command(args), expected)

    def test_basic_set(self):
        args = MODULE.make_parser().parse_args([
            "set", "--window", "SailorPieceKiraUI", "--id", "MobFarm", "--value", "true"
        ])
        cmd = MODULE.build_command(args)
        self.assertEqual(cmd, {
            "action": "set", "window": "SailorPieceKiraUI", "id": "MobFarm", "value": True,
        })
        lua = MODULE.build_lua(cmd)
        self.assertIn("HttpService:JSONDecode", lua)
        self.assertIn('"value":true', lua)

    def test_multiselect_dict_and_quoting(self):
        args = MODULE.make_parser().parse_args([
            "set", "--window", "KiraUI", "--id", "Targets",
            "--value", '{"FrostRogue":true,"SnowBoss":false}',
        ])
        cmd = MODULE.build_command(args)
        self.assertTrue(cmd["value"]["FrostRogue"])
        self.assertFalse(cmd["value"]["SnowBoss"])
        sample = '{"name":"]] = ]=] --" }'
        lua = MODULE.lua_long_literal(sample)
        self.assertTrue(lua.startswith("[==["))
        self.assertTrue(lua.endswith("]==]"))

    def test_reject_malformed(self):
        args = MODULE.make_parser().parse_args([
            "set", "--window", "KiraUI", "--id", "MobFarm", "--value", "yes",
        ])
        with self.assertRaises(ValueError):
            MODULE.build_command(args)
        args = MODULE.make_parser().parse_args([
            "toggle", "--window", "KiraUI", "--id", "MobFarm", "--value", "5",
        ])
        with self.assertRaises(ValueError):
            MODULE.build_command(args)

    def test_parse_result(self):
        output = '{"returns":{"values":{"1":"{\\"ok\\":true,\\"result\\":{\\"value\\":false}}"}}}'
        self.assertFalse(MODULE.parse_result(output)["result"]["value"])


if __name__ == "__main__":
    unittest.main()
