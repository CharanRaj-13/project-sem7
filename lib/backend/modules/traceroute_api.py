# from fastapi import APIRouter, Query, HTTPException
# import platform
# import subprocess
# from typing import List, Dict

# router = APIRouter(prefix="/api/traceroute", tags=["traceroute"])

# @router.get("/")
# def traceroute(host: str = Query(..., description="Host or IP to traceroute")):
#     """
#     Perform traceroute to a host.
#     Returns a list of hops as maps:
#     {
#         "hop": 1,
#         "host_or_ip": "8.8.8.8",
#         "min_rtt": "-",
#         "avg_rtt": "-",
#         "max_rtt": "-"
#     }
#     """
#     system = platform.system().lower()

#     # Command based on OS
#     if system == "windows":
#         cmd = ["tracert", "-d", host]
#     else:
#         cmd = ["traceroute", "-n", host]

#     try:
#         proc = subprocess.run(cmd, capture_output=True, text=True, timeout=60)
#         if proc.returncode != 0:
#             raise Exception(proc.stderr or "Traceroute failed")
#         output = proc.stdout
#     except Exception as e:
#         raise HTTPException(status_code=500, detail=str(e))

#     # Parse output into a list of hops
#     lines = [line.strip() for line in output.splitlines() if line.strip()]
#     hops: List[Dict] = []

#     for idx, line in enumerate(lines):
#         hops.append({
#             "hop": idx + 1,
#             "host_or_ip": line,
#             "min_rtt": "-",
#             "avg_rtt": "-",
#             "max_rtt": "-"
#         })

#     return {"host": host, "hops": hops}

# # backend/modules/traceroute_api.py
# import platform
# import re
# import subprocess
# from typing import Any, Dict, List, Optional
# from fastapi import APIRouter, HTTPException, Query

# router = APIRouter(prefix="/api/traceroute", tags=["traceroute"])


# def _parse_unix_traceroute(stdout: str) -> List[Dict[str, Any]]:
#     """
#     Parse common unix traceroute output lines.
#     Example lines:
#       1  192.168.1.1  1.123 ms  0.789 ms  0.652 ms
#       2  * * *
#       3  example.com (93.184.216.34)  12.345 ms  12.567 ms  12.890 ms
#     """
#     hops: List[Dict[str, Any]] = []
#     for line in stdout.splitlines():
#         line = line.strip()
#         if not line:
#             continue

#         # skip header lines that don't start with hop number
#         m = re.match(r"^(\d+)\s+(.+)$", line)
#         if not m:
#             continue

#         hop_num = int(m.group(1))
#         rest = m.group(2).strip()

#         # all stars: "* * *"
#         if re.match(r"^\*\s+(\*\s+)*\*?$", rest):
#             hops.append({
#                 "hop": hop_num,
#                 "host_or_ip": "*",
#                 "rtt_ms": [],
#                 "min_rtt": None,
#                 "avg_rtt": None,
#                 "max_rtt": None,
#             })
#             continue

#         # capture name (optional) and ip (optional in parens), then rtt parts
#         # examples:
#         #  example.com (93.184.216.34)  12.345 ms  12.567 ms  12.890 ms
#         #  93.184.216.34  12.345 ms 12.567 ms
#         m_host = re.match(r"^([^\s]+)(?:\s+\(([\dA-Fa-f\.:]+)\))?\s*(.*)$", rest)
#         if m_host:
#             hostname = m_host.group(1)
#             ip = m_host.group(2)
#             rtt_part = (m_host.group(3) or "").strip()

#             host_or_ip = hostname
#             if ip:
#                 host_or_ip = f"{hostname} ({ip})"

#             # find RTT values like '12.345 ms' or '1 ms'
#             rtt_matches = re.findall(r"(\d+(?:\.\d+)?)\s*ms", rtt_part)
#             rtts = [float(x) for x in rtt_matches] if rtt_matches else []

#             min_rtt = min(rtts) if rtts else None
#             max_rtt = max(rtts) if rtts else None
#             avg_rtt = (sum(rtts) / len(rtts)) if rtts else None

#             hops.append({
#                 "hop": hop_num,
#                 "host_or_ip": host_or_ip,
#                 "rtt_ms": rtts,
#                 "min_rtt": min_rtt,
#                 "avg_rtt": avg_rtt,
#                 "max_rtt": max_rtt,
#             })
#         else:
#             # fallback: include the rest as host_or_ip and parse any RTTs present
#             rtts = [float(x) for x in re.findall(r"(\d+(?:\.\d+)?)\s*ms", rest)]
#             hops.append({
#                 "hop": hop_num,
#                 "host_or_ip": rest,
#                 "rtt_ms": rtts,
#                 "min_rtt": min(rtts) if rtts else None,
#                 "avg_rtt": (sum(rtts)/len(rtts)) if rtts else None,
#                 "max_rtt": max(rtts) if rtts else None,
#             })
#     return hops


# def _parse_windows_tracert(stdout: str) -> List[Dict[str, Any]]:
#     """
#     Parse common Windows tracert output lines:
#       1    <1 ms    <1 ms    <1 ms  router.local [192.168.1.1]
#       2     *        *        *     Request timed out.
#       3    12 ms    12 ms    13 ms  example.com [93.184.216.34]
#     """
#     hops: List[Dict[str, Any]] = []
#     for line in stdout.splitlines():
#         line = line.strip()
#         if not line:
#             continue

#         m = re.match(r"^(\d+)\s+(.*)$", line)
#         if not m:
#             continue
#         hop_num = int(m.group(1))
#         rest = m.group(2)

