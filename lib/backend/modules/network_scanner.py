# # import subprocess
# # import platform
# # import ipaddress
# # from concurrent.futures import ThreadPoolExecutor

# # def ping_host(host):
# #     param = "-n" if platform.system().lower() == "windows" else "-c"
# #     command = ["ping", param, "1", "-w", "1000", str(host)]
# #     result = subprocess.run(command, stdout=subprocess.DEVNULL)
# #     return str(host) if result.returncode == 0 else None

# # def scan_network(subnet):
# #     devices = []
# #     net = ipaddress.ip_network(subnet, strict=False)
# #     with ThreadPoolExecutor(max_workers=50) as executor:
# #         results = executor.map(ping_host, net.hosts())
# #     for ip in results:
# #         if ip:
# #             devices.append({"ip": ip, "mac": "N/A", "vendor": "N/A"})
# #     return devices


# # backend/modules/network_scanner.py
# import subprocess
# import platform
# import ipaddress
# from concurrent.futures import ThreadPoolExecutor, as_completed
# import re
# import shutil

# PING_TIMEOUT_MS = 1000
# MAX_WORKERS = 100


# def _ping(host: str) -> bool:
#     system = platform.system().lower()
#     if system == "windows":
#         cmd = ["ping", "-n", "1", "-w", str(PING_TIMEOUT_MS), host]
#     else:
#         timeout_sec = max(1, int((PING_TIMEOUT_MS + 999) / 1000))
#         cmd = ["ping", "-c", "1", "-W", str(timeout_sec), host]
#     try:
#         res = subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
#         return res.returncode == 0
#     except FileNotFoundError:
#         return False


# def _parse_arp_table() -> dict:
#     system = platform.system().lower()
#     ip_to_mac = {}
#     try:
#         if system == "windows":
#             raw = subprocess.check_output(["arp", "-a"], universal_newlines=True)
#             for line in raw.splitlines():
#                 m = re.search(r"(\d+\.\d+\.\d+\.\d+)\s+([0-9a-fA-F\-:]{11,17})", line)
#                 if m:
#                     ip = m.group(1)
#                     mac = m.group(2).replace("-", ":").lower()
#                     ip_to_mac[ip] = mac
#         else:
#             if shutil.which("ip"):
#                 try:
#                     raw = subprocess.check_output(["ip", "neigh"], universal_newlines=True)
#                     for line in raw.splitlines():
#                         m = re.search(r"(\d+\.\d+\.\d+\.\d+).*lladdr\s+([0-9a-fA-F:]{17})", line)
#                         if m:
#                             ip = m.group(1)
#                             mac = m.group(2).lower()
#                             ip_to_mac[ip] = mac
#                 except Exception:
#                     pass

#             try:
#                 raw = subprocess.check_output(["arp", "-n"], universal_newlines=True)
#             except Exception:
#                 try:
#                     raw = subprocess.check_output(["arp", "-a"], universal_newlines=True)
#                 except Exception:
#                     raw = ""

#             for line in raw.splitlines():
#                 m = re.search(r"(\d+\.\d+\.\d+\.\d+).{1,20}([0-9a-fA-F:]{17})", line)
#                 if m:
#                     ip = m.group(1)
#                     mac = m.group(2).lower()
#                     ip_to_mac[ip] = mac
#     except Exception:
#         pass
#     return ip_to_mac


# def scan_network(subnet: str, use_scapy: bool = False) -> list:
#     """
#     Returns a list of dicts: [{"ip": "...", "mac": "...", "vendor": "N/A"}, ...]
#     """
#     try:
#         net = ipaddress.ip_network(subnet, strict=False)
#     except ValueError as e:
#         raise ValueError(f"Invalid subnet: {e}")

#     hosts = list(net.hosts())
#     reachable = []

#     with ThreadPoolExecutor(max_workers=min(MAX_WORKERS, len(hosts) or 1)) as executor:
#         future_to_ip = {executor.submit(_ping, str(ip)): str(ip) for ip in hosts}
#         for fut in as_completed(future_to_ip):
#             ip = future_to_ip[fut]
#             try:
#                 ok = fut.result()
#             except Exception:
#                 ok = False
#             if ok:
#                 reachable.append(ip)

#     ip_to_mac = _parse_arp_table()

