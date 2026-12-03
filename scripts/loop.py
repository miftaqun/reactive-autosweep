#!/usr/bin/env python3
"""Runs one full Auto-Sweep loop and watches it land.

Usage: loop.py <deposit_wei> [timeout_sec]
Prints JSON lines with pre/post state and every tx hash involved.
"""
import json
import sys
import time

sys.path.insert(0, "/home/hatch/workspace/reactive/autosweep/scripts")
from evm import rpc, call, send_tx, wait_receipt, balance, ADDRESS  # noqa: E402
from eth_utils import keccak  # noqa: E402

BASE = "https://sepolia.base.org"
LASNA = "https://lasna-rpc.rnk.dev/"
SYSTEM = "0x8888888888888888888888888888888888888888"
PROXY = "0x476F44b11F5C942c58f4c8E3d0300E5710743585"
INCOME = "0xb7e5fe04e6e912f247a90393b6e7ad5104ab5c33"
SAVINGS = "0x95c09bb39b258587023f317bfddd31f8d2f44c63"
RSC = "0x569640a9c3ea26f56db0feb67f4648af381e7ecd"

SWEPT_TOPIC = "0x" + keccak(text="Swept(uint256,uint256)").hex()


def sel(sig):
    return "0x" + keccak(text=sig).hex()[:8]


def pad(addr):
    return "000000000000000000000000" + addr.replace("0x", "")


def u256(url, to, data):
    return int(call(url, to, data), 16)


def state(tag):
    s = {
        "tag": tag,
        "savings_vault_balance": balance(BASE, SAVINGS),
        "burner_balance_base": balance(BASE, ADDRESS),
        "rsc_reactions": u256(LASNA, RSC, sel("reactions()")),
        "rsc_reserves_react": u256(LASNA, SYSTEM, sel("reserves(address)") + pad(RSC)),
        "rsc_debt_react": u256(LASNA, SYSTEM, sel("debt(address)") + pad(RSC)),
        "savings_reserves_eth": u256(BASE, PROXY, sel("reserves(address)") + pad(SAVINGS)),
        "savings_debt_eth": u256(BASE, PROXY, sel("debt(address)") + pad(SAVINGS)),
    }
    print(json.dumps(s), flush=True)
    return s


def swept_logs(from_block):
    logs = rpc(BASE, "eth_getLogs", [{
        "fromBlock": hex(from_block),
        "toBlock": "latest",
        "address": SAVINGS,
        "topics": [SWEPT_TOPIC],
    }])
    return logs


def main():
    deposit = int(sys.argv[1])
    timeout = int(sys.argv[2]) if len(sys.argv) > 2 else 540
    pre = state("pre")
    head = int(rpc(BASE, "eth_blockNumber", []), 16)
    tx = send_tx(BASE, to=INCOME, value=deposit)
    print(json.dumps({"deposit_tx": tx}), flush=True)
    r = wait_receipt(BASE, tx)
    print(json.dumps({"deposit_status": r["status"],
                      "deposit_block": int(r["blockNumber"], 16)}), flush=True)
    deadline = time.time() + timeout
    found = None
    while time.time() < deadline:
        time.sleep(10)
        try:
            logs = swept_logs(head)
        except Exception as e:
            print(json.dumps({"poll_error": str(e)}), flush=True)
            continue
        if logs:
            found = logs[-1]
            break
        cur = state("poll")
        if cur["rsc_reactions"] > pre["rsc_reactions"]:
            print(json.dumps({"reaction_seen": True}), flush=True)
    if found:
        print(json.dumps({"swept_log": {
            "tx": found["transactionHash"],
            "block": int(found["blockNumber"], 16),
            "amount": int(found["data"][2:66], 16),
        }}), flush=True)
    else:
        print(json.dumps({"swept_log": None}), flush=True)
    state("post")


if __name__ == "__main__":
    main()
