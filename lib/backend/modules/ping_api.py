# # backend/modules/ping_api.py
# from fastapi import APIRouter, HTTPException, Query, Body
# from pydantic import BaseModel, Field
# from typing import List, Dict, Any
# import asyncio

# from .ping_tool import perform_ping, tcp_ping

# router = APIRouter(prefix="/api/ping", tags=["ping"])


# class PingResponse(BaseModel):
#     host: str
#     success: bool
#     raw: str | None
#     transmitted: int | None
#     received: int | None
#     loss_percent: float | None
#     min_rtt_ms: float | None
#     avg_rtt_ms: float | None
#     max_rtt_ms: float | None
#     stddev_rtt_ms: float | None


# class BatchPingRequest(BaseModel):
#     hosts: List[str] = Field(..., description="List of hostnames or IPs to ping")
#     count: int = Field(4, ge=1, le=20)
#     timeout: int = Field(2, ge=1, le=60, description="Per-packet timeout (seconds)")
#     fallback_tcp: bool = Field(False, description="If true, run a TCP connect check when ICMP fails")
#     tcp_port: int = Field(80, ge=1, le=65535, description="Port used by TCP fallback")
#     concurrency: int = Field(10, ge=1, le=100, description="Max parallel pings")


# class BatchPingResult(BaseModel):
#     host: str
#     result: Dict[str, Any]


# @router.get("/", response_model=PingResponse)
# def ping_single(
#     host: str = Query(..., description="Hostname or IP to ping"),
#     count: int = Query(4, ge=1, le=20, description="Number of echo requests"),
#     timeout: int = Query(2, ge=1, le=60, description="Per-packet timeout in seconds"),
# ):
#     """
#     Single host ping using system ping binary.
#     Example: GET /api/ping?host=8.8.8.8&count=4&timeout=2
#     """
#     try:
#         res = perform_ping(host, count=count, timeout=timeout)
#     except Exception as e:
#         raise HTTPException(status_code=500, detail=str(e))
#     # Ensure response shape matches PingResponse model (some fields may be missing)
#     return {
#         "host": res.get("host"),
#         "success": res.get("success", False),
#         "raw": res.get("raw"),
#         "transmitted": res.get("transmitted"),
#         "received": res.get("received"),
#         "loss_percent": res.get("loss_percent"),
#         "min_rtt_ms": res.get("min_rtt_ms"),
#         "avg_rtt_ms": res.get("avg_rtt_ms"),
#         "max_rtt_ms": res.get("max_rtt_ms"),
#         "stddev_rtt_ms": res.get("stddev_rtt_ms"),
#     }


# @router.post("/batch", response_model=List[BatchPingResult])
# async def batch_ping(payload: BatchPingRequest = Body(...)):
#     """
#     Run concurrent pings for multiple hosts.
#     Example body:
#     {
#       "hosts": ["8.8.8.8", "example.com"],
#       "count": 4,
#       "timeout": 2,
#       "fallback_tcp": true,
#       "tcp_port": 80,
#       "concurrency": 10
#     }
#     """
#     sem = asyncio.Semaphore(payload.concurrency)

#     async def _ping_host(host: str) -> Dict[str, Any]:
#         async with sem:
#             # Run perform_ping in a thread to avoid blocking the event loop
#             try:
#                 ping_res = await asyncio.to_thread(perform_ping, host, payload.count, payload.timeout)
#             except Exception as e:
#                 ping_res = {"host": host, "success": False, "error": f"perform_ping error: {e}"}

#             # If ICMP failed and fallback_tcp requested, try tcp_ping
#             if payload.fallback_tcp and not ping_res.get("success"):
#                 tcp_res = await asyncio.to_thread(tcp_ping, host, payload.tcp_port, payload.timeout)
#                 ping_res.setdefault("tcp_fallback", tcp_res)

#             return {"host": host, "result": ping_res}

#     tasks = [asyncio.create_task(_ping_host(h)) for h in payload.hosts]
#     results = await asyncio.gather(*tasks)
#     return results

# backend/modules/ping_api.py
from fastapi import APIRouter, HTTPException, Query, Body
from pydantic import BaseModel, Field
from typing import List, Dict, Any
import asyncio

from .ping_tool import perform_ping, tcp_ping

router = APIRouter(prefix="/api/ping", tags=["ping"])


