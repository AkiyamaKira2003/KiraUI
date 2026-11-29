"""CLI control adapter for an existing Kira Debug Bridge Lua session.

Examples:
  python tools/kiraui_bridge_cli.py windows
  python tools/kiraui_bridge_cli.py list --window SailorPieceKiraUI
  python tools/kiraui_bridge_cli.py get --window SailorPieceKiraUI --id MobFarm
  python tools/kiraui_bridge_cli.py set --window SailorPieceKiraUI --id MobFarm --value true
  python tools/kiraui_bridge_cli.py toggle --window SailorPieceKiraUI --id MobFarm
  python tools/kiraui_bridge_cli.py invoke --window SailorPieceKiraUI --id DestroyScript

This script does not start Roblox, install an executor, or open a network port.
"""
from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
import subprocess
import sys


DEFAULT_BRIDGE = os.environ.get(
    "KIRA_DEBUG_BRIDGE",
    r"C:\Projects\kira-debug-bridge\kira-debug.cmd",
)


def lua_long_literal(value: str) -> str:
    """Quote untrusted JSON data as a Lua long bracket literal."""
    eq = ""
    while f"]{eq}]" in value:
        eq += "="
    return f"[{eq}[{value}]{eq}]"


def build_command(args: argparse.Namespace) -> dict:
    action = args.action
    cmd = {"action": action}
    value_arg = getattr(args, "value", None)
    if action != "windows":
        if not args.window:
            raise ValueError("--window required")
        cmd["window"] = args.window
    if action in ("get", "set", "toggle", "invoke"):
        if not args.id:
            raise ValueError("--id required")
        cmd["id"] = args.id
    if action == "set":
        if value_arg is None:
            raise ValueError("--value required (valid JSON)")
        cmd["value"] = json.loads(value_arg)
    elif action == "toggle" and value_arg is not None:
        cmd["value"] = json.loads(value_arg)
        if type(cmd["value"]) is not bool:
            raise ValueError("toggle --value must be true or false")
    elif action not in ("set", "toggle") and value_arg is not None:
        raise ValueError("--value only applies to set/toggle")
    return cmd


def build_lua(command: dict) -> str:
    payload = json.dumps(command, ensure_ascii=False, separators=(",", ":"))
    return (
        "local HttpService=game:GetService('HttpService');"
        "local env=(getgenv and getgenv()) or _G;"
        "local api=env.KiraUIBridge;"
        "if not api then return HttpService:JSONEncode({ok=false,error='KiraUIBridge not connected'}) end;"
        f"local cmd=HttpService:JSONDecode({lua_long_literal(payload)});"
        "local ok,result=api:Execute(cmd);"
        "return HttpService:JSONEncode({ok=ok,result=result})"
    )


def parse_result(output: str) -> dict:
    outer = json.loads(output)
    values = outer.get("returns", {}).get("values", {})
    encoded = values.get("1")
    if not isinstance(encoded, str):
        raise ValueError("Bridge returned no structured result")
    result = json.loads(encoded)
    if not isinstance(result, dict) or type(result.get("ok")) is not bool:
        raise ValueError("Unexpected KiraUIBridge response shape")
    return result


def make_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--bridge", default=DEFAULT_BRIDGE, help="Existing kira-debug.cmd path")
    parser.add_argument("--timeout", type=int, default=15)
    sub = parser.add_subparsers(dest="action", required=True)
    for name in ("windows", "list", "get", "set", "toggle", "invoke"):
        p = sub.add_parser(name)
        if name != "windows":
            p.add_argument("--window", required=True)
        if name in ("get", "set", "toggle", "invoke"):
            p.add_argument("--id", required=True)
        if name in ("set", "toggle"):
            p.add_argument("--value", help="JSON value: true, 7, quoted string, array, or boolean map")
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = make_parser()
    args = parser.parse_args(argv)
    if args.timeout < 1 or args.timeout > 60:
        parser.error("--timeout must be between 1 and 60")
    try:
        command = build_command(args)
    except (ValueError, json.JSONDecodeError) as error:
        parser.error(str(error))
    bridge = Path(args.bridge)
    if not bridge.is_file():
        parser.error(f"Bridge is not installed at {bridge}")
    process = subprocess.run(
        [str(bridge), "eval", build_lua(command), "--timeout", str(args.timeout)],
        capture_output=True, text=True, encoding="utf-8", errors="replace",
        timeout=args.timeout + 8, check=False,
    )
    if process.returncode != 0:
        print(process.stderr or process.stdout, file=sys.stderr)
        return 2
    try:
        result = parse_result(process.stdout)
    except (ValueError, json.JSONDecodeError) as error:
        print(f"Invalid Bridge result: {error}", file=sys.stderr)
        return 2
    print(json.dumps(result, indent=2, ensure_ascii=False))
    return 0 if result["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
