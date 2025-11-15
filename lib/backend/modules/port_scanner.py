import socket

def scan_ports(ip, ports_range, timeout=1.5):
    open_ports = []
    
    # Try resolving hostname to IP if needed
    try:
        target_ip = socket.gethostbyname(ip)
    except socket.gaierror:
        return {"error": f"Unable to resolve hostname: {ip}"}

    try:
        start_port, end_port = map(int, ports_range.split("-"))
    except ValueError:
        return {"error": "Invalid port range format. Use start-end."}

    for port in range(start_port, end_port + 1):
        try:
            with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
                s.settimeout(timeout)
                result = s.connect_ex((target_ip, port))
                if result == 0:
                    open_ports.append(port)
        except Exception as e:
            # Ignore unreachable ports or connection errors
            pass

    return {
        "ip": target_ip,
        "open_ports": open_ports,
        "ports_scanned": f"{start_port}-{end_port}"
    }
