# modules/dns_tools.py
from typing import List, Dict
import dns.resolver
import dns.reversename

def dns_lookup(domain: str, record_type: str = "A") -> Dict:
    record_type = record_type.upper().strip()
    response: List[str] = []
    try:
        answers = dns.resolver.resolve(domain, record_type, raise_on_no_answer=False)
        if answers.rrset:
            # Normalize output per type
            for r in answers:
                if record_type in ("A", "AAAA"):
                    response.append(str(r.address))
                elif record_type == "CNAME":
                    response.append(str(r.target).rstrip('.'))
                elif record_type in ("NS",):
                    response.append(str(r.target).rstrip('.'))
                elif record_type in ("MX",):
                    response.append(f"{r.preference} {str(r.exchange).rstrip('.')}")
                elif record_type in ("TXT",):
                    # TXT may have multiple strings per record
                    response.append(''.join([part.decode() if isinstance(part, bytes) else str(part) for part in r.strings]))
                else:
                    response.append(str(r.to_text()))
    except Exception as e:
        return {"domain": domain, "type": record_type, "error": str(e), "records": []}
    return {"domain": domain, "type": record_type, "records": response}

def reverse_lookup(ip: str) -> Dict:
    try:
        rev_name = dns.reversename.from_address(ip)
        answers = dns.resolver.resolve(rev_name, "PTR", raise_on_no_answer=False)
        records = []
        if answers.rrset:
            for r in answers:
                records.append(str(r.target).rstrip('.'))
        return {"ip": ip, "records": records}
    except Exception as e:
        return {"ip": ip, "error": str(e), "records": []}
