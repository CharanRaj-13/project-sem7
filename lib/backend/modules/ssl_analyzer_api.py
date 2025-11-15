# backend/modules/ssl_analyzer_api.py
from fastapi import APIRouter, HTTPException, Query
from typing import Dict, Any, Optional
import ssl
import socket
from cryptography import x509
from cryptography.hazmat.primitives.asymmetric import rsa, ec
from datetime import datetime, timezone

router = APIRouter(prefix="/api/ssl", tags=["ssl"])

@router.get("/", response_model=Dict[str, Any])
def analyze_ssl(host: str = Query(..., description="Hostname or IP to analyze"),
                port: int = Query(443, description="Port (default 443)"),
                timeout: float = Query(8.0, description="Connection timeout in seconds")) -> Dict[str, Any]:
    """
    Analyze the server's SSL/TLS certificate and connection details.
    Example: GET /api/ssl?host=github.com&port=443
    """
    ctx = ssl.create_default_context()
    ctx.check_hostname = False
    ctx.verify_mode = ssl.CERT_NONE

    try:
        # Establish TCP connection
        with socket.create_connection((host, port), timeout=timeout) as sock:
            # Wrap with SSL
            with ctx.wrap_socket(sock, server_hostname=host) as ssock:
                der_cert = ssock.getpeercert(binary_form=True)
                if not der_cert:
                    raise HTTPException(status_code=500, detail="No certificate received")

                cert = x509.load_der_x509_certificate(der_cert)
                tls_version: Optional[str] = ssock.version()
                cipher = ssock.cipher()  # (name, protocol, bits)

    except socket.timeout:
        raise HTTPException(status_code=504, detail=f"Connection to {host}:{port} timed out")
    except (ConnectionRefusedError, OSError, ssl.SSLError) as e:
        raise HTTPException(status_code=502, detail=f"Could not connect to {host}:{port} — {e}")
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Unexpected error: {e}")

    # Extract certificate info
    subject = {attr.oid._name: attr.value for attr in cert.subject}
    issuer = {attr.oid._name: attr.value for attr in cert.issuer}

    # Public key info
    public_key = cert.public_key()
    if isinstance(public_key, rsa.RSAPublicKey):
        pubkey_type = "RSA"
        pubkey_bits = public_key.key_size
    elif isinstance(public_key, ec.EllipticCurvePublicKey):
        pubkey_type = "EC"
        pubkey_bits = public_key.key_size
    else:
        pubkey_type = type(public_key).__name__
        pubkey_bits = None

    # Certificate validity
    now = datetime.now(timezone.utc)
    not_after = cert.not_valid_after.replace(tzinfo=timezone.utc)
    not_before = cert.not_valid_before.replace(tzinfo=timezone.utc)
    expired = now > not_after
    days_left = (not_after - now).days

    result: Dict[str, Any] = {
        "host": host,
        "port": port,
        "tls_version": tls_version,
        "cipher_suite": {
            "name": cipher[0] if cipher else None,
            "protocol": cipher[1] if cipher else None,
            "bits": cipher[2] if cipher else None,
        } if cipher else None,
        "certificate": {
            "subject": subject,
            "issuer": issuer,
            "serial_number": format(cert.serial_number, 'x').upper(),
            "not_before": not_before.isoformat(),
            "not_after": not_after.isoformat(),
            "days_left": days_left,
            "expired": expired,
            "public_key": {"type": pubkey_type, "bits": pubkey_bits},
        }
    }

    return result

