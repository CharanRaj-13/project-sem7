# # modules/subdomain_finder.py
# from typing import List, Optional, Iterable
# import dns.resolver
# import concurrent.futures
# import uuid
# import os

# BASE_DIR = os.path.dirname(__file__)
# WORDLIST_PATH = os.path.join(BASE_DIR, "wordlists", "subdomains.txt")

# # create modules/wordlists/subdomains.txt and put SecLists/other lists there

# def _load_wordlist(path: str = WORDLIST_PATH) -> List[str]:
#     """Load and dedupe wordlist; return as list of labels."""
#     # if not os.path.isfile(path):
#     #     # fallback to small default if file not found
#     #     return ["www", "mail", "ftp", "test", "dev", "staging", "api", "blog", "shop"]
#     seen = set()
#     labels = []
#     with open(path, "r", encoding="utf-8", errors="ignore") as fh:
#         for line in fh:
#             label = line.strip().lower()
#             if not label or label.startswith("#"):
#                 continue
#             # skip entries containing slashes, protocols, or spaces
#             if any(ch in label for ch in "/:\\ "):
#                 continue
#             if label not in seen:
#                 seen.add(label)
#                 labels.append(label)
#     return labels

# def _resolves(resolver: dns.resolver.Resolver, name: str) -> Optional[str]:
#     """Return the first answer string if resolves for A/AAAA/CNAME, else None."""
#     try:
#         ans = resolver.resolve(name, "A")
#         if ans:
#             return str(ans[0])
#     except (dns.resolver.NoAnswer, dns.resolver.NXDOMAIN):
#         pass
#     except dns.exception.Timeout:
#         return None
#     except Exception:
#         pass

#     try:
#         ans = resolver.resolve(name, "AAAA")
#         if ans:
#             return str(ans[0])
#     except Exception:
#         pass

#     try:
#         ans = resolver.resolve(name, "CNAME")
#         if ans:
#             return str(ans[0])
#     except Exception:
#         pass

#     return None

# def _detect_wildcard(domain: str, resolver: dns.resolver.Resolver, timeout: float = 30.0) -> Optional[str]:
#     """Return resolved string for random subdomain if wildcard exists, else None."""
#     random_label = f"zz{uuid.uuid4().hex[:12]}"
#     test_name = f"{random_label}.{domain}"
#     try:
#         resolver.timeout = timeout
#         resolver.lifetime = timeout * 1.5
#         ans = resolver.resolve(test_name, "A")
#         if ans:
#             return str(ans[0])
#     except Exception:
#         return None
#     return None

# def find_subdomains(
#     domain: str,
#     wordlist_path: str = WORDLIST_PATH,
#     max_workers: int = 100,
#     timeout: float = 20.0,
#     limit: Optional[int] = None,
# ) -> List[str]:
#     """
#     Find subdomains by brute-forcing a wordlist.
#     - domain: target domain (example.com)
#     - wordlist_path: file with one subdomain label per line
#     - max_workers: concurrency (tune)
#     - timeout: DNS resolver timeout per query
#     - limit: optional max number of labels to try (useful for testing)
#     """
#     resolver = dns.resolver.Resolver()
#     resolver.timeout = timeout
#     resolver.lifetime = timeout * 1.5
#     # Optionally set public nameservers for consistency
#     # resolver.nameservers = ["8.8.8.8", "8.8.4.4"]

#     labels = _load_wordlist(wordlist_path)
#     if limit:
#         labels = labels[:limit]

#     # detect wildcard DNS
#     wildcard_marker = _detect_wildcard(domain, resolver, timeout)
#     if wildcard_marker:
#         # keep marker for filtering (string of first A answer)
#         wildcard = wildcard_marker
#     else:
#         wildcard = None

#     found = []

#     def worker(label: str) -> Optional[str]:
#         name = f"{label}.{domain}"
#         try:
#             ans = _resolves(resolver, name)
#             if not ans:
#                 return None
#             if wildcard:
#                 # quick check: if the resolved answer equals wildcard target, skip
#                 # Note: this is a heuristic; some wildcards resolve to multiple IPs.
#                 if ans == wildcard:
#                     return None
#             return name
#         except Exception:
#             return None