#         if "Request timed out" in rest or re.match(r"^\*\s+(\*\s+)*\*?$", rest):
#             hops.append({
#                 "hop": hop_num,
#                 "host_or_ip": "*",
#                 "rtt_ms": [],
#                 "min_rtt": None,
#                 "avg_rtt": None,
#                 "max_rtt": None,
#             })
#             continue

#         # collect ms tokens like '<1 ms' or '12 ms'
#         raw_rtts = re.findall(r"(?:(?:<\s*\d+)|\d+(?:\.\d+)?)\s*ms", rest)
#         rtts: List[float] = []
#         for token in raw_rtts:
#             # normalize '<1' -> 1.0 (or you could choose 0.5)
#             t = token.replace("<", "").strip()
#             try:
#                 rtts.append(float(t))
#             except Exception:
#                 pass

#         # try to find hostname [ip] at end
#         m_host = re.search(r"(.+?)\s+\[([\dA-Fa-f\.:]+)\]$", rest)
#         if m_host:
#             host_name = m_host.group(1).strip()
#             ip = m_host.group(2).strip()
#             host_or_ip = f"{host_name} [{ip}]"
#         else:
#             # fallback to last token
#             parts = rest.split()
#             host_or_ip = parts[-1] if parts else rest

#         min_rtt = min(rtts) if rtts else None
#         max_rtt = max(rtts) if rtts else None
#         avg_rtt = (sum(rtts) / len(rtts)) if rtts else None

#         hops.append({
#             "hop": hop_num,
#             "host_or_ip": host_or_ip,
#             "rtt_ms": rtts,
#             "min_rtt": min_rtt,
#             "avg_rtt": avg_rtt,
#             "max_rtt": max_rtt,
#         })
#     return hops


# @router.get("/")
# def traceroute(
#     host: str = Query(..., description="Hostname or IP to trace"),
#     max_hops: int = Query(30, ge=1, le=255, description="Max hops"),
#     timeout: int = Query(5, ge=1, le=60, description="Timeout per probe seconds"),
# ) -> Dict[str, Any]:
#     """
#     Perform traceroute to a host and return structured JSON.
#     Example: GET /api/traceroute?host=github.com
#     """
#     system = platform.system().lower()

#     # choose command
#     if system == "windows":
#         # -d don't resolve addresses? (Windows tracert uses -d to not resolve)
#         cmd = ["tracert", "-d", "-h", str(max_hops), host]
#     else:
#         # -n numeric only (no DNS), -w timeout
#         cmd = ["traceroute", "-n", "-m", str(max_hops), "-w", str(timeout), host]

#     try:
#         proc = subprocess.run(
#             cmd,
#             capture_output=True,
#             text=True,
#             timeout=max(60, max_hops * (timeout + 2) + 10),
#         )
#         stdout = proc.stdout or ""
#         stderr = proc.stderr or ""
#         # Accept non-zero return if stdout present (some traceroute implementations use nonzero)
#         if proc.returncode != 0 and not stdout:
#             raise RuntimeError(stderr.strip() or f"traceroute returned {proc.returncode}")
#     except FileNotFoundError:
#         raise HTTPException(status_code=500, detail="traceroute/tracert command not found on server")
#     except subprocess.TimeoutExpired:
#         raise HTTPException(status_code=504, detail="Traceroute command timed out")
#     except Exception as e:
#         raise HTTPException(status_code=502, detail=f"Failed to run traceroute: {e}")

#     # Parse output
#     try:
#         if system == "windows":
#             hops = _parse_windows_tracert(stdout)
#         else:
#             hops = _parse_unix_traceroute(stdout)
#     except Exception as e:
#         # Parsing fault — return raw output to help debug
#         return {"host": host, "hops": [], "raw": stdout, "parse_error": str(e)}

#     return {"host": host, "hops": hops}


# backend/modules/traceroute_api.py
from fastapi import APIRouter, Query, HTTPException
import platform
import subprocess
import re
from typing import List, Dict, Any

router = APIRouter(prefix="/api/traceroute", tags=["traceroute"])

@router.get("/", response_model=List[Dict[str, Any]])
def traceroute(host: str = Query(..., description="Host or IP to traceroute")):
    """
    Perform a traceroute to a host and return structured hops.
    Always returns a list of dicts.
    """
    system = platform.system().lower()
    
    if system == "windows":
        cmd = ["tracert", "-d", host]
    else:
        cmd = ["traceroute", "-n", host]

    try:
        proc = subprocess.run(cmd, capture_output=True, text=True, timeout=60)
        stdout = proc.stdout
        stderr = proc.stderr
        if proc.returncode != 0:
            raise Exception(stderr.strip() or "Traceroute failed")
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Traceroute failed: {e}")

    hops: List[Dict[str, Any]] = []

    for line in stdout.splitlines():
        line = line.strip()
        if not line:
            continue

        # Default hop structure
        hop_data = {
            "hop": None,
            "ip": "-",
            "rtts": [],
            "min_rtt": None,
            "avg_rtt": None,
            "max_rtt": None,
            "raw": line
        }

        # Try to parse hop number and IP
        m = re.match(r"(\d+)\s+([\w\.\-]+|\*)\s*(.*)", line)
        if m:
            hop_num = int(m.group(1))
            ip_or_host = m.group(2)
            rtt_parts = m.group(3)
            rtts = [float(t.replace("ms","").strip()) for t in re.findall(r"(\d+\.?\d*)\s*ms", rtt_parts)]
            hop_data.update({
                "hop": hop_num,
                "ip": ip_or_host,
                "rtts": rtts,
                "min_rtt": min(rtts) if rtts else None,
                "avg_rtt": sum(rtts)/len(rtts) if rtts else None,
                "max_rtt": max(rtts) if rtts else None,
            })

        hops.append(hop_data)

    return hops