#     devices = []
#     for ip in reachable:
#         mac = ip_to_mac.get(ip, "N/A")
#         devices.append({"ip": ip, "mac": mac, "vendor": "N/A"})
#     return devices


# backend/modules/network_scanner.py
"""
Improved network scanner:

- Primary method: Scapy ARP sweep (if scapy installed and run with privileges).
- Fallback: Ping hosts concurrently + TCP connect probes to common ports.
- After probes, parse local ARP table to get MAC addresses.
- Returns: list of dicts: {"ip": "x.x.x.x", "mac": "aa:bb:..", "vendor": "N/A"}
"""

from concurrent.futures import ThreadPoolExecutor, as_completed
import ipaddress
import platform
import subprocess
import re
import shutil
import socket
import time
from typing import List, Dict

# Try optional scapy (best results but needs root/admin)
_HAS_SCAPY = False
try:
    from scapy.all import ARP, Ether, srp, conf  # type: ignore
    _HAS_SCAPY = True
except Exception:
    _HAS_SCAPY = False

# Config
PING_TIMEOUT_MS = 800
TCP_TIMEOUT = 0.6
MAX_WORKERS = 200
FALLBACK_TCP_PORTS = [80, 443, 22, 135, 445]  # common ports to probe


def _validate_subnet(subnet: str):
    try:
        net = ipaddress.ip_network(subnet, strict=False)
        return net
    except ValueError as e:
        raise ValueError(f"Invalid subnet '{subnet}': {e}")


def _scapy_arp_sweep(net: ipaddress.IPv4Network, timeout: float = 2.0) -> Dict[str, str]:
    """
    Returns {ip: mac} using scapy ARP sweep. Requires root/admin.
    """
    results = {}
    if not _HAS_SCAPY:
        return results
    try:
        conf.verb = 0
        # srp on Ether/ARP; pdst can be a CIDR like "192.168.43.0/24"
        ans, _ = srp(Ether(dst="ff:ff:ff:ff:ff:ff") / ARP(pdst=str(net)),
                     timeout=timeout, retry=1)
        for snd, rcv in ans:
            ip = rcv.psrc
            mac = rcv.hwsrc.lower()
            results[ip] = mac
    except Exception:
        # scapy might fail without privileges or supported iface
        return {}
    return results


def _ping_host(host: str) -> bool:
    system = platform.system().lower()
    if system == "windows":
        cmd = ["ping", "-n", "1", "-w", str(PING_TIMEOUT_MS), host]
    else:
        # use -c 1 and -W (timeout in seconds)
        timeout_sec = max(1, int((PING_TIMEOUT_MS + 999) / 1000))
        cmd = ["ping", "-c", "1", "-W", str(timeout_sec), host]
    try:
        res = subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        return res.returncode == 0
    except FileNotFoundError:
        return False


def _tcp_probe(host: str, ports: List[int], timeout: float = TCP_TIMEOUT) -> bool:
    """
    Try to open TCP connection to common ports. If any succeed, host is considered alive.
    """
    for p in ports:
        try:
            with socket.create_connection((host, p), timeout=timeout):
                return True
        except Exception:
            continue
    return False


def _parse_arp_table() -> Dict[str, str]:
    """
    Parse local ARP table and return mapping ip -> mac (lowercase, colon format if possible).
    Cross-platform: windows arp -a, linux ip neigh / arp -n, mac arp -an.
    """
    ip_to_mac = {}
    system = platform.system().lower()
    try:
        if system == "windows":
            raw = subprocess.check_output(["arp", "-a"], universal_newlines=True, stderr=subprocess.DEVNULL)
            for line in raw.splitlines():
                m = re.search(r"(\d+\.\d+\.\d+\.\d+)\s+([0-9a-fA-F\-:]{11,17})", line)
                if m:
                    ip = m.group(1)
                    mac = m.group(2).replace("-", ":").lower()
                    ip_to_mac[ip] = mac
        else:
            # linux: try `ip neigh`
            if shutil.which("ip"):
                try:
                    raw = subprocess.check_output(["ip", "neigh"], universal_newlines=True, stderr=subprocess.DEVNULL)
                    for line in raw.splitlines():
                        m = re.search(r"(\d+\.\d+\.\d+\.\d+).*lladdr\s+([0-9a-fA-F:]{17})", line)
                        if m:
                            ip = m.group(1)
                            mac = m.group(2).lower()
                            ip_to_mac[ip] = mac
                except Exception:
                    pass
            # fallback to arp
            try:
                raw = subprocess.check_output(["arp", "-n"], universal_newlines=True, stderr=subprocess.DEVNULL)
            except Exception:
                try:
                    raw = subprocess.check_output(["arp", "-a"], universal_newlines=True, stderr=subprocess.DEVNULL)
                except Exception:
                    raw = ""
            for line in raw.splitlines():
                m = re.search(r"(\d+\.\d+\.\d+\.\d+).{1,20}([0-9a-fA-F:]{17})", line)
                if m:
                    ip = m.group(1)
                    mac = m.group(2).lower()
                    ip_to_mac[ip] = mac
    except Exception:
        pass
    return ip_to_mac