#     # Use threads because dnspython is blocking
#     with concurrent.futures.ThreadPoolExecutor(max_workers=max_workers) as ex:
#         for res in ex.map(worker, labels):
#             if res:
#                 found.append(res)

#     return found

#modules/subdomain_finder.py
# from typing import List, Optional, Iterable
# import dns.resolver
# import dns.exception
# import concurrent.futures
# import uuid
# import os
 
# BASE_DIR = os.path.dirname(__file__)
# # NOTE: Ensure the path to your wordlist is correct relative to this module
# WORDLIST_PATH = os.path.join(BASE_DIR, "wordlists", "subdomains.txt")

# # create modules/wordlists/subdomains.txt and put SecLists/other lists there

# def _load_wordlist(path: str = WORDLIST_PATH) -> List[str]:
#     """Load and dedupe wordlist; return as list of labels."""
#     # if not os.path.isfile(path):
#     #     # fallback to small default if file not found
#     #     return ["www", "mail", "ftp", "test", "dev", "staging", "api", "blog", "shop"]
#     seen = set()
#     labels = []
#     try:
#         with open(path, "r", encoding="utf-8", errors="ignore") as fh:
#             for line in fh:
#                 label = line.strip().lower()
#                 if not label or label.startswith("#"):
#                     continue
#                 # skip entries containing slashes, protocols, or spaces
#                 if any(ch in label for ch in "/:\\ "):
#                     continue
#                 if label not in seen:
#                     seen.add(label)
#                     labels.append(label)
#     except FileNotFoundError:
#         # Fallback if the wordlist file is not found
#         return ["www", "mail", "ftp", "test", "dev", "staging", "api", "blog", "shop"]

#     return labels

# def _resolves(resolver: dns.resolver.Resolver, name: str) -> Optional[str]:
#     """Return the first answer string if resolves for A/AAAA/CNAME, else None."""
    
#     # Check A record
#     try:
#         ans = resolver.resolve(name, "A")
#         if ans:
#             return str(ans[0])
#     except (dns.resolver.NoAnswer, dns.resolver.NXDOMAIN, dns.exception.Timeout):
#         pass
#     except Exception:
#         pass

#     # Check AAAA record
#     try:
#         ans = resolver.resolve(name, "AAAA")
#         if ans:
#             return str(ans[0])
#     except (dns.resolver.NoAnswer, dns.resolver.NXDOMAIN, dns.exception.Timeout):
#         pass
#     except Exception:
#         pass

#     # Check CNAME record
#     try:
#         ans = resolver.resolve(name, "CNAME")
#         if ans:
#             return str(ans[0])
#     except (dns.resolver.NoAnswer, dns.resolver.NXDOMAIN, dns.exception.Timeout):
#         pass
#     except Exception:
#         pass

#     return None

# def _detect_wildcard(domain: str, resolver: dns.resolver.Resolver, timeout: float = 30.0) -> Optional[str]:
#     """Return resolved string for random subdomain if wildcard exists, else None."""
#     random_label = f"zz{uuid.uuid4().hex[:12]}"
#     test_name = f"{random_label}.{domain}"
#     try:
#         # Resolver configuration is already set by the caller for this instance
#         ans = resolver.resolve(test_name, "A")
#         if ans:
#             return str(ans[0])
#     except Exception:
#         return None
#     return None

# def _resolves_worker(args: tuple) -> Optional[str]:
#     """
#     Worker function executed by the thread pool. 
#     It creates its own thread-safe resolver instance and accepts a single tuple of arguments.
#     """
#     # Unpack the arguments
#     label, domain, timeout, wildcard = args 

#     # CRITICAL FIX: Create a new, thread-local resolver instance for thread-safety
#     resolver = dns.resolver.Resolver()
#     resolver.timeout = timeout
#     resolver.lifetime = timeout * 1.5
#     # Optional: resolver.nameservers = ["8.8.8.8", "8.8.4.4"] 

#     name = f"{label}.{domain}"
#     try:
#         ans = _resolves(resolver, name)
#         if not ans:
#             return None
#         if wildcard:
#             # Skip if resolved answer equals the wildcard marker
#             if ans == wildcard:
#                 return None
#         return name
#     except Exception:
#         # Catch any remaining exceptions and return None
#         return None

