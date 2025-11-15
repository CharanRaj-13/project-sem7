# backend/main.py
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

# your existing module imports
from modules import(
    whois_tool,
    port_scanner, 
    dns_tools, 
    http_request_builder, 
    ping_api, 
    traceroute_api, 
    network_scanner,
    ssl_analyzer_api,
    subdomain_finder,
)
from modules.subdomain_finder import find_subdomains

app = FastAPI(title="Pentester Toolkit Backend")

# CORS - useful for mobile/web testing. Restrict allow_origins in production.
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/")
def read_root():
    return {"message": "Pentester Toolkit Backend is Running"}


@app.get("/whois")
def get_whois(domain: str):
    result = whois_tool.perform_whois(domain)
    return {"domain": domain, "whois_data": result}


@app.get("/scan_ports")
def get_ports(ip: str, ports: str = "20-1024"):
    result = port_scanner.scan_ports(ip, ports)
    return {
        "ip": ip,
        "ports_range": ports,
        "open_ports": result["open_ports"]  # Extract only the list
    }


@app.get("/dns/lookup")
def dns_lookup(domain: str, type: str = "A"):
    return dns_tools.dns_lookup(domain, type)


@app.get("/dns/reverse")
def dns_reverse(ip: str):
    return dns_tools.reverse_lookup(ip)


# New: request model for network scan
class NetworkScanRequest(BaseModel):
    subnet: str
    use_scapy: bool = False


@app.post("/network_scan")
def network_scan_endpoint(req: NetworkScanRequest):
    # scan_network returns a list of devices
    devices = network_scanner.scan_network(req.subnet, use_scapy=req.use_scapy)
    return {"connected_devices": devices}


# include existing router(s)
app.include_router(http_request_builder.router)

# include ping router
app.include_router(ping_api.router)

# include traceroute router
app.include_router(traceroute_api.router)

# include ssl analyzer router
app.include_router(ssl_analyzer_api.router)

# include subdomain finder router
@app.get("/subdomains")
async def get_subdomains(domain: str):
    return {"domain": domain, "subdomains": find_subdomains(domain)}