def scan_network(subnet: str,
                 use_scapy: bool = True,
                 tcp_ports: List[int] = None,
                 timeout_seconds: float = 10.0,
                 show_progress: bool = False) -> List[Dict]:
    """
    Improved scanner:
      - Try scapy ARP sweep (if available & allowed)
      - Otherwise perform: ping all hosts concurrently; if ping fails, try TCP probes to detect hosts
      - Parse ARP table to get MACs

    Returns: list of {"ip": ip, "mac": mac_or_NA, "vendor": "N/A"}
    """
    if tcp_ports is None:
        tcp_ports = FALLBACK_TCP_PORTS

    net = _validate_subnet(subnet)
    hosts = list(net.hosts())
    found_ips = set()

    start = time.time()

    # 1) Scapy ARP sweep (best)
    if use_scapy and _HAS_SCAPY:
        if show_progress:
            print("[scanner] trying scapy ARP sweep (requires root/admin)...")
        try:
            sc_res = _scapy_arp_sweep(net, timeout=min(3.0, timeout_seconds))
            for ip, mac in sc_res.items():
                found_ips.add(ip)
        except Exception:
            # ignore and continue to fallback methods
            pass

    # 2) Ping concurrently and TCP fallback
    if not found_ips:
        if show_progress:
            print("[scanner] running ping + TCP probes (fallback mode)")
        # Ping concurrently
        with ThreadPoolExecutor(max_workers=min(MAX_WORKERS, len(hosts) or 1)) as ex:
            futures = {ex.submit(_ping_host, str(h)): str(h) for h in hosts}
            for fut in as_completed(futures):
                ip = futures[fut]
                try:
                    alive = fut.result()
                except Exception:
                    alive = False
                if alive:
                    found_ips.add(ip)

        # For hosts not responding to ping, run quick TCP probes (in case ICMP blocked)
        missing = [str(h) for h in hosts if str(h) not in found_ips]
        if missing:
            # limit concurrent probes to avoid flooding
            with ThreadPoolExecutor(max_workers=150) as ex:
                tcp_futures = {ex.submit(_tcp_probe, ip, tcp_ports, timeout=TCP_TIMEOUT): ip for ip in missing}
                for fut in as_completed(tcp_futures):
                    ip = tcp_futures[fut]
                    try:
                        ok = fut.result()
                    except Exception:
                        ok = False
                    if ok:
                        found_ips.add(ip)

    # 3) parse ARP table to get MAC addresses
    ip_to_mac = _parse_arp_table()

    # 4) build result list
    devices = []
    for ip in sorted(found_ips, key=lambda s: tuple(int(x) for x in s.split('.'))):
        mac = ip_to_mac.get(ip, "N/A")
        devices.append({"ip": ip, "mac": mac, "vendor": "N/A"})

    if show_progress:
        print(f"[scanner] finished in {time.time() - start:.2f}s - found {len(devices)} device(s)")

    return devices


# If run as script for debugging:
if __name__ == "__main__":
    import argparse
    p = argparse.ArgumentParser()
    p.add_argument("subnet", help="CIDR subnet e.g. 192.168.43.0/24")
    p.add_argument("--no-scapy", action="store_true")
    p.add_argument("--progress", action="store_true")
    args = p.parse_args()
    res = scan_network(args.subnet, use_scapy=not args.no_scapy, show_progress=args.progress)
    print(res)