# def find_subdomains(
#     domain: str,
#     wordlist_path: str = WORDLIST_PATH,
#     max_workers: int = 100,
#     timeout: float = 20.0,
#     limit: Optional[int] = None,
# ) -> List[str]:
#     """
#     Find subdomains by brute-forcing a wordlist.
#     - domain: target domain (example.com)
#     - wordlist_path: file with one subdomain label per line
#     - max_workers: concurrency (tune)
#     - timeout: DNS resolver timeout per query
#     - limit: optional max number of labels to try (useful for testing)
#     """
#     # Create a temporary resolver ONLY for detecting the wildcard
#     temp_resolver = dns.resolver.Resolver()
#     temp_resolver.timeout = timeout
#     temp_resolver.lifetime = timeout * 1.5

#     labels = _load_wordlist(wordlist_path)
#     if limit:
#         labels = labels[:limit]

#     # Detect wildcard DNS using the temporary resolver
#     wildcard_marker = _detect_wildcard(domain, temp_resolver, timeout)
#     wildcard = wildcard_marker if wildcard_marker else None

#     found = []

#     # Use threads because dnspython is blocking
#     with concurrent.futures.ThreadPoolExecutor(max_workers=max_workers) as ex:
#         # Prepare the arguments as a list of tuples
#         worker_args = [
#             (label, domain, timeout, wildcard) for label in labels
#         ]
        
#         # FIX: Use ex.map, which is the correct function for ThreadPoolExecutor
#         for res in ex.map(_resolves_worker, worker_args):
#             if res:
#                 found.append(res)

#     return found

# modules/subdomain_finder.py
from typing import List, Optional, Iterable, Tuple
import dns.resolver
import dns.exception
import concurrent.futures
import uuid
import os

BASE_DIR = os.path.dirname(__file__)
# NOTE: Ensure the path to your wordlist is correct relative to this module
WORDLIST_PATH = os.path.join(BASE_DIR, "wordlists", "subdomains.txt")

# create modules/wordlists/subdomains.txt and put SecLists/other lists there


def _load_wordlist(path: str = WORDLIST_PATH) -> List[str]:
    """Load and dedupe wordlist; return as list of labels."""
    seen = set()
    labels = []
    try:
        with open(path, "r", encoding="utf-8", errors="ignore") as fh:
            for line in fh:
                label = line.strip().lower()
                if not label or label.startswith("#"):
                    continue
                # skip entries containing slashes, protocols, or spaces
                if any(ch in label for ch in "/:\\ "):
                    continue
                if label not in seen:
                    seen.add(label)
                    labels.append(label)
    except FileNotFoundError:
        # Fallback if the wordlist file is not found
        return ["www", "mail", "ftp", "test", "dev", "staging", "api", "blog", "shop"]

    return labels


def _resolves(resolver: dns.resolver.Resolver, name: str) -> Optional[str]:
    """Return the first answer string if resolves for A/AAAA/CNAME, else None."""
    # Check A record
    try:
        ans = resolver.resolve(name, "A")
        if ans:
            return str(ans[0])
    except (dns.resolver.NoAnswer, dns.resolver.NXDOMAIN, dns.exception.Timeout, dns.resolver.NoNameservers):
        pass
    except Exception:
        pass

    # Check AAAA record
    try:
        ans = resolver.resolve(name, "AAAA")
        if ans:
            return str(ans[0])
    except (dns.resolver.NoAnswer, dns.resolver.NXDOMAIN, dns.exception.Timeout, dns.resolver.NoNameservers):
        pass
    except Exception:
        pass

    # Check CNAME record
    try:
        ans = resolver.resolve(name, "CNAME")
        if ans:
            return str(ans[0])
    except (dns.resolver.NoAnswer, dns.resolver.NXDOMAIN, dns.exception.Timeout, dns.resolver.NoNameservers):
        pass
    except Exception:
        pass

    return None


def _detect_wildcard(domain: str, resolver: dns.resolver.Resolver, timeout: float = 50.0) -> Optional[str]:
    """Return resolved string for a random subdomain if wildcard exists, else None."""
    random_label = f"zz{uuid.uuid4().hex[:12]}"
    test_name = f"{random_label}.{domain}"
    try:
        # Reuse _resolves which checks A/AAAA/CNAME
        return _resolves(resolver, test_name)
    except Exception:
        return None
    return None


