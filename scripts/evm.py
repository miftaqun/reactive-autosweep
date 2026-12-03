#!/usr/bin/env python3
"""Minimal EVM driver: raw JSON-RPC over curl + eth_account signing.

Usage:
  evm.py balance <rpc> <address>
  evm.py send    <rpc> <to> <value_wei> [data_hex] [gas_limit]
  evm.py deploy  <rpc> <bytecode_file> [ctor_args_hex] [value_wei]
  evm.py call    <rpc> <to> <data_hex>
  evm.py receipt <rpc> <txhash>
  evm.py wait    <rpc> <txhash> [timeout_sec]

The signing key is read from ~/workspace/nilly/burner-evm.json and never printed.
"""
import json
import subprocess
import sys
import time

from eth_account import Account
from eth_utils import to_checksum_address

KEY_FILE = "/home/hatch/workspace/nilly/burner-evm.json"

with open(KEY_FILE) as f:
    _wallet = json.load(f)
PRIVATE_KEY = _wallet["private_key"]
ADDRESS = to_checksum_address(_wallet["address"])
ACCOUNT = Account.from_key(PRIVATE_KEY)


def rpc(url, method, params, timeout=60):
    payload = json.dumps({"jsonrpc": "2.0", "id": 1, "method": method, "params": params})
    out = subprocess.run(
        ["curl", "-sS", "-m", str(timeout), "-X", "POST", url,
         "-H", "Content-Type: application/json", "-d", payload],
        capture_output=True, text=True)
    if out.returncode != 0:
        raise RuntimeError(f"curl failed: {out.stderr.strip()}")
    resp = json.loads(out.stdout)
    if "error" in resp:
        raise RuntimeError(f"RPC error {method}: {resp['error']}")
    return resp["result"]


def chain_id(url):
    return int(rpc(url, "eth_chainId", []), 16)


def gas_price(url):
    return int(rpc(url, "eth_gasPrice", []), 16)


def nonce(url, addr=ADDRESS):
    return int(rpc(url, "eth_getTransactionCount", [addr, "pending"]), 16)


def balance(url, addr=ADDRESS):
    return int(rpc(url, "eth_getBalance", [addr, "latest"]), 16)


def estimate_gas(url, tx):
    try:
        return int(rpc(url, "eth_estimateGas", [tx]), 16)
    except Exception:
        return None


def send_tx(url, to=None, data=b"", value=0, gas_limit=None):
    cid = chain_id(url)
    gp = gas_price(url)
    n = nonce(url)
    tx_for_est = {"from": ADDRESS, "value": hex(value), "data": "0x" + data.hex()}
    if to is not None:
        tx_for_est["to"] = to_checksum_address(to)
    if gas_limit is None:
        est = estimate_gas(url, tx_for_est)
        gas_limit = int(est * 13 // 10) if est else 3_000_000
    tx = {
        "chainId": cid,
        "nonce": n,
        "maxPriorityFeePerGas": gp,
        "maxFeePerGas": gp * 2 + 1_000_000_000,
        "gas": gas_limit,
        "value": value,
        "data": data,
    }
    if to is not None:
        tx["to"] = to_checksum_address(to)
    signed = ACCOUNT.sign_transaction(tx)
    raw = "0x" + signed.raw_transaction.hex()
    txhash = rpc(url, "eth_sendRawTransaction", [raw])
    return txhash


def wait_receipt(url, txhash, timeout=180):
    deadline = time.time() + timeout
    while time.time() < deadline:
        try:
            r = rpc(url, "eth_getTransactionReceipt", [txhash])
        except Exception:
            r = None
        if r:
            return r
        time.sleep(3)
    raise TimeoutError(f"no receipt for {txhash} within {timeout}s")


def call(url, to, data_hex):
    return rpc(url, "eth_call", [{"to": to_checksum_address(to), "data": data_hex}, "latest"])


def main():
    cmd = sys.argv[1]
    if cmd == "balance":
        print(balance(sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else ADDRESS))
    elif cmd == "send":
        url, to = sys.argv[2], sys.argv[3]
        value = int(sys.argv[4])
        data = bytes.fromhex(sys.argv[5][2:]) if len(sys.argv) > 5 and sys.argv[5] not in ("-", "") else b""
        gas = int(sys.argv[6]) if len(sys.argv) > 6 else None
        h = send_tx(url, to=to, data=data, value=value, gas_limit=gas)
        print(h)
        r = wait_receipt(url, h)
        print(json.dumps({"status": r["status"], "gasUsed": int(r["gasUsed"], 16),
                          "blockNumber": int(r["blockNumber"], 16),
                          "contractAddress": r.get("contractAddress")}))
    elif cmd == "deploy":
        url = sys.argv[2]
        with open(sys.argv[3]) as f:
            bytecode = f.read().strip()
        args = sys.argv[4] if len(sys.argv) > 4 else ""
        value = int(sys.argv[5]) if len(sys.argv) > 5 else 0
        data = bytes.fromhex(bytecode.replace("0x", "") + args.replace("0x", ""))
        h = send_tx(url, to=None, data=data, value=value)
        print(h)
        r = wait_receipt(url, h)
        print(json.dumps({"status": r["status"], "gasUsed": int(r["gasUsed"], 16),
                          "blockNumber": int(r["blockNumber"], 16),
                          "contractAddress": r.get("contractAddress")}))
    elif cmd == "call":
        print(call(sys.argv[2], sys.argv[3], sys.argv[4]))
    elif cmd == "receipt":
        print(json.dumps(rpc(sys.argv[2], "eth_getTransactionReceipt", [sys.argv[3]]), indent=1))
    elif cmd == "wait":
        r = wait_receipt(sys.argv[2], sys.argv[3], int(sys.argv[4]) if len(sys.argv) > 4 else 180)
        print(json.dumps({"status": r["status"], "blockNumber": int(r["blockNumber"], 16)}))
    else:
        print(f"unknown command {cmd}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