class PingResponse(BaseModel):
    host: str
    success: bool
    raw: str | None
    transmitted: int | None
    received: int | None
    loss_percent: float | None
    min_rtt_ms: float | None
    avg_rtt_ms: float | None
    max_rtt_ms: float | None
    stddev_rtt_ms: float | None
    tcp_fallback: Dict[str, Any] | None = None


class BatchPingRequest(BaseModel):
    hosts: List[str] = Field(..., description="List of hostnames or IPs to ping")
    count: int = Field(10, ge=1, le=50, description="Number of packets to send")
    timeout: int = Field(2, ge=1, le=60, description="Per-packet timeout (seconds)")
    fallback_tcp: bool = Field(True, description="Run TCP connect if ICMP fails")
    tcp_port: int = Field(80, ge=1, le=65535, description="TCP port for fallback")
    concurrency: int = Field(10, ge=1, le=200, description="Max parallel pings")


class BatchPingResult(BaseModel):
    host: str
    result: Dict[str, Any]


@router.get("/", response_model=PingResponse, summary="Ping a host with ICMP and TCP fallback")
def ping_single(
    host: str = Query(..., description="Hostname or IP to ping"),
    count: int = Query(10, ge=1, le=50, description="Number of packets to send"),
    timeout: int = Query(2, ge=1, le=60, description="Timeout per packet (seconds)"),
    tcp_fallback: bool = Query(True, description="Use TCP fallback if ICMP fails"),
    tcp_port: int = Query(80, ge=1, le=65535, description="Port for TCP fallback"),
):
    """
    Single host ping. Tries ICMP first (system ping). If ICMP isn't available or fails,
    and tcp_fallback=True, attempts a TCP connect to tcp_port and returns that result under 'tcp_fallback'.
    """
    try:
        res = perform_ping(host, count=count, timeout=timeout)
    except Exception as e:
        # perform_ping may raise on some environments; we capture and set success False
        res = {"host": host, "success": False, "error": f"ICMP ping error: {e}"}

    # If ICMP failed and tcp_fallback is requested, try tcp_ping
    if tcp_fallback and not res.get("success", False):
        try:
            tcp_res = tcp_ping(host, port=tcp_port, timeout=float(timeout))
            res["tcp_fallback"] = tcp_res
        except Exception as e:
            res["tcp_fallback"] = {"success": False, "error": str(e)}

    return {
        "host": res.get("host"),
        "success": res.get("success", False),
        "raw": res.get("raw"),
        "transmitted": res.get("transmitted"),
        "received": res.get("received"),
        "loss_percent": res.get("loss_percent"),
        "min_rtt_ms": res.get("min_rtt_ms"),
        "avg_rtt_ms": res.get("avg_rtt_ms"),
        "max_rtt_ms": res.get("max_rtt_ms"),
        "stddev_rtt_ms": res.get("stddev_rtt_ms"),
        "tcp_fallback": res.get("tcp_fallback", None),
    }


@router.post("/batch", response_model=List[BatchPingResult], summary="Batch ping multiple hosts")
async def batch_ping(payload: BatchPingRequest = Body(...)):
    """
    Run concurrent pings for multiple hosts. Each host runs perform_ping (in a thread).
    If ICMP fails and payload.fallback_tcp==True, tcp_ping will be attempted for that host.
    Returns a list of {"host": "...", "result": { ... ping_res ... }}
    """
    sem = asyncio.Semaphore(payload.concurrency)

    async def _ping_host(host: str) -> Dict[str, Any]:
        async with sem:
            try:
                ping_res = await asyncio.to_thread(perform_ping, host, payload.count, payload.timeout)
            except Exception as e:
                ping_res = {"host": host, "success": False, "error": f"perform_ping error: {e}"}

            if payload.fallback_tcp and not ping_res.get("success", False):
                try:
                    tcp_res = await asyncio.to_thread(tcp_ping, host, payload.tcp_port, payload.timeout)
                    ping_res.setdefault("tcp_fallback", tcp_res)
                except Exception as e:
                    ping_res.setdefault("tcp_fallback", {"success": False, "error": str(e)})

            return {"host": host, "result": ping_res}

    tasks = [asyncio.create_task(_ping_host(h)) for h in payload.hosts]
    results = await asyncio.gather(*tasks)
    return results

