# backend/modules/ping_tool.py
import platform
import subprocess
import re
import socket
import time
from typing import Dict, Any


def perform_ping(host: str, count: int = 4, timeout: int = 2) -> Dict[str, Any]:
    """
    Ping `host` using system `ping`. Works on Linux, macOS, Windows.
    Returns parsed stats and raw output.
    """
    system = platform.system().lower()

    # Build platform-specific ping command
    if system == "windows":
        # -n count, -w timeout(ms)
        cmd = ["ping", "-n", str(count), "-w", str(int(timeout * 1000)), host]
    elif system == "darwin":
        # macOS: -c count
        cmd = ["ping", "-c", str(count), host]
    else:
        # Linux/other unix: -c count, -W timeout (seconds per packet)
        cmd = ["ping", "-c", str(count), "-W", str(timeout), host]

    try:
        proc = subprocess.run(
            cmd,
            capture_output=True,
            text=True,
            timeout=(count * (timeout + 1) + 5),
        )
        stdout = proc.stdout or ""
        stderr = proc.stderr or ""
    except subprocess.TimeoutExpired:
        return {
            "host": host,
            "success": False,
            "error": "ping command timed out",
            "raw": "",
            "transmitted": 0,
            "received": 0,
            "loss_percent": 100.0,
            "min_rtt_ms": None,
            "avg_rtt_ms": None,
            "max_rtt_ms": None,
            "stddev_rtt_ms": None,
        }

    raw = stdout + (("\n" + stderr) if stderr else "")

    transmitted = received = None
    loss_percent = None
    min_rtt = avg_rtt = max_rtt = stddev_rtt = None

    # Linux/macOS summary: "4 packets transmitted, 4 received, 0% packet loss"
    m = re.search(
        r"(?P<tx>\d+)\s+packets transmitted,\s+(?P<rx>\d+)\s+received,\s+(?P<loss>[\d\.]+)% packet loss",
        stdout,
    )
    if m:
        transmitted = int(m.group("tx"))
        received = int(m.group("rx"))
        loss_percent = float(m.group("loss"))
    else:
        # Windows style: "Packets: Sent = 4, Received = 4, Lost = 0 (0% loss),"
        m = re.search(
            r"Sent\s*=\s*(?P<tx>\d+)[,\s]+Received\s*=\s*(?P<rx>\d+)[,\s]+Lost\s*=\s*(?P<lost>\d+).*?(?P<loss>\d+)%\s*loss",
            stdout,
            re.IGNORECASE,
        )
        if m:
            transmitted = int(m.group("tx"))
            received = int(m.group("rx"))
            loss_percent = float(m.group("loss"))

    # RTT parsing
    # Linux: "rtt min/avg/max/mdev = 0.045/0.047/0.049/0.002 ms"
    m_rtt = re.search(
        r"rtt min/avg/max/(?:mdev|stddev) = (?P<min>[\d\.]+)/(?P<avg>[\d\.]+)/(?P<max>[\d\.]+)/(?P<std>[\d\.]+) ms",
        stdout,
    )
    if m_rtt:
        min_rtt = float(m_rtt.group("min"))
        avg_rtt = float(m_rtt.group("avg"))
        max_rtt = float(m_rtt.group("max"))
        stddev_rtt = float(m_rtt.group("std"))
    else:
        # macOS variant: "round-trip min/avg/max/stddev = 0.045/0.047/0.049/0.002 ms"
        m_rtt = re.search(
            r"round-trip min/avg/max/(?:stddev|mdev) = (?P<min>[\d\.]+)/(?P<avg>[\d\.]+)/(?P<max>[\d\.]+)/(?P<std>[\d\.]+) ms",
            stdout,
        )
        if m_rtt:
            min_rtt = float(m_rtt.group("min"))
            avg_rtt = float(m_rtt.group("avg"))
            max_rtt = float(m_rtt.group("max"))
            stddev_rtt = float(m_rtt.group("std"))
        else:
            # Windows RTT: "Minimum = 0ms, Maximum = 1ms, Average = 0ms"
            m_rtt = re.search(
                r"Minimum = (?P<min>\d+)ms.*Maximum = (?P<max>\d+)ms.*Average = (?P<avg>\d+)ms",
                stdout,
                re.IGNORECASE | re.DOTALL,
            )
            if m_rtt:
                min_rtt = float(m_rtt.group("min"))
                max_rtt = float(m_rtt.group("max"))
                avg_rtt = float(m_rtt.group("avg"))
                stddev_rtt = None

    # Fallback: count successful reply lines if we failed to parse transmitted/received
    if transmitted is None:
        replies = (
            len(re.findall(r"bytes from", stdout, re.IGNORECASE))
            or len(re.findall(r"Reply from", stdout, re.IGNORECASE))
            or 0
        )
        if replies:
            transmitted = count
            received = replies
            loss_percent = round(100.0 * (transmitted - received) / transmitted, 2)

    success = (received is not None and received > 0)

    return {
        "host": host,
        "success": success,
        "raw": raw,
        "transmitted": transmitted,
        "received": received,
        "loss_percent": loss_percent,
        "min_rtt_ms": min_rtt,
        "avg_rtt_ms": avg_rtt,
        "max_rtt_ms": max_rtt,
        "stddev_rtt_ms": stddev_rtt,
    }


def tcp_ping(host: str, port: int = 80, timeout: float = 2.0) -> Dict[str, Any]:
    """
    Fallback check using a TCP connect to host:port. Use when ICMP is blocked.
    Returns a dict with boolean success and connect time (ms).
    """
    result: Dict[str, Any] = {
        "host": host,
        "port": port,
        "success": False,
        "connect_time_ms": None,
        "error": None,
    }
    try:
        # Resolve and connect
        addr_info = socket.getaddrinfo(host, port, type=socket.SOCK_STREAM)
        if not addr_info:
            result["error"] = "DNS resolution failed"
            return result
        family, socktype, proto, cname, sockaddr = addr_info[0]
        sock = socket.socket(family, socktype, proto)
        sock.settimeout(timeout)
        start = time.perf_counter()
        sock.connect(sockaddr)
        elapsed = (time.perf_counter() - start) * 1000.0
        result["success"] = True
        result["connect_time_ms"] = round(elapsed, 2)
        sock.close()
    except Exception as e:
        result["error"] = str(e)
    return result