def _resolves_worker(args: Tuple[str, str, float, Optional[str], Optional[Iterable[str]]]) -> Optional[str]:
    """
    Worker function executed by the thread pool.
    Accepts tuple: (label, domain, timeout, wildcard, nameservers)
    Returns fully-qualified subdomain name if it resolves and is not wildcard; else None.
    """
    label, domain, timeout, wildcard, nameservers = args

    # Create a thread-local resolver for safety
    resolver = dns.resolver.Resolver()
    resolver.timeout = max(0.5, float(timeout))
    # lifetime should be reasonable (total time trying)
    resolver.lifetime = max(1.0, resolver.timeout * 2)
    if nameservers:
        try:
            resolver.nameservers = list(nameservers)
        except Exception:
            # ignore invalid nameserver list and fall back to system defaults
            pass

    name = f"{label}.{domain}"
    try:
        ans = _resolves(resolver, name)
        if not ans:
            return None
        # if wildcard detected and matches this answer, skip it
        if wildcard and ans == wildcard:
            return None
        return name
    except Exception:
        return None


def find_subdomains(
    domain: str,
    wordlist_path: str = WORDLIST_PATH,
    max_workers: int = 50,
    timeout: float = 5.0,
    limit: Optional[int] = None,
    overall_timeout: Optional[float] = 30.0,
    nameservers: Optional[Iterable[str]] = None,
) -> List[str]:
    """
    Find subdomains by brute-forcing a wordlist.

    Parameters
    ----------
    domain : str
        Target domain (e.g. "example.com")
    wordlist_path : str
        File path containing one subdomain label per line.
    max_workers : int
        ThreadPoolExecutor max workers (tune for your environment).
    timeout : float
        Per-query DNS timeout in seconds.
    limit : Optional[int]
        Limit wordlist for testing (None => no limit).
    overall_timeout : Optional[float]
        Maximum total seconds to wait for the whole operation. If None, wait indefinitely.
    nameservers : Optional[Iterable[str]]
        Optional list/iterable of nameserver IPs to use (e.g. ["8.8.8.8"]).

    Returns
    -------
    List[str]
        Sorted list of discovered subdomains (fully-qualified, e.g. "mail.example.com").
    """
    if not domain or not isinstance(domain, str):
        return []

    labels = _load_wordlist(wordlist_path)
    if limit is not None and isinstance(limit, int) and limit > 0:
        labels = labels[:limit]

    # Temporary resolver for wildcard detection
    temp_resolver = dns.resolver.Resolver()
    temp_resolver.timeout = max(0.5, float(timeout))
    temp_resolver.lifetime = max(1.0, temp_resolver.timeout * 2)
    if nameservers:
        try:
            temp_resolver.nameservers = list(nameservers)
        except Exception:
            pass

    wildcard_marker = _detect_wildcard(domain, temp_resolver, timeout)
    wildcard = wildcard_marker if wildcard_marker else None

    found = set()

    # Prepare worker args including nameservers so each thread can set its resolver
    worker_args = [(label, domain, timeout, wildcard, nameservers) for label in labels]

    # Use ThreadPoolExecutor and as_completed so we can enforce an overall timeout
    with concurrent.futures.ThreadPoolExecutor(max_workers=max(1, int(max_workers))) as ex:
        futures = [ex.submit(_resolves_worker, args) for args in worker_args]

        try:
            for fut in concurrent.futures.as_completed(futures, timeout=overall_timeout):
                try:
                    res = fut.result()
                    if res:
                        found.add(res)
                except Exception:
                    # ignore individual task exceptions
                    continue
        except concurrent.futures.TimeoutError:
            # overall timeout reached: cancel remaining futures
            for f in futures:
                if not f.done():
                    try:
                        f.cancel()
                    except Exception:
                        pass
            # continue and return whatever we found so far
        finally:
            # best-effort cleanup: cancel any not-done futures
            for f in futures:
                if not f.done():
                    try:
                        f.cancel()
                    except Exception:
                        pass

    return sorted(found)
