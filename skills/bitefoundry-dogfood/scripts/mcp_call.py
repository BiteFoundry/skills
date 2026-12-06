#!/usr/bin/env python3
"""Talk to a stdio MCP server the way an agent client would.

  mcp_call.py --cmd "linear mcp" --list
  mcp_call.py --cmd "linear mcp" --describe search_issues
  mcp_call.py --cmd "linear mcp" --call search_issues --args '{"query": "login"}' --out resp.json

--list prints every tool with its arguments (required ones marked *), schema size,
and readOnly/destructive annotation counts; --describe prints one tool's full
description and input schema; --call prints content vs structuredContent sizes,
whether structuredContent is present (and an object), and optionally saves the
full JSON result with --out.

Environment variables belong in front of this script, not inside --cmd:
  HOME=/tmp/x mcp_call.py --cmd "linear mcp" --list
"""
import argparse
import json
import shlex
import shutil
import subprocess
import sys


def arg_summary(tool):
    schema = tool.get("inputSchema") or {}
    required = set(schema.get("required", []))
    parts = []
    for name, spec in (schema.get("properties") or {}).items():
        kind = spec.get("type", "?") if isinstance(spec, dict) else "?"
        parts.append(f"{name}{'*' if name in required else ''}:{kind}")
    return ", ".join(parts)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--cmd", required=True, help='server command, e.g. "linear mcp"')
    parser.add_argument("--list", action="store_true", help="list tools with their arguments")
    parser.add_argument("--describe", help="print one tool's description and input schema")
    parser.add_argument("--call", help="tool name to call")
    parser.add_argument("--args", default="{}", help="tool arguments as JSON")
    parser.add_argument("--out", help="save full raw JSON tools/call result to this file")
    opts = parser.parse_args()

    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    argv = shlex.split(opts.cmd)
    if argv:
        argv[0] = shutil.which(argv[0]) or argv[0]
    proc = subprocess.Popen(
        argv, stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True, encoding="utf-8"
    )
    next_id = 0

    def send(msg):
        proc.stdin.write(json.dumps(msg) + "\n")
        proc.stdin.flush()

    def request(method, params=None):
        nonlocal next_id
        next_id += 1
        send({"jsonrpc": "2.0", "id": next_id, "method": method, "params": params or {}})
        while True:
            line = proc.stdout.readline()
            if not line:
                sys.exit(f"server closed the connection during {method}")
            try:
                msg = json.loads(line)
            except json.JSONDecodeError:
                # Anything but JSON-RPC on stdout breaks MCP clients: report it as a finding.
                print(f"FINDING non-JSON on stdout: {line.rstrip()[:200]}")
                continue
            if msg.get("id") == next_id or (msg.get("id") is None and "error" in msg):
                if "error" in msg:
                    sys.exit(f"{method} failed: {json.dumps(msg['error'], ensure_ascii=False)}")
                return msg["result"]

    try:
        init = request(
            "initialize",
            {
                "protocolVersion": "2025-06-18",
                "capabilities": {},
                "clientInfo": {"name": "dogfood", "version": "0"},
            },
        )
        print("server:", json.dumps(init.get("serverInfo")))
        send({"jsonrpc": "2.0", "method": "notifications/initialized"})

        if opts.list or opts.describe:
            tools = request("tools/list")["tools"]
            if opts.list:
                raw = json.dumps(tools)
                ro = sum(1 for t in tools if (t.get("annotations") or {}).get("readOnlyHint") is True)
                dest = sum(1 for t in tools if (t.get("annotations") or {}).get("destructiveHint") is True)
                print(
                    f"tools: {len(tools)} (readOnly={ro}, write={len(tools) - ro}, destructive={dest})  "
                    f"schema: {len(raw)} chars (~{len(raw) // 4} tokens)"
                )
                for tool in tools:
                    print(f"- {tool['name']}({arg_summary(tool)}): {tool.get('description', '')[:100]}")
            if opts.describe:
                match = [t for t in tools if t["name"] == opts.describe]
                if not match:
                    sys.exit(f"no tool named {opts.describe}")
                print(match[0].get("description", ""))
                print(json.dumps(match[0].get("inputSchema"), indent=2, ensure_ascii=False))

        if opts.call:
            result = request("tools/call", {"name": opts.call, "arguments": json.loads(opts.args)})
            body = json.dumps(result, ensure_ascii=False)
            content_raw = json.dumps(result.get("content"), ensure_ascii=False)
            sc = result.get("structuredContent")
            if sc is None:
                sc_info = "missing"
            else:
                sc_raw = json.dumps(sc, ensure_ascii=False)
                sc_kind = type(sc).__name__
                sc_info = f"{sc_kind}, {len(sc_raw)} chars (~{len(sc_raw) // 4} tokens)"
            print(
                f"response: {len(body)} chars (~{len(body) // 4} tokens)  "
                f"content: {len(content_raw)} chars  structuredContent: {sc_info}  "
                f"isError: {bool(result.get('isError'))}"
            )
            if opts.out:
                with open(opts.out, "w", encoding="utf-8") as fh:
                    fh.write(body)
                print(f"saved: {opts.out}")
            print(body[:4000])
    finally:
        proc.terminate()


if __name__ == "__main__":
    main()